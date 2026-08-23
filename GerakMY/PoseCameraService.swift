import AVFoundation
import CoreGraphics
import Observation
import Vision

enum CameraStartOutcome: Sendable, Equatable {
    case running
    case permissionDenied
    case unavailable
}

@Observable
final class PoseCameraService: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    var isRunning = false
    var authorizationDenied = false
    var cameraUnavailable = false
    var latestJoints: [PoseJoint: CGPoint] = [:]
    var trackingMessage = "Starting camera…"
    var trackingReady = false
    var trackedJointCount = 0
    var latestKneeAngle: Double?
    var cameraPosition: AVCaptureDevice.Position = .front
    var isSwitchingCamera = false
    var onMeasurement: ((PoseFrameMeasurement) -> Void)?

    @ObservationIgnored private let sessionQueue = DispatchQueue(label: "my.gerak.camera.session")
    @ObservationIgnored private let visionQueue = DispatchQueue(label: "my.gerak.camera.vision")
    @ObservationIgnored private let request = VNDetectHumanBodyPoseRequest()
    @ObservationIgnored private let videoOutput = AVCaptureVideoDataOutput()
    @ObservationIgnored private var captureRotationCoordinator: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var configured = false
    @ObservationIgnored private var frameCounter = 0
    @ObservationIgnored private var missedPoseFrames = 0

    func requestAndStart() async -> CameraStartOutcome {
        let granted: Bool
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            granted = true
        case .notDetermined:
            granted = await AVCaptureDevice.requestAccess(for: .video)
        default:
            granted = false
        }

        guard granted else {
            await MainActor.run { authorizationDenied = true }
            return .permissionDenied
        }

        return await withCheckedContinuation { continuation in
            sessionQueue.async { [weak self] in
                guard let self else {
                    continuation.resume(returning: .unavailable)
                    return
                }
                let started = self.configureAndStart()
                DispatchQueue.main.async {
                    self.cameraUnavailable = !started
                    self.trackingMessage = started
                        ? "Camera ready — step back until your full body is visible"
                        : "No camera is available on this device"
                    continuation.resume(returning: started ? .running : .unavailable)
                }
            }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning { self.session.stopRunning() }
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    func switchCamera() {
        guard !isSwitchingCamera else { return }
        isSwitchingCamera = true
        let requestedPosition: AVCaptureDevice.Position = cameraPosition == .front ? .back : .front

        sessionQueue.async { [weak self] in
            guard let self else { return }
            let switched = self.replaceCamera(with: requestedPosition)
            DispatchQueue.main.async {
                if switched {
                    self.cameraPosition = requestedPosition
                    self.latestJoints = [:]
                    self.trackedJointCount = 0
                    self.trackingReady = false
                    self.trackingMessage = "Camera switched — step back until your full body is visible"
                }
                self.isSwitchingCamera = false
            }
        }
    }

    private func configureAndStart() -> Bool {
        if !configured {
            session.beginConfiguration()
            session.sessionPreset = .hd1280x720

            guard
                let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: cameraPosition),
                let input = try? AVCaptureDeviceInput(device: camera),
                session.canAddInput(input)
            else {
                session.commitConfiguration()
                return false
            }
            session.addInput(input)

            videoOutput.alwaysDiscardsLateVideoFrames = true
            let preferredPixelFormat: OSType = videoOutput.availableVideoPixelFormatTypes.contains(kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)
                ? kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
                : kCVPixelFormatType_32BGRA
            videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: preferredPixelFormat]
            videoOutput.setSampleBufferDelegate(self, queue: visionQueue)
            guard session.canAddOutput(videoOutput) else {
                session.commitConfiguration()
                return false
            }
            session.addOutput(videoOutput)
            configureVideoConnection(for: camera)
            session.commitConfiguration()
            configured = true
        }

        if !session.isRunning { session.startRunning() }
        let running = session.isRunning
        DispatchQueue.main.async { self.isRunning = running }
        return running
    }

    private func replaceCamera(with position: AVCaptureDevice.Position) -> Bool {
        guard
            let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
            let newInput = try? AVCaptureDeviceInput(device: camera)
        else { return false }

        let oldInputs = session.inputs
        session.beginConfiguration()
        oldInputs.forEach(session.removeInput)

        guard session.canAddInput(newInput) else {
            oldInputs.filter { session.canAddInput($0) }.forEach { session.addInput($0) }
            if let oldDevice = oldInputs.compactMap({ ($0 as? AVCaptureDeviceInput)?.device }).first {
                configureVideoConnection(for: oldDevice)
            }
            session.commitConfiguration()
            return false
        }

        session.addInput(newInput)
        configureVideoConnection(for: camera)
        session.commitConfiguration()
        return true
    }

    private func configureVideoConnection(for camera: AVCaptureDevice) {
        let coordinator = AVCaptureDevice.RotationCoordinator(device: camera, previewLayer: nil)
        captureRotationCoordinator = coordinator
        guard let connection = videoOutput.connection(with: .video) else { return }

        let angle = coordinator.videoRotationAngleForHorizonLevelCapture
        if connection.isVideoRotationAngleSupported(angle) {
            connection.videoRotationAngle = angle
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = camera.position == .front
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameCounter += 1
        guard frameCounter.isMultiple(of: 2) else { return }

        // The capture connection supplies portrait, mirrored pixel buffers, so Vision
        // receives an upright image instead of needing a second orientation transform.
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([request])
            guard let observation = request.results?.first else {
                missedPoseFrames += 1
                if missedPoseFrames >= 6 {
                    DispatchQueue.main.async {
                        self.trackingReady = false
                        self.trackedJointCount = 0
                        self.latestKneeAngle = nil
                        self.latestJoints = [:]
                        self.trackingMessage = "No body detected — move farther back and face the camera"
                    }
                }
                return
            }
            missedPoseFrames = 0
            let points = try observation.recognizedPoints(.all)
            let result = Self.measure(points)
            DispatchQueue.main.async {
                self.latestJoints = result.joints
                self.trackedJointCount = result.joints.count
                guard let frame = result.measurement else {
                    self.trackingReady = false
                    self.latestKneeAngle = nil
                    self.trackingMessage = "Pose found — keep both hips, knees and ankles in frame"
                    return
                }
                let measurement = frame.squat
                self.latestKneeAngle = measurement.kneeAngle
                self.trackingReady = measurement.fullBodyVisible && measurement.confidence >= 0.35
                self.trackingMessage = self.trackingReady
                    ? "Pose locked · knee angle \(Int(measurement.kneeAngle.rounded()))°"
                    : "Step back until both legs and feet are visible"
                self.onMeasurement?(frame)
            }
        } catch {
            DispatchQueue.main.async {
                self.trackingReady = false
                self.trackingMessage = "Vision paused — hold the phone steady"
            }
        }
    }

    private static func measure(
        _ points: [VNHumanBodyPoseObservation.JointName: VNRecognizedPoint]
    ) -> (joints: [PoseJoint: CGPoint], measurement: PoseFrameMeasurement?) {
        let map: [(PoseJoint, VNHumanBodyPoseObservation.JointName)] = [
            (.neck, .neck), (.root, .root),
            (.leftShoulder, .leftShoulder), (.rightShoulder, .rightShoulder),
            (.leftElbow, .leftElbow), (.rightElbow, .rightElbow),
            (.leftWrist, .leftWrist), (.rightWrist, .rightWrist),
            (.leftHip, .leftHip), (.rightHip, .rightHip),
            (.leftKnee, .leftKnee), (.rightKnee, .rightKnee),
            (.leftAnkle, .leftAnkle), (.rightAnkle, .rightAnkle)
        ]

        var joints: [PoseJoint: CGPoint] = [:]
        var jointConfidences: [PoseJoint: Double] = [:]
        for (joint, visionName) in map {
            // FitPose uses 0.30 and RepCounterSDK uses 0.10. Keeping joints from
            // 0.20 lets the state machine judge the six lower-body points together
            // instead of discarding a usable ankle before a squat can be measured.
            guard let point = points[visionName], point.confidence >= 0.20 else { continue }
            joints[joint] = point.location
            jointConfidences[joint] = Double(point.confidence)
        }

        func angle(hip: PoseJoint, knee: PoseJoint, ankle: PoseJoint) -> Double? {
            guard let a = joints[hip], let b = joints[knee], let c = joints[ankle] else { return nil }
            let ba = CGVector(dx: a.x - b.x, dy: a.y - b.y)
            let bc = CGVector(dx: c.x - b.x, dy: c.y - b.y)
            let denominator = hypot(ba.dx, ba.dy) * hypot(bc.dx, bc.dy)
            guard denominator > 0 else { return nil }
            let cosine = max(-1, min(1, (ba.dx * bc.dx + ba.dy * bc.dy) / denominator))
            return acos(cosine) * 180 / .pi
        }

        let angles = [
            angle(hip: .leftHip, knee: .leftKnee, ankle: .leftAnkle),
            angle(hip: .rightHip, knee: .rightKnee, ankle: .rightAnkle)
        ].compactMap { $0 }
        guard !angles.isEmpty else { return (joints, nil) }

        let torsoAlignment = torsoAlignmentScore(joints: joints)
        let symmetry: Double
        if angles.count == 2 {
            symmetry = max(0, min(1, 1 - abs(angles[0] - angles[1]) / 35))
        } else {
            symmetry = 0.72
        }

        let lowerBody: [PoseJoint] = [.leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle]
        let lowerBodyConfidences = lowerBody.compactMap { jointConfidences[$0] }
        let fullBody = lowerBodyConfidences.count == lowerBody.count
        let kneeTracking = trackingScore(joints: joints)
        let confidence = lowerBodyConfidences.isEmpty
            ? 0
            : lowerBodyConfidences.reduce(0, +) / Double(lowerBodyConfidences.count)
        let squatMeasurement = SquatMeasurement(
            kneeAngle: angles.reduce(0, +) / Double(angles.count),
            confidence: confidence,
            fullBodyVisible: fullBody,
            kneeTrackingScore: kneeTracking,
            torsoAlignmentScore: torsoAlignment,
            bilateralSymmetryScore: symmetry
        )
        return (joints, PoseFrameMeasurement(joints: joints, squat: squatMeasurement))
    }

    private static func trackingScore(joints: [PoseJoint: CGPoint]) -> Double {
        let pairs: [(PoseJoint, PoseJoint)] = [(.leftKnee, .leftAnkle), (.rightKnee, .rightAnkle)]
        let offsets = pairs.compactMap { knee, ankle -> Double? in
            guard let k = joints[knee], let a = joints[ankle] else { return nil }
            return Double(abs(k.x - a.x))
        }
        guard !offsets.isEmpty else { return 0.5 }
        let meanOffset = offsets.reduce(0, +) / Double(offsets.count)
        return max(0, min(1, 1 - meanOffset * 4))
    }

    private static func torsoAlignmentScore(joints: [PoseJoint: CGPoint]) -> Double {
        guard
            let leftShoulder = joints[.leftShoulder], let rightShoulder = joints[.rightShoulder],
            let leftHip = joints[.leftHip], let rightHip = joints[.rightHip]
        else { return 0.65 }

        let shoulder = CGPoint(x: (leftShoulder.x + rightShoulder.x) / 2, y: (leftShoulder.y + rightShoulder.y) / 2)
        let hip = CGPoint(x: (leftHip.x + rightHip.x) / 2, y: (leftHip.y + rightHip.y) / 2)
        let deviationDegrees = atan2(abs(shoulder.x - hip.x), abs(shoulder.y - hip.y)) * 180 / .pi
        if deviationDegrees <= 18 { return 1 }
        if deviationDegrees <= 28 { return 0.8 }
        if deviationDegrees <= 35 { return 0.6 }
        return max(0.3, 1 - (deviationDegrees - 18) * 0.025)
    }
}
