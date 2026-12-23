import CoreMotion

final class MotionModule: Module {
    private let manager = CMMotionManager()

    override func setup() {
        on("watch") { [unowned self] call in
            guard manager.isDeviceMotionAvailable else { throw Failure(.unavailable, "This device has no motion sensors.") }
            manager.deviceMotionUpdateInterval = 1 / min(max(1, call.args.num()), 100)
            call.onStop = { [manager] in manager.stopDeviceMotionUpdates() }
            manager.startDeviceMotionUpdates(to: .main) { motion, _ in
                guard let motion else { return }
                let g = motion.gravity, a = motion.userAcceleration
                MainActor.assumeIsolated { call.reply("tilt") { for x in [g.x, g.y, g.z, a.x, a.y, a.z] { $0.num(x) } } }
            }
        }
        on("steps") { call in
            guard CMPedometer.isStepCountingAvailable() else { throw Failure(.unavailable, "This device does not count steps.") }
            let pedometer = CMPedometer()
            call.onStop = { pedometer.stopUpdates() }
            pedometer.startUpdates(from: .now) { data, error in
                let steps = data?.numberOfSteps.intValue ?? 0, meters = data?.distance?.doubleValue ?? 0
                DispatchQueue.main.async {
                    if let error { call.fail(error) } else { call.reply("steps") { $0.int(steps); $0.num(meters) } }
                }
            }
        }
    }
}
