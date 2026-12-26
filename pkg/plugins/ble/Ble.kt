package blood

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.BluetoothStatusCodes
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import java.util.UUID
import kotlin.coroutines.Continuation
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException
import kotlin.coroutines.suspendCoroutine

/** What a device is told to make it send changes. The standard gives this descriptor its number. */
private val LISTEN = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")

/** Bluetooth Low Energy. The permissions are asked before anything here touches the radio. */
@SuppressLint("MissingPermission")
@Suppress("DEPRECATION", "OVERRIDE_DEPRECATION")
class BlePlugin : Plugin(), BleCalls {
    private val main = Handler(Looper.getMainLooper())
    private val links = HashMap<String, Link>()

    override fun end() { for (link in links.values.toList()) link.drop(Failure("cancelled", "Disconnected.")) }
    // Before Android 12 what is near counts as where the phone is.
    private val wanted = if (Build.VERSION.SDK_INT >= 31) arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT) else arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)

    override suspend fun access(): BleEvent = BleEvent.Access(when {
        wanted.all { has(it) } -> NativeAccess.Allowed
        canAsk(*wanted) -> NativeAccess.CanAsk
        else -> NativeAccess.SettingsOnly
    })
    override suspend fun ask(): BleEvent {
        allow(*wanted)
        return access()
    }

    private suspend fun radio(): BluetoothAdapter {
        val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter
        if (adapter == null || !context.packageManager.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH_LE)) throw Failure("unavailable", "This device has no Bluetooth Low Energy.")
        allow(*wanted)
        if (wanted.any { !has(it) }) throw Failure("denied", "The app may not use Bluetooth.")
        if (!adapter.isEnabled) throw Failure("unavailable", "Bluetooth is turned off.")
        return adapter
    }

    override suspend fun here(): BleEvent {
        val adapter = context.getSystemService(BluetoothManager::class.java)?.adapter
        return BleEvent.Here(when {
            adapter == null || !context.packageManager.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH_LE) -> NativeHere.NoneHere
            !adapter.isEnabled -> NativeHere.TurnedOff
            else -> NativeHere.Yes
        })
    }

    override suspend fun scan(services: List<String>, answers: Answers<BleEvent>) {
        var open = true
        var stop: () -> Unit = {}
        answers.onStop { open = false; stop() }
        val adapter = radio()
        if (!open) return
        val scanner = adapter.bluetoothLeScanner ?: throw Failure("unavailable", "Bluetooth is turned off.")
        val told = HashSet<String>()
        val found = object : ScanCallback() {
            override fun onScanResult(type: Int, r: ScanResult) {
                if (!told.add(r.device.address)) return
                answers.send(BleEvent.Found(BleDevice(r.device.address, r.scanRecord?.deviceName ?: r.device.name ?: "", r.rssi.toLong(),
                    r.scanRecord?.serviceUuids?.map { it.uuid.toString() } ?: emptyList())))
            }
            override fun onScanFailed(code: Int) { answers.fail(Failure("failed", "Android would not scan (error $code).")); answers.end() }
        }
        val filters = services.map { ScanFilter.Builder().setServiceUuid(ParcelUuid(UUID.fromString(it))).build() }
        scanner.startScan(filters.ifEmpty { null }, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), found)
        stop = { if (adapter.isEnabled) scanner.stopScan(found) }
    }

    override suspend fun connect(id: String): BleEvent {
        val adapter = radio()
        val address = id.uppercase()
        if (!BluetoothAdapter.checkBluetoothAddress(address)) throw Failure("missing", "There is no device $id. Scan for it again.")
        val link = links.getOrPut(address) { Link(id, address) }
        if (link.ready) return link.holds()
        return suspendCoroutine { next ->
            link.connecting.add(next)
            if (link.gatt == null) link.open(adapter.getRemoteDevice(address))
        }
    }
    override suspend fun disconnect(id: String): BleEvent {
        val link = links[id.uppercase()] ?: return BleEvent.Disconnected(id)
        val gatt = link.gatt
        if (!link.ready || gatt == null) { link.drop(Failure("cancelled", "Disconnected.")); return BleEvent.Disconnected(id) }
        return suspendCoroutine { next ->
            link.leaving.add(next)
            gatt.disconnect()
            // Not every phone says that it has.
            main.postDelayed({ if (link.gatt === gatt) link.drop(Failure("failed", "The device disconnected.")) }, 3000)
        }
    }

    private fun find(id: String, service: String, characteristic: String): Pair<Link, BluetoothGattCharacteristic> {
        val link = links[id.uppercase()]?.takeIf { it.ready } ?: throw Failure("failed", "Not connected to the device. Call connect first.")
        val found = link.gatt?.services?.filter { it.uuid.toString() == service }?.flatMap { it.characteristics }?.firstOrNull { it.uuid.toString() == characteristic }
        return Pair(link, found ?: throw Failure("missing", "The device has no such characteristic."))
    }
    private fun can(c: BluetoothGattCharacteristic, what: Int) = c.properties and what != 0

    override suspend fun read(id: String, service: String, characteristic: String): BleEvent {
        val (link, found) = find(id, service, characteristic)
        if (!can(found, BluetoothGattCharacteristic.PROPERTY_READ)) throw Failure("unavailable", "This characteristic cannot be read.")
        return BleEvent.Value(id, service, characteristic, link.ask { it.readCharacteristic(found) })
    }

    override suspend fun write(id: String, service: String, characteristic: String, bytes: ByteArray, confirm: Boolean): BleEvent {
        val (link, found) = find(id, service, characteristic)
        if (confirm && !can(found, BluetoothGattCharacteristic.PROPERTY_WRITE)) throw Failure("unavailable", "This characteristic takes no write that is confirmed: pass confirm: false.")
        if (!confirm && !can(found, BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE)) throw Failure("unavailable", "This characteristic only takes writes that are confirmed.")
        // A confirmed write may be longer than one packet: Android cuts it up.
        val most = if (confirm) 512 else link.packet - 3
        if (bytes.size > most) throw Failure("failed", "This device takes at most $most bytes at a time.")
        val type = if (confirm) BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT else BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE
        link.ask { gatt ->
            if (Build.VERSION.SDK_INT >= 33) gatt.writeCharacteristic(found, bytes, type) == BluetoothStatusCodes.SUCCESS
            else { found.writeType = type; found.value = bytes; gatt.writeCharacteristic(found) }
        }
        return BleEvent.Written(id, service, characteristic)
    }

    override suspend fun watch(id: String, service: String, characteristic: String, answers: Answers<BleEvent>) {
        val (link, found) = find(id, service, characteristic)
        if (!can(found, BluetoothGattCharacteristic.PROPERTY_NOTIFY or BluetoothGattCharacteristic.PROPERTY_INDICATE)) throw Failure("unavailable", "This characteristic does not send changes.")
        val key = "$service $characteristic"
        answers.onStop { link.unwatch(key, answers.id, found) }
        link.watches.getOrPut(key) { LinkedHashMap() }[answers.id] = answers
        link.ask { link.listen(it, found, true) }
    }

    private class Turn(val start: (BluetoothGatt) -> Boolean, val done: (Result<ByteArray>) -> Unit)

    /** One connection. Android does one thing at a time on it, so the rest wait their turn. */
    private inner class Link(val id: String, val address: String) : BluetoothGattCallback() {
        var gatt: BluetoothGatt? = null
        var ready = false
        var packet = 23
        val connecting = ArrayList<Continuation<BleEvent>>()
        val leaving = ArrayList<Continuation<BleEvent>>()
        val watches = HashMap<String, LinkedHashMap<Long, Answers<BleEvent>>>()
        private val waiting = ArrayDeque<Turn>()
        private var doing: Turn? = null

        fun open(device: BluetoothDevice) {
            val mine = device.connectGatt(context, false, this, BluetoothDevice.TRANSPORT_LE)
            gatt = mine
            main.postDelayed({ if (gatt === mine && !ready) drop(Failure("failed", "The device did not answer.")) }, 15_000)
        }
        fun holds() = BleEvent.Connected(id, gatt?.services.orEmpty().flatMap { service ->
            service.characteristics.map {
                BleCharacteristic(service.uuid.toString(), it.uuid.toString(), can(it, BluetoothGattCharacteristic.PROPERTY_READ),
                    can(it, BluetoothGattCharacteristic.PROPERTY_WRITE or BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE),
                    can(it, BluetoothGattCharacteristic.PROPERTY_NOTIFY or BluetoothGattCharacteristic.PROPERTY_INDICATE))
            }
        })
        fun drop(why: Failure) {
            val was = ready
            val asked = leaving.isNotEmpty()
            ready = false
            gatt?.close()
            gatt = null
            if (links[address] === this) links.remove(address)
            val turns = listOfNotNull(doing) + waiting
            doing = null; waiting.clear()
            for (turn in turns) turn.done(Result.failure(why))
            for (next in connecting.toList().also { connecting.clear() }) next.resumeWithException(why)
            for (next in leaving.toList().also { leaving.clear() }) next.resume(BleEvent.Disconnected(id))
            for (answers in watches.values.flatMap { it.values }) answers.end()
            watches.clear()
            if (was && !asked) emit(BleEvent.Disconnected(id))
        }

        suspend fun ask(start: (BluetoothGatt) -> Boolean): ByteArray = suspendCoroutine { next ->
            waiting.add(Turn(start) { next.resumeWith(it) })
            go()
        }
        private fun go() {
            if (doing != null) return
            val turn = waiting.removeFirstOrNull() ?: return
            doing = turn
            val gatt = gatt
            if (gatt == null || !turn.start(gatt)) done(Result.failure(Failure("failed", "The phone would not start it.")))
        }
        private fun done(result: Result<ByteArray>) {
            val turn = doing ?: return
            doing = null
            turn.done(result)
            go()
        }
        private fun answered(status: Int, bytes: ByteArray = ByteArray(0)) =
            done(if (status == BluetoothGatt.GATT_SUCCESS) Result.success(bytes) else Result.failure(Failure("failed", "The device answered with error $status.")))

        fun listen(gatt: BluetoothGatt, c: BluetoothGattCharacteristic, on: Boolean): Boolean {
            if (!gatt.setCharacteristicNotification(c, on)) return false
            // Without the descriptor there is nothing to tell the device.
            val descriptor = c.getDescriptor(LISTEN) ?: return true.also { main.post { done(Result.success(ByteArray(0))) } }
            val value = if (!on) BluetoothGattDescriptor.DISABLE_NOTIFICATION_VALUE
                else if (can(c, BluetoothGattCharacteristic.PROPERTY_NOTIFY)) BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE else BluetoothGattDescriptor.ENABLE_INDICATION_VALUE
            return if (Build.VERSION.SDK_INT >= 33) gatt.writeDescriptor(descriptor, value) == BluetoothStatusCodes.SUCCESS
                else { descriptor.value = value; gatt.writeDescriptor(descriptor) }
        }
        fun unwatch(key: String, call: Long, c: BluetoothGattCharacteristic) {
            val left = watches[key] ?: return
            left.remove(call)
            if (left.isNotEmpty()) return
            watches.remove(key)
            if (ready) { waiting.add(Turn({ listen(it, c, false) }) {}); go() }
        }

        // What Android says, on a thread of its own.
        private fun here(from: BluetoothGatt, run: () -> Unit) { main.post { if (from === gatt) run() } }
        override fun onConnectionStateChange(from: BluetoothGatt, status: Int, state: Int) = here(from) {
            if (state == BluetoothProfile.STATE_CONNECTED && status == BluetoothGatt.GATT_SUCCESS) { if (!from.requestMtu(517)) from.discoverServices() }
            else if (state == BluetoothProfile.STATE_DISCONNECTED || status != BluetoothGatt.GATT_SUCCESS)
                drop(Failure("failed", if (ready) "The device disconnected." else "Could not connect (error $status)."))
        }
        override fun onMtuChanged(from: BluetoothGatt, mtu: Int, status: Int) = here(from) {
            if (status == BluetoothGatt.GATT_SUCCESS) packet = mtu
            if (!ready) from.discoverServices()
        }
        override fun onServicesDiscovered(from: BluetoothGatt, status: Int) = here(from) {
            if (status != BluetoothGatt.GATT_SUCCESS) return@here drop(Failure("failed", "The device did not say what it offers (error $status)."))
            ready = true
            val now = holds()
            for (next in connecting.toList().also { connecting.clear() }) next.resume(now)
        }
        // Android 13 and later hand the value over, older ones leave it in the characteristic.
        override fun onCharacteristicRead(from: BluetoothGatt, c: BluetoothGattCharacteristic, value: ByteArray, status: Int) = here(from) { answered(status, value) }
        override fun onCharacteristicRead(from: BluetoothGatt, c: BluetoothGattCharacteristic, status: Int) {
            val value = c.value?.copyOf() ?: ByteArray(0)
            here(from) { answered(status, value) }
        }
        override fun onCharacteristicWrite(from: BluetoothGatt, c: BluetoothGattCharacteristic, status: Int) = here(from) { answered(status) }
        override fun onDescriptorWrite(from: BluetoothGatt, d: BluetoothGattDescriptor, status: Int) = here(from) { answered(status) }
        override fun onCharacteristicChanged(from: BluetoothGatt, c: BluetoothGattCharacteristic, value: ByteArray) = here(from) { changed(c, value) }
        override fun onCharacteristicChanged(from: BluetoothGatt, c: BluetoothGattCharacteristic) {
            val value = c.value?.copyOf() ?: ByteArray(0)
            here(from) { changed(c, value) }
        }
        private fun changed(c: BluetoothGattCharacteristic, value: ByteArray) {
            val service = c.service.uuid.toString(); val characteristic = c.uuid.toString()
            for (answers in watches["$service $characteristic"]?.values.orEmpty().toList()) answers.send(BleEvent.Value(id, service, characteristic, value))
        }
    }
}
