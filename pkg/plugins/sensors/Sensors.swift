import CoreMotion

final class SensorsPlugin: Plugin, SensorsCalls {
    private let manager = CMMotionManager(), pedometer = CMPedometer()

    func watch(timesPerSecond: Double, answers: Answers<SensorsEvent>) async throws {
        // Its own manager, as `attitude`: all calls share one CMMotionManager would let the end of one stop the others.
        let own = CMMotionManager()
        guard own.isDeviceMotionAvailable else { throw Failure(.unavailable, "This device has no motion sensors.") }
        own.deviceMotionUpdateInterval = 1 / min(max(1, timesPerSecond), 100)
        answers.onStop { own.stopDeviceMotionUpdates() }
        own.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let motion else { return }
            let g = motion.gravity, a = motion.userAcceleration
            MainActor.assumeIsolated { answers.send(.tilt(x: g.x, y: g.y, z: g.z, pushX: a.x, pushY: a.y, pushZ: a.z)) }
        }
    }

    /// The yaw it began at.
    @MainActor private final class Began { var yaw: Double? }

    func attitude(timesPerSecond: Double, answers: Answers<SensorsEvent>) async throws {
        let own = CMMotionManager(), began = Began()
        guard own.isDeviceMotionAvailable else { throw Failure(.unavailable, "This device has no motion sensors.") }
        own.deviceMotionUpdateInterval = 1 / min(max(1, timesPerSecond), 100)
        answers.onStop { own.stopDeviceMotionUpdates() }
        own.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let now = motion?.attitude else { return }
            let pitch = now.pitch, roll = now.roll, yaw = now.yaw
            MainActor.assumeIsolated {
                let from = began.yaw ?? yaw
                began.yaw = from
                answers.send(.attitude(pitch: pitch, roll: roll, yaw: atan2(sin(yaw - from), cos(yaw - from))))
            }
        }
    }

    func here() async throws -> SensorsEvent {
        func has(_ yes: Bool) -> NativeHere { yes ? .yes : .noneHere }
        return .here(SensorsHere(accelerometer: has(manager.isAccelerometerAvailable), gyroscope: has(manager.isGyroAvailable), magnetometer: has(manager.isMagnetometerAvailable),
                                barometer: has(CMAltimeter.isRelativeAltitudeAvailable()), light: .noneHere, steps: has(CMPedometer.isStepCountingAvailable()),
                                history: has(CMPedometer.isStepCountingAvailable()), angles: has(manager.isDeviceMotionAvailable)))
    }

    func sense(sensor: SensorsSensor, timesPerSecond: Double, answers: Answers<SensorsEvent>) async throws {
        let every = 1 / min(max(1, timesPerSecond), 100)
        // CoreMotion has one stream a sensor in a manager, and each call gets its own.
        let own = CMMotionManager()
        let send = { (x: Double, y: Double, z: Double) in answers.send(.reading(sensor: sensor, x: x, y: y, z: z)) }
        switch sensor {
        case .accelerometer:
            guard own.isAccelerometerAvailable else { throw Failure(.unavailable, "This device has no accelerometer.") }
            own.accelerometerUpdateInterval = every
            answers.onStop { own.stopAccelerometerUpdates() }
            own.startAccelerometerUpdates(to: .main) { data, _ in if let v = data?.acceleration { MainActor.assumeIsolated { send(v.x, v.y, v.z) } } }
        case .gyroscope:
            guard own.isGyroAvailable else { throw Failure(.unavailable, "This device has no gyroscope.") }
            own.gyroUpdateInterval = every
            answers.onStop { own.stopGyroUpdates() }
            own.startGyroUpdates(to: .main) { data, _ in if let v = data?.rotationRate { MainActor.assumeIsolated { send(v.x, v.y, v.z) } } }
        case .magnetometer:
            guard own.isMagnetometerAvailable else { throw Failure(.unavailable, "This device has no magnetometer.") }
            own.magnetometerUpdateInterval = every
            answers.onStop { own.stopMagnetometerUpdates() }
            own.startMagnetometerUpdates(to: .main) { data, _ in if let v = data?.magneticField { MainActor.assumeIsolated { send(v.x, v.y, v.z) } } }
        case .barometer:
            guard CMAltimeter.isRelativeAltitudeAvailable() else { throw Failure(.unavailable, "This device has no barometer.") }
            let altimeter = CMAltimeter()
            answers.onStop { altimeter.stopRelativeAltitudeUpdates() }
            altimeter.startRelativeAltitudeUpdates(to: .main) { data, error in
                MainActor.assumeIsolated {
                    if let error { return answers.fail(error) }
                    guard let data else { return }
                    answers.send(.pressure(hpa: data.pressure.doubleValue * 10, meters: data.relativeAltitude.doubleValue))
                }
            }
        case .light: throw Failure(.unavailable, "An iPhone does not tell apps how bright it is around it.")
        }
    }

    func access() async throws -> SensorsEvent {
        // A device that counts no steps has no question to ask, and `ask` would leave it open for ever.
        guard CMPedometer.isStepCountingAvailable() else { return .access(.allowed) }
        let may: NativeAccess = switch CMPedometer.authorizationStatus() {
        case .notDetermined: .canAsk
        case .authorized: .allowed
        case .restricted: .forbidden
        default: .settingsOnly
        }
        return .access(may)
    }
    func ask() async throws -> SensorsEvent {
        // Asking for the last second's steps is what shows the question.
        if CMPedometer.authorizationStatus() == .notDetermined && CMPedometer.isStepCountingAvailable() {
            await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in
                pedometer.queryPedometerData(from: .now.addingTimeInterval(-1), to: .now) { @Sendable _, _ in done.resume() }
            }
        }
        return try await access()
    }

    func history(from: Int, to: Int) async throws -> SensorsEvent {
        guard CMPedometer.isStepCountingAvailable() else { throw Failure(.unavailable, "This device does not count steps.") }
        return try await withCheckedThrowingContinuation { done in
            pedometer.queryPedometerData(from: Date(timeIntervalSince1970: Double(from)), to: Date(timeIntervalSince1970: Double(to))) { data, error in
                if let error { done.resume(throwing: error) }
                else { done.resume(returning: .history(steps: data?.numberOfSteps.intValue ?? 0, meters: data?.distance?.doubleValue ?? 0)) }
            }
        }
    }

    func steps(answers: Answers<SensorsEvent>) async throws {
        guard CMPedometer.isStepCountingAvailable() else { throw Failure(.unavailable, "This device does not count steps.") }
        let pedometer = CMPedometer()
        answers.onStop { pedometer.stopUpdates() }
        pedometer.startUpdates(from: .now) { data, error in
            let steps = data?.numberOfSteps.intValue ?? 0, meters = data?.distance?.doubleValue ?? 0
            DispatchQueue.main.async {
                if let error { answers.fail(error) } else { answers.send(.steps(steps: steps, meters: meters)) }
            }
        }
    }
}
