package blood

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.BatteryManager
import android.os.Build
import android.os.PowerManager

class DevicePlugin : Plugin(), DeviceCalls {
    override suspend fun about(): DeviceEvent {
        val memory = android.app.ActivityManager.MemoryInfo().also { context.getSystemService(android.app.ActivityManager::class.java).getMemoryInfo(it) }
        return DeviceEvent.About(DeviceAbout(
            Build.MANUFACTURER.replaceFirstChar { it.uppercase() }, Build.MODEL, "Android ${Build.VERSION.RELEASE}",
            context.resources.configuration.smallestScreenWidthDp >= 600, Build.HARDWARE == "ranchu" || Build.HARDWARE == "goldfish",
            memory.totalMem, Runtime.getRuntime().availableProcessors().toLong()))
    }

    override suspend fun networkAddress(): DeviceEvent {
        val net = context.getSystemService(ConnectivityManager::class.java)
        val all = net.getLinkProperties(net.activeNetwork)?.linkAddresses ?: emptyList()
        return DeviceEvent.NetworkAddress(all.map { it.address }.firstOrNull { it is java.net.Inet4Address }?.hostAddress ?: "")
    }

    override suspend fun battery(answers: Answers<DeviceEvent>) {
        val power = context.getSystemService(PowerManager::class.java)
        var last = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        fun send() {
            val b = last ?: return; val most = b.getIntExtra(BatteryManager.EXTRA_SCALE, 100); val status = b.getIntExtra(BatteryManager.EXTRA_STATUS, 0)
            answers.send(DeviceEvent.Battery(b.getIntExtra(BatteryManager.EXTRA_LEVEL, -1).toDouble() / most, status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL, power.isPowerSaveMode))
        }
        val watch = object : BroadcastReceiver() { override fun onReceive(c: Context, i: Intent) { if (i.action == Intent.ACTION_BATTERY_CHANGED) last = i; if (!isInitialStickyBroadcast) send() } }
        context.registerReceiver(watch, IntentFilter(Intent.ACTION_BATTERY_CHANGED).apply { addAction(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED) })
        answers.onStop { context.unregisterReceiver(watch) }
        send()
    }

    override suspend fun network(answers: Answers<DeviceEvent>) {
        val net = context.getSystemService(ConnectivityManager::class.java)
        fun send(c: NetworkCapabilities?) {
            val kind = when { c == null -> "none"; c.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"; c.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"; c.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "wired"; else -> "other" }
            answers.send(DeviceEvent.Network(c != null, kind, c?.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED) == false))
        }
        var said = ""
        val watch = object : ConnectivityManager.NetworkCallback() {
            override fun onCapabilitiesChanged(n: Network, c: NetworkCapabilities) { val key = "${c.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)} ${(0..4).map(c::hasTransport)}"; if (key != said) { said = key; send(c) } }
            override fun onLost(n: Network) { said = ""; send(null) }
        }
        net.registerDefaultNetworkCallback(watch)
        answers.onStop { net.unregisterNetworkCallback(watch) }
        if (net.activeNetwork == null) send(null)
    }
}
