import Security
import Foundation
import LocalAuthentication

final class SecurePlugin: Plugin, SecureCalls {
    func put(key: String, value text: String) async throws -> SecureEvent {
        let value = Data(text.utf8)
        #if targetEnvironment(macCatalyst)
        if older { try OlderKeychain.put(key, value); return .kept(key) }
        #endif
        let changed = NSMutableDictionary(dictionary: [kSecValueData: value])
        var open = kSecAttrAccessibleAfterFirstUnlock
        #if BLOOD_GUEST
        // Vein Go's own, the keys of the computers it trusts: they stay on this phone, out of every backup's reach.
        if scope.isEmpty { open = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly; changed[kSecAttrAccessible] = open }
        #endif
        var status = SecItemUpdate(item(key), changed)
        if status == errSecItemNotFound {
            let new = NSMutableDictionary(dictionary: item(key))
            new[kSecValueData] = value
            new[kSecAttrAccessible] = open
            status = SecItemAdd(new, nil)
        }
        try check(status)
        SecItemDelete(locked(key))
        return .kept(key)
    }
    func get(key: String) async throws -> SecureEvent {
        let text = { (data: Data?) in data.map { String(decoding: $0, as: UTF8.self) } }
        #if targetEnvironment(macCatalyst)
        if older { return .value(key: key, value: text(try OlderKeychain.get(key))) }
        #endif
        let query = NSMutableDictionary(dictionary: item(key))
        query[kSecReturnData] = true
        var found: CFTypeRef?
        let status = SecItemCopyMatching(query, &found)
        if status != errSecItemNotFound { try check(status) }
        else if isLocked(key) { throw Failure(.failed, "\"\(key)\" is locked: read it with secure.get_locked.") }
        return .value(key: key, value: text(found as? Data))
    }

    // MARK: Behind a face or a finger

    func putLocked(key: String, value: String) async throws -> SecureEvent {
        try canLock()
        // These faces and fingers, and no passcode: the system drops the item with the passcode.
        guard let access = SecAccessControlCreateWithFlags(nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .biometryCurrentSet, nil) else { throw Failure(.failed, "The phone could not lock it.") }
        let new = locked(key)
        new[kSecValueData] = Data(value.utf8)
        new[kSecAttrAccessControl] = access
        SecItemDelete(locked(key))
        try check(SecItemAdd(new, nil))
        SecItemDelete(item(key))
        return .kept(key)
    }
    func getLocked(key: String, reason: String) async throws -> SecureEvent {
        guard isLocked(key) else {
            if SecItemCopyMatching(item(key), nil) == errSecSuccess { throw Failure(.failed, "\"\(key)\" is not locked: read it with secure.get.") }
            return .value(key: key, value: nil)
        }
        // A face or a finger was added or removed since: what was locked to them is gone for good.
        let gone = { () -> SecureEvent in
            SecItemDelete(self.locked(key))
            return .value(key: key, value: nil)
        }
        let context = LAContext()
        context.localizedFallbackTitle = ""
        do {
            _ = try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
        } catch let error as LAError {
            switch error.code {
            case .userCancel, .appCancel, .systemCancel: throw Failure(.cancelled, "Cancelled.")
            case .biometryNotEnrolled: return gone()
            case .passcodeNotSet, .biometryNotAvailable: throw Failure(.unavailable, error.localizedDescription)
            case .biometryLockout: throw Failure(.denied, "Too many tries. Lock the phone, unlock it with its passcode, and try again.")
            default: throw Failure(.denied, error.localizedDescription)
            }
        }
        let query = locked(key)
        query[kSecReturnData] = true
        query[kSecUseAuthenticationContext] = context
        var found: CFTypeRef?
        let status = SecItemCopyMatching(query, &found)
        if status == errSecItemNotFound || status == errSecAuthFailed { return gone() }
        try check(status)
        return .value(key: key, value: (found as? Data).map { String(decoding: $0, as: UTF8.self) })
    }
    private func canLock() throws {
        #if targetEnvironment(macCatalyst)
        if older { throw Failure(.unavailable, "This Mac app cannot lock a secret: it needs Apple's signature for that.") }
        #endif
        // Without these words iOS closes the app at Face ID.
        if Bundle.main.object(forInfoDictionaryKey: "NSFaceIDUsageDescription") == nil { throw Failure(.unavailable, "A locked secret needs `biometrics` in package.blood.") }
        var why: NSError?
        if !LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &why) { throw Failure(.unavailable, why?.localizedDescription ?? "There is no Face ID or Touch ID here.") }
    }
    private func locked(_ key: String) -> NSMutableDictionary {
        let found = NSMutableDictionary(dictionary: item(key))
        found[kSecAttrService] = (Bundle.main.bundleIdentifier ?? "blood") + ".locked"
        return found
    }
    /// Whether a locked value is under `key`, found without asking anybody.
    private func isLocked(_ key: String) -> Bool {
        let quiet = LAContext()
        quiet.interactionNotAllowed = true
        let query = locked(key)
        query[kSecUseAuthenticationContext] = quiet
        let status = SecItemCopyMatching(query, nil)
        return status == errSecSuccess || status == errSecInteractionNotAllowed
    }
    func seed() async throws -> SecureEvent {
        var bytes = Data(count: 32)
        let status = bytes.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }
        guard status == errSecSuccess else { throw Failure(.failed, "The phone gave no random numbers.") }
        return .seed(SecureDice(seed: bytes))
    }
    func remove(key: String) async throws {
        #if targetEnvironment(macCatalyst)
        if older { try OlderKeychain.remove(key); return }
        #endif
        SecItemDelete(item(key))
        SecItemDelete(locked(key))
    }
    #if targetEnvironment(macCatalyst)
    /// The keychain iPhone apps use opens only to a Mac app that Apple made a profile for: one from the App Store.
    /// Only adding to it tells.
    private lazy var older: Bool = {
        defer { SecItemDelete(item("blood.probe")) }
        return SecItemAdd(item("blood.probe"), nil) == errSecMissingEntitlement
    }()
    #endif
    private func item(_ key: String) -> CFDictionary {
        [kSecClass: kSecClassGenericPassword, kSecAttrService: Bundle.main.bundleIdentifier ?? "blood", kSecAttrAccount: scope + key] as CFDictionary
    }
    private func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw Failure(.failed, SecCopyErrorMessageString(status, nil) as String? ?? "Keychain error \(status)") }
    }
}

