import AVFoundation
import CoreGraphics
import Observation
import Vision

@Observable
final class PoseCameraService: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    var isRunning = false
    var authorizationDenied = false
    var latestJoints: [PoseJoint: CGPoint] = [:]
    var onMeasurement: ((SquatMeasurement) -> Void)?

    @ObservationIgnored private let sessionQueue = DispatchQueue(label: "my.gerak.camera.session")
    @ObservationIgnored private let visionQueue = DispatchQueue(label: "my.gerak.camera.vision")
    @ObservationIgnored private let request = VNDetectHumanBodyPoseRequest()
    @ObservationIgnored private var configured = false
    @ObservationIgnored private var frameCounter = 0

    func requestAndStart() async {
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
            return
        }
        sessionQueue.async { [weak self] in
            self?.configureAndStart()
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning { self.session.stopRunning() }
            DispatchQueue.main.async { self.isRunning = false }
        }
    }

    private func configureAndStart() {
        if !configured {
            session.beginConfiguration()
            session.sessionPreset = .high

            guard
                let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                let input = try? AVCaptureDeviceInput(device: camera),
                session.canAddInput(input)
            else {
                session.commitConfiguration()
                DispatchQueue.main.async { self.authorizationDenied = true }
                return
            }
            session.addInput(input)

            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.setSampleBufferDelegate(self, queue: visionQueue)
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                return
            }
            session.addOutput(output)
            if let connection = output.connection(with: .video), connection.isVideoMirroringSupported {
                connection.isVideoMirrored = true
            }
            session.commitConfiguration()
            configured = true
        }

        guard !session.isRunning else { return }
        session.startRunning()
        DispatchQueue.main.async { self.isRunning = true }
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

        let fullBody = [.leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle]
            .allSatisfy { joints[$0] != nil }
        let kneeTracking = trackingScore(joints: joints)
        let confidence = confidences.isEmpty ? 0 : confidences.reduce(0, +) / Double(confidences.count)
        let measurement = SquatMeasurement(
            kneeAngle: angles.reduce(0, +) / Double(angles.count),
            confidence: confidence,
            fullBodyVisible: fullBody,
            kneeTrackingScore: kneeTracking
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
}
