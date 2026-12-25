// What the iPhone host takes for a full phone (pkg/native/ios/AppFiles.swift).
import Foundation

@main struct Tests {
    static func main() {
        let posix = NSError(domain: NSPOSIXErrorDomain, code: Int(ENOSPC))
        precondition(bloodFull(posix))
        precondition(bloodFull(NSError(domain: NSCocoaErrorDomain, code: NSFileWriteOutOfSpaceError)))
        precondition(bloodFull(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotWriteToFile, userInfo: [NSUnderlyingErrorKey: posix])))
        precondition(!bloodFull(NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotWriteToFile)))
        precondition(!bloodFull(NSError(domain: NSCocoaErrorDomain, code: NSFileNoSuchFileError)))
        print("✓ no room left")
    }
}