#if targetEnvironment(macCatalyst)
/// The Mac's login keychain, for an app that is not from the App Store. Mac Catalyst has no header for it.
/// A debug build is a new app to the keychain each time, which would ask for your password. It keeps a plain file instead.
private enum OlderKeychain {
    private typealias Find = @convention(c) (CFTypeRef?, UInt32, UnsafePointer<CChar>, UInt32, UnsafePointer<CChar>, UnsafeMutablePointer<UInt32>?, UnsafeMutablePointer<UnsafeMutableRawPointer?>?, UnsafeMutablePointer<Unmanaged<CFTypeRef>?>?) -> OSStatus
    private typealias Add = @convention(c) (CFTypeRef?, UInt32, UnsafePointer<CChar>, UInt32, UnsafePointer<CChar>, UInt32, UnsafeRawPointer, UnsafeMutableRawPointer?) -> OSStatus
    private typealias Change = @convention(c) (CFTypeRef, UnsafeRawPointer?, UInt32, UnsafeRawPointer) -> OSStatus
    private typealias Free = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> OSStatus
    private typealias Delete = @convention(c) (CFTypeRef) -> OSStatus

    private static let service = Bundle.main.bundleIdentifier ?? "blood"
    private static func call<F>(_ name: String, _ type: F.Type) throws -> F {
        guard let f = dlsym(UnsafeMutableRawPointer(bitPattern: -2), name) else { throw Failure(.unavailable, "This Mac cannot keep secrets for this app.") }
        return unsafeBitCast(f, to: type)
    }
    private static func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw Failure(.failed, SecCopyErrorMessageString(status, nil) as String? ?? "Keychain error \(status)") }
    }
    private static func find(_ key: String) throws -> (Data, CFTypeRef)? {
        var size: UInt32 = 0, bytes: UnsafeMutableRawPointer?, item: Unmanaged<CFTypeRef>?
        let status = try call("SecKeychainFindGenericPassword", Find.self)(nil, UInt32(service.utf8.count), service, UInt32(key.utf8.count), key, &size, &bytes, &item)
        if status == errSecItemNotFound { return nil }
        try check(status)
        defer { _ = try? call("SecKeychainItemFreeContent", Free.self)(nil, bytes) }
        guard let item = item?.takeRetainedValue() else { return nil }
        return (bytes.map { Data(bytes: $0, count: Int(size)) } ?? Data(), item)
    }

    #if DEBUG
    private static let file = BloodFiles.home.appending(path: "debug-secrets.plist")
    private static var all: [String: Data] { (try? Data(contentsOf: file)).flatMap { try? PropertyListDecoder().decode([String: Data].self, from: $0) } ?? [:] }
    private static func save(_ secrets: [String: Data]) throws {
        try PropertyListEncoder().encode(secrets).write(to: file, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
        NSLog("Blood: this debug build keeps secrets in a plain file, %@. A release build uses the keychain.", file.path)
    }
    static func get(_ key: String) throws -> Data? { all[key] }
    static func put(_ key: String, _ value: Data) throws { try save(all.merging([key: value]) { $1 }) }
    static func remove(_ key: String) throws { try save(all.filter { $0.key != key }) }
    #else
    static func get(_ key: String) throws -> Data? { try find(key)?.0 }
    static func put(_ key: String, _ value: Data) throws {
        try value.withUnsafeBytes { bytes in
            let start = bytes.baseAddress ?? UnsafeRawPointer(bitPattern: 1)!
            if let (_, item) = try find(key) { return try check(call("SecKeychainItemModifyAttributesAndData", Change.self)(item, nil, UInt32(value.count), start)) }
            try check(call("SecKeychainAddGenericPassword", Add.self)(nil, UInt32(service.utf8.count), service, UInt32(key.utf8.count), key, UInt32(value.count), start, nil))
        }
    }
    static func remove(_ key: String) throws { if let (_, item) = try find(key) { try check(call("SecKeychainItemDelete", Delete.self)(item)) } }
    #endif
}
#endif
