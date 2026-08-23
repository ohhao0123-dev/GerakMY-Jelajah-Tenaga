import AVFoundation
import QuartzCore
import SwiftUI

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    let cameraPosition: AVCaptureDevice.Position

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.configure(session: session, cameraPosition: cameraPosition)
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.configure(session: session, cameraPosition: cameraPosition)
    }
}

final class PreviewView: UIView {
    let previewLayer = AVCaptureVideoPreviewLayer()
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var cameraPosition: AVCaptureDevice.Position = .unspecified

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.addSublayer(previewLayer)
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        layer.addSublayer(previewLayer)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 0, bounds.height > 0 else { return }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        previewLayer.frame = bounds
        applyOrientation()
        CATransaction.commit()
    }

    func configure(session: AVCaptureSession, cameraPosition: AVCaptureDevice.Position) {
        let needsReconfiguration = previewLayer.session !== session || self.cameraPosition != cameraPosition
        previewLayer.session = session
        previewLayer.videoGravity = .resizeAspectFill
        guard needsReconfiguration else { return }
        self.cameraPosition = cameraPosition
        refreshRotationCoordinator()
        setNeedsLayout()
    }

    private func refreshRotationCoordinator() {
        guard
            let input = previewLayer.session?.inputs
                .compactMap({ $0 as? AVCaptureDeviceInput })
                .first(where: { $0.device.position == cameraPosition })
        else { return }
        rotationCoordinator = AVCaptureDevice.RotationCoordinator(device: input.device, previewLayer: previewLayer)
        applyOrientation()
    }

    private func applyOrientation() {
        guard let connection = previewLayer.connection else { return }
        if let rotationCoordinator {
            let angle = rotationCoordinator.videoRotationAngleForHorizonLevelPreview
            if connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = cameraPosition == .front
        }
    }
}

struct PoseSkeletonOverlay: View {
    let joints: [PoseJoint: CGPoint]

    private let connections: [(PoseJoint, PoseJoint)] = [
        (.neck, .leftShoulder), (.neck, .rightShoulder),
        (.leftShoulder, .leftElbow), (.leftElbow, .leftWrist),
        (.rightShoulder, .rightElbow), (.rightElbow, .rightWrist),
        (.neck, .root),
        (.root, .leftHip), (.root, .rightHip),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee), (.rightKnee, .rightAnkle)
    ]

    var body: some View {
        Canvas { context, size in
            func point(_ joint: PoseJoint) -> CGPoint? {
                guard let normalized = joints[joint] else { return nil }
                return CGPoint(x: normalized.x * size.width, y: (1 - normalized.y) * size.height)
            }

            for (from, to) in connections {
                guard let start = point(from), let end = point(to) else { continue }
                var path = Path()
                path.move(to: start)
                path.addLine(to: end)
                context.stroke(path, with: .color(GerakTheme.gold), lineWidth: 4)
            }
            for joint in PoseJoint.allCases {
                guard let p = point(joint) else { continue }
                context.fill(Path(ellipseIn: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10)), with: .color(.white))
            }
        }
        .allowsHitTesting(false)
    }
}
