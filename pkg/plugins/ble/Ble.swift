import CoreBluetooth

/// Bluetooth Low Energy with CoreBluetooth, which is told to answer on the main queue.
final class BlePlugin: Plugin, BleCalls, CBCentralManagerDelegate, CBPeripheralDelegate {
    // Made on the first call: making it is what asks the person.
    private var central: CBCentralManager?
    private var starting: [CheckedContinuation<Void, Error>] = []
    private var scans: [Int: (services: [CBUUID], answers: Answers<BleEvent>)] = [:]
    private var told: [Int: Set<UUID>] = [:]
    private var devices: [UUID: CBPeripheral] = [:]
    /// What waits for a device, by what it waits for: "read <device> <service> <characteristic>" and so on.
    private var waiting: [String: [CheckedContinuation<BleEvent, Error>]] = [:]
    /// How many services of a device still have to say what they hold.
    private var unread: [UUID: Int] = [:]
    private var tries: [UUID: Int] = [:]
    private var watches: [String: [Int: Answers<BleEvent>]] = [:]

    private func radio() async throws -> CBCentralManager {
        if central == nil { central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false]) }
        let central = central!
        if central.state == .unknown || central.state == .resetting { try await withCheckedThrowingContinuation { (next: CheckedContinuation<Void, Error>) in starting.append(next) } }
        switch central.state {
        case .poweredOn: return central
        case .poweredOff: throw Failure(.unavailable, "Bluetooth is turned off.")
        case .unauthorized: throw Failure(.denied, "The app may not use Bluetooth.")
        case .unsupported: throw Failure(.unavailable, "This device has no Bluetooth Low Energy.")
        default: throw Failure(.failed, "Bluetooth is not ready.")
        }
    }

    override func end() {
        // Everything waiting is answered once, here, with the tables cleared first: a continuation answered
        // again crashes, and the callbacks and the 15 s timeout that may come after find nothing left to answer.
        // A disconnect that was asked for is answered disconnected, as on Android and in `gone`.
        let start = starting; starting = []
        for next in start { next.resume(throwing: Failure(.cancelled, "Disconnected.")) }
        let wait = waiting; waiting = [:]
        for (key, list) in wait {
            if key.hasPrefix("disconnect ") {
                let id = String(key.dropFirst("disconnect ".count)).lowercased()
                for next in list { next.resume(returning: .disconnected(id)) }
            } else {
                for next in list { next.resume(throwing: Failure(.cancelled, "Disconnected.")) }
            }
        }
        let openScans = scans; scans = [:]
        for scan in openScans.values { scan.answers.end() }
        let openWatches = watches; watches = [:]
        for watchers in openWatches.values { for answers in watchers.values { answers.end() } }
        let connected = devices
        (told, devices, unread, tries) = ([:], [:], [:], [:])
        guard let central else { return }
        if central.state == .poweredOn { central.stopScan() }
        for device in connected.values where device.state != .disconnected { central.cancelPeripheralConnection(device) }
    }

    // MARK: Finding

    // Every iPhone and Mac has a radio, and asking the radio itself would ask the person. A simulator has none.
    func here() async throws -> BleEvent {
        #if targetEnvironment(simulator)
        .here(.noneHere)
        #else
        .here(.yes)
        #endif
    }

    func access() async throws -> BleEvent {
        let may: NativeAccess = switch CBManager.authorization {
        case .notDetermined: .canAsk
        case .allowedAlways: .allowed
        case .restricted: .forbidden
        default: .settingsOnly
        }
        return .access(may)
    }
    func ask() async throws -> BleEvent {
        // Starting the radio is what shows the question. A no, or a radio that is off, is for `access` to say.
        do { _ = try await radio() } catch { if CBManager.authorization == .notDetermined { throw error } }
        return try await access()
    }

    func scan(services: [String], answers: Answers<BleEvent>) async throws {
        var open = true
        answers.onStop { [unowned self] in open = false; scans[answers.id] = nil; told[answers.id] = nil; look() }
        _ = try await radio()
        guard open else { return }
        scans[answers.id] = (services.map { CBUUID(string: $0) }, answers)
        look()
    }
    /// One scan of the radio serves every scan of the app.
    private func look() {
        guard let central, central.state == .poweredOn else { return }
        central.stopScan()
        if scans.isEmpty { return }
        let any = scans.values.contains { $0.services.isEmpty }
        central.scanForPeripherals(withServices: any ? nil : Array(Set(scans.values.flatMap { $0.services })))
    }
    private func discovered(_ device: CBPeripheral, _ name: String?, _ services: [CBUUID], _ signal: Int) {
        devices[device.identifier] = device
        let found = BleDevice(id: device.identifier.uuidString.lowercased(), name: name ?? device.name ?? "", signal: signal, services: services.map(full))
        for (call, scan) in scans where scan.services.isEmpty || scan.services.contains(where: services.contains) {
            if told[call, default: []].insert(device.identifier).inserted { scan.answers.send(.found(found)) }
        }
    }

    // MARK: Connecting

    private func device(_ id: String, _ central: CBCentralManager) throws -> CBPeripheral {
        guard let uuid = UUID(uuidString: id), let device = devices[uuid] ?? central.retrievePeripherals(withIdentifiers: [uuid]).first
        else { throw Failure(.missing, "There is no device \(id). Scan for it again.") }
        devices[uuid] = device
        return device
    }
    func connect(id: String) async throws -> BleEvent {
        let central = try await radio()
        let device = try device(id, central)
        if device.state == .connected, let all = holds(device) { return .connected(id: id, characteristics: all) }
        let uuid = device.identifier, turn = tries[uuid, default: 0] + 1
        tries[uuid] = turn
        // CoreBluetooth itself waits for ever.
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard let self, tries[uuid] == turn, waiting["connect \(uuid)"] != nil else { return }
            central.cancelPeripheralConnection(device)
            all("connect \(uuid)", .failure(Failure(.failed, "The device did not answer.")))
        }
        return try await answer("connect \(uuid)") {
            device.delegate = self
            central.connect(device)
        }
    }
    func disconnect(id: String) async throws -> BleEvent {
        guard let central, let uuid = UUID(uuidString: id), let device = devices[uuid], device.state != .disconnected else { return .disconnected(id) }
        // Giving up on a connection that is still being made says nothing.
        if device.state == .connecting {
            central.cancelPeripheralConnection(device)
            all("connect \(uuid)", .failure(Failure(.cancelled, "Disconnected.")))
            return .disconnected(id)
        }
        return try await answer("disconnect \(uuid)") { central.cancelPeripheralConnection(device) }
    }
    /// What a connected device offers, once every service has said.
    private func holds(_ device: CBPeripheral) -> [BleCharacteristic]? {
        guard let services = device.services, services.allSatisfy({ $0.characteristics != nil }) else { return nil }
        return services.flatMap { service in
            (service.characteristics ?? []).map {
                BleCharacteristic(service: full(service.uuid), id: full($0.uuid), read: $0.properties.contains(.read),
                                  write: !$0.properties.isDisjoint(with: [.write, .writeWithoutResponse]),
                                  watch: !$0.properties.isDisjoint(with: [.notify, .indicate]))
            }
        }
    }
    private func ready(_ device: CBPeripheral) {
        unread[device.identifier] = nil
        all("connect \(device.identifier)", .success(.connected(id: device.identifier.uuidString.lowercased(), characteristics: holds(device) ?? [])))
    }
    private func gone(_ device: CBPeripheral) {
        let uuid = device.identifier, id = uuid.uuidString.lowercased()
        let asked = waiting["disconnect \(uuid)"] != nil
        all("disconnect \(uuid)", .success(.disconnected(id)))
        let lost = Failure(.failed, "The device disconnected.")
        for key in waiting.keys where key.contains(uuid.uuidString) { all(key, .failure(lost)) }
        for (key, watchers) in watches where key.contains(uuid.uuidString) {
            watches[key] = nil
            for answers in watchers.values { answers.end() }
        }
        if !asked { emit(BleEvent.disconnected(id)) }
    }

    // MARK: Values

    private func find(_ id: String, _ service: String, _ characteristic: String) throws -> (CBPeripheral, CBCharacteristic, String) {
        guard let uuid = UUID(uuidString: id), let device = devices[uuid], device.state == .connected
        else { throw Failure(.failed, "Not connected to the device. Call connect first.") }
        for s in device.services ?? [] where full(s.uuid) == service {
            for c in s.characteristics ?? [] where full(c.uuid) == characteristic { return (device, c, "\(uuid) \(service) \(characteristic)") }
        }
        throw Failure(.missing, "The device has no such characteristic.")
    }
    func read(id: String, service: String, characteristic: String) async throws -> BleEvent {
        let (device, found, key) = try find(id, service, characteristic)
        guard found.properties.contains(.read) else { throw Failure(.unavailable, "This characteristic cannot be read.") }
        return try await answer("read \(key)") { device.readValue(for: found) }
    }
    func write(id: String, service: String, characteristic: String, bytes: Data, confirm: Bool) async throws -> BleEvent {
        let (device, found, key) = try find(id, service, characteristic)
        guard found.properties.contains(confirm ? .write : .writeWithoutResponse)
        else { throw Failure(.unavailable, confirm ? "This characteristic takes no write that is confirmed: pass confirm: false." : "This characteristic only takes writes that are confirmed.") }
        let most = device.maximumWriteValueLength(for: confirm ? .withResponse : .withoutResponse)
        guard bytes.count <= most else { throw Failure(.failed, "This device takes at most \(most) bytes at a time.") }
        guard confirm else {
            device.writeValue(bytes, for: found, type: .withoutResponse)
            return .written(id: id, service: service, characteristic: characteristic)
        }
        return try await answer("write \(key)") { device.writeValue(bytes, for: found, type: .withResponse) }
    }
    func watch(id: String, service: String, characteristic: String, answers: Answers<BleEvent>) async throws {
        let (device, found, key) = try find(id, service, characteristic)
        guard !found.properties.isDisjoint(with: [.notify, .indicate]) else { throw Failure(.unavailable, "This characteristic does not send changes.") }
        answers.onStop { [unowned self] in
            watches[key]?[answers.id] = nil
            if watches[key]?.isEmpty == true { watches[key] = nil; if device.state == .connected { device.setNotifyValue(false, for: found) } }
        }
        watches[key, default: [:]][answers.id] = answers
        device.setNotifyValue(true, for: found)
    }

    // MARK: Waiting

    private func answer(_ key: String, _ start: () -> Void) async throws -> BleEvent {
        try await withCheckedThrowingContinuation { next in
            waiting[key, default: []].append(next)
            start()
        }
    }
    private func one(_ key: String, _ result: Result<BleEvent, Error>) {
        guard var list = waiting[key], !list.isEmpty else { return }
        let first = list.removeFirst()
        waiting[key] = list.isEmpty ? nil : list
        first.resume(with: result)
    }
    private func all(_ key: String, _ result: Result<BleEvent, Error>) {
        for next in waiting.removeValue(forKey: key) ?? [] { next.resume(with: result) }
    }
    private func full(_ uuid: CBUUID) -> String {
        let s = uuid.uuidString.lowercased()
        return s.count == 4 ? "0000\(s)-0000-1000-8000-00805f9b34fb" : s.count == 8 ? "\(s)-0000-1000-8000-00805f9b34fb" : s
    }

    // MARK: What CoreBluetooth says

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated {
            guard central.state != .unknown, central.state != .resetting else { return }
            let now = starting; starting = []
            for next in now { next.resume() }
            if central.state == .poweredOn { look() }
            else { for device in devices.values where unread[device.identifier] != nil || device.state != .disconnected { gone(device) } }
        }
    }
    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let services = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []
        MainActor.assumeIsolated { discovered(peripheral, name, services, RSSI.intValue) }
    }
    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        MainActor.assumeIsolated { peripheral.delegate = self; peripheral.discoverServices(nil) }
    }
    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated { all("connect \(peripheral.identifier)", .failure(Failure(.failed, error?.localizedDescription ?? "Could not connect."))) }
    }
    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated { gone(peripheral) }
    }
    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        MainActor.assumeIsolated {
            if let error { return all("connect \(peripheral.identifier)", .failure(Failure(.failed, error.localizedDescription))) }
            let services = peripheral.services ?? []
            unread[peripheral.identifier] = services.count
            if services.isEmpty { return ready(peripheral) }
            for service in services { peripheral.discoverCharacteristics(nil, for: service) }
        }
    }
    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        MainActor.assumeIsolated {
            guard let left = unread[peripheral.identifier] else { return }
            if left > 1 { unread[peripheral.identifier] = left - 1 } else { ready(peripheral) }
        }
    }
    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        MainActor.assumeIsolated {
            guard let service = characteristic.service else { return }
            let s = full(service.uuid), c = full(characteristic.uuid)
            let key = "\(peripheral.identifier) \(s) \(c)"
            if let error { return one("read \(key)", .failure(Failure(.failed, error.localizedDescription))) }
            let value = BleEvent.value(id: peripheral.identifier.uuidString.lowercased(), service: s, characteristic: c, bytes: characteristic.value ?? Data())
            one("read \(key)", .success(value))
            for answers in watches[key]?.values ?? [:].values { answers.send(value) }
        }
    }
    nonisolated func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        MainActor.assumeIsolated {
            guard let service = characteristic.service else { return }
            let s = full(service.uuid), c = full(characteristic.uuid)
            let done: Result<BleEvent, Error> = error.map { .failure(Failure(.failed, $0.localizedDescription)) }
                ?? .success(.written(id: peripheral.identifier.uuidString.lowercased(), service: s, characteristic: c))
            one("write \(peripheral.identifier) \(s) \(c)", done)
        }
    }
    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        MainActor.assumeIsolated {
            guard let error, let service = characteristic.service else { return }
            let key = "\(peripheral.identifier) \(full(service.uuid)) \(full(characteristic.uuid))"
            for answers in watches.removeValue(forKey: key)?.values ?? [:].values { answers.fail(Failure(.failed, error.localizedDescription)); answers.end() }
        }
    }
}
