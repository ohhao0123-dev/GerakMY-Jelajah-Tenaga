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
    var onMeasurement: ((SquatMeasurement) -> Void)?

    @ObservationIgnored private let sessionQueue = DispatchQueue(label: "my.gerak.camera.session")
    @ObservationIgnored private let visionQueue = DispatchQueue(label: "my.gerak.camera.vision")
    @ObservationIgnored private let request = VNDetectHumanBodyPoseRequest()
    @ObservationIgnored private var configured = false
    @ObservationIgnored private var frameCounter = 0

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

    private func configureAndStart() -> Bool {
        if !configured {
            session.beginConfiguration()
            session.sessionPreset = .high

            guard
                let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                let input = try? AVCaptureDeviceInput(device: camera),
                session.canAddInput(input)
            else {
                session.commitConfiguration()
                return false
            }
            session.addInput(input)

            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.setSampleBufferDelegate(self, queue: visionQueue)
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                return false
            }
            session.addOutput(output)
            if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
                connection.isVideoMirrored = true
            }
            session.commitConfiguration()
            configured = true
        }

        if !session.isRunning { session.startRunning() }
        let running = session.isRunning
        DispatchQueue.main.async { self.isRunning = running }
        return running
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameCounter += 1
        guard frameCounter.isMultiple(of: 2) else { return }

        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .leftMirrored, options: [:])
        do {
            try handler.perform([request])
            guard let observation = request.results?.first else { return }
            let points = try observation.recognizedPoints(.all)
            guard let result = Self.measure(points) else { return }
            DispatchQueue.main.async {
                self.latestJoints = result.joints
                self.onMeasurement?(result.measurement)
            }
        } catch {
            return
        }
    }

    private static func measure(
        _ points: [VNHumanBodyPoseObservation.JointName: VNRecognizedPoint]
    ) -> (joints: [PoseJoint: CGPoint], measurement: SquatMeasurement)? {
        let map: [(PoseJoint, VNHumanBodyPoseObservation.JointName)] = [
            (.neck, .neck), (.root, .root),
            (.leftShoulder, .leftShoulder), (.rightShoulder, .rightShoulder),
            (.leftHip, .leftHip), (.rightHip, .rightHip),
            (.leftKnee, .leftKnee), (.rightKnee, .rightKnee),
            (.leftAnkle, .leftAnkle), (.rightAnkle, .rightAnkle)
        ]

        var joints: [PoseJoint: CGPoint] = [:]
        var confidences: [Double] = []
        for (joint, visionName) in map {
            guard let point = points[visionName], point.confidence >= 0.25 else { continue }
            joints[joint] = point.location
            confidences.append(Double(point.confidence))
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
        guard !angles.isEmpty else { return nil }

        let torsoAlignment = torsoAlignmentScore(joints: joints)
        let symmetry: Double
        if angles.count == 2 {
            symmetry = max(0, min(1, 1 - abs(angles[0] - angles[1]) / 35))
        } else {
            symmetry = 0.72
        }

        let fullBody = [.leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle]
            .allSatisfy { joints[$0] != nil }
        let kneeTracking = trackingScore(joints: joints)
        let confidence = confidences.isEmpty ? 0 : confidences.reduce(0, +) / Double(confidences.count)
        let measurement = SquatMeasurement(
            kneeAngle: angles.reduce(0, +) / Double(angles.count),
            confidence: confidence,
            fullBodyVisible: fullBody,
            kneeTrackingScore: kneeTracking,
            torsoAlignmentScore: torsoAlignment,
            bilateralSymmetryScore: symmetry
        )
        return (joints, measurement)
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
