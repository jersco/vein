import CoreMotion

final class MotionModule: Module {
    private let manager = CMMotionManager(), pedometer = CMPedometer()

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
        on("here") { [unowned self] call in
            call.reply("here") { w in
                for x in [manager.isAccelerometerAvailable, manager.isGyroAvailable, manager.isMagnetometerAvailable, CMAltimeter.isRelativeAltitudeAvailable(), false,
                          CMPedometer.isStepCountingAvailable(), CMPedometer.isStepCountingAvailable()] { w.flag(x) }
            }
        }
        on("sense") { [unowned self] call in
            let sensor = call.args.int(), every = 1 / min(max(1, call.args.num()), 100)
            // CoreMotion has one stream a sensor in a manager, and each call gets its own.
            let own = CMMotionManager()
            let send = { (x: Double, y: Double, z: Double) in call.reply("reading") { $0.int(sensor); $0.num(x); $0.num(y); $0.num(z) } }
            switch sensor {
            case 0:
                guard own.isAccelerometerAvailable else { throw Failure(.unavailable, "This device has no accelerometer.") }
                own.accelerometerUpdateInterval = every
                call.onStop = { own.stopAccelerometerUpdates() }
                own.startAccelerometerUpdates(to: .main) { data, _ in if let v = data?.acceleration { MainActor.assumeIsolated { send(v.x, v.y, v.z) } } }
            case 1:
                guard own.isGyroAvailable else { throw Failure(.unavailable, "This device has no gyroscope.") }
                own.gyroUpdateInterval = every
                call.onStop = { own.stopGyroUpdates() }
                own.startGyroUpdates(to: .main) { data, _ in if let v = data?.rotationRate { MainActor.assumeIsolated { send(v.x, v.y, v.z) } } }
            case 2:
                guard own.isMagnetometerAvailable else { throw Failure(.unavailable, "This device has no magnetometer.") }
                own.magnetometerUpdateInterval = every
                call.onStop = { own.stopMagnetometerUpdates() }
                own.startMagnetometerUpdates(to: .main) { data, _ in if let v = data?.magneticField { MainActor.assumeIsolated { send(v.x, v.y, v.z) } } }
            case 3:
                guard CMAltimeter.isRelativeAltitudeAvailable() else { throw Failure(.unavailable, "This device has no barometer.") }
                let altimeter = CMAltimeter()
                call.onStop = { altimeter.stopRelativeAltitudeUpdates() }
                altimeter.startRelativeAltitudeUpdates(to: .main) { data, error in
                    MainActor.assumeIsolated {
                        if let error { return call.fail(error) }
                        guard let data else { return }
                        call.reply("pressure") { $0.num(data.pressure.doubleValue * 10); $0.num(data.relativeAltitude.doubleValue) }
                    }
                }
            default: throw Failure(.unavailable, "An iPhone does not tell apps how bright it is around it.")
            }
        }
        on("history") { [unowned self] call in
            let from = Date(timeIntervalSince1970: Double(call.args.int())), to = Date(timeIntervalSince1970: Double(call.args.int()))
            guard CMPedometer.isStepCountingAvailable() else { throw Failure(.unavailable, "This device does not count steps.") }
            pedometer.queryPedometerData(from: from, to: to) { data, error in
                let steps = data?.numberOfSteps.intValue ?? 0, meters = data?.distance?.doubleValue ?? 0
                DispatchQueue.main.async {
                    if let error { call.fail(error) } else { call.reply("history") { $0.int(steps); $0.num(meters) } }
                }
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
