// What the iPhone host takes for a full phone and for a lost connection (pkg/native/ios/AppFiles.swift).
import Foundation

// The host's Objective-C has this in an app.
func BloodResources() -> URL { Bundle.main.bundleURL }

@main struct Tests {
    static func main() {
        let posix = NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
        precondition(bloodFull(posix))
        precondition(bloodFull(NSError(domain: NSCocoaErrorDomain, code: NSFileWriteOutOfSpaceError)))
        precondition(bloodFull(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotWriteToFile, userInfo: [NSUnderlyingErrorKey: posix])))
        precondition(!bloodFull(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotWriteToFile)))
        precondition(!bloodFull(NSError(domain: NSCocoaErrorDomain, code: NSFileNoSuchFileError)))
        print("✓ no room left")

        // A socket broken under the app, and what a phone in airplane mode or on a dead network says.
        precondition(bloodLost(NSError(domain: NSPOSIXErrorDomain, code: Int(ENOTCONN))) == "The connection was lost. Try again.")
        for code: URLError.Code in [.notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .timedOut,
                                    .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff, .callIsActive] {
            precondition(bloodLost(URLError(code)) != nil)
        }
        precondition(bloodLost(posix) == nil)
        precondition(bloodLost(URLError(.serverCertificateUntrusted)) == nil)
        precondition(bloodLost(URLError(.badServerResponse)) == nil)
        print("✓ lost connections")
    }
}
