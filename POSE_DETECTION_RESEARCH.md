# GerakMY pose-detection decision

## Outcome

Use Apple's native Vision framework with GerakMY's Swift squat state machine. Do not add YOLO, QuickPose, React Native, TensorFlow.js, or a downloaded pose model for the hackathon build.

This keeps inference on-device, adds no model weight to the app, requires no SDK key, and directly produces the hip, knee, and ankle landmarks needed for squat angles. GerakMY now follows the reliable portrait-camera and bilateral-hysteresis patterns found in Apple's guidance and the MIT-licensed RepCounterSDK reference.

## Evidence matrix

| Option | Mobile squat fit | Cost and dependency | Repository evidence | Decision |
|---|---|---|---|---|
| Apple Vision `VNDetectHumanBodyPoseRequest` | Direct 2D body joints; supported from iOS 14 | Built into iOS; on-device | Apple documents live camera body-pose extraction and fitness tracking | **Selected** |
| RepCounterSDK | Native Swift, Vision, bilateral squat gates and hysteresis | MIT; no key; very new and low adoption | Includes a Swift Package, demo camera and synthetic squat tests | Use as an attributed reference, not a runtime dependency |
| QuickPose / FitCount | Ready-made squat counters and Swift demo | SDK key; free for 10 monthly devices, then usage pricing | Maintained vendor demo, but proprietary service dependency | Backup only if commercial SDK use is accepted |
| FitPose | MoveNet squat detection works in React Native | TensorFlow.js/Expo runtime; repository has no licence file | One-star TypeScript prototype; `cameraTextureWidth` and height are set to zero in its current camera code | Do not port code; only compare public behaviour |
| YOLO via Core ML | Good for object boxes; YOLO-Pose variants can produce keypoints | Adds model conversion, bundle size and another inference path | No benefit over Vision for a single person doing squats | Reject for this use case |
| Older Core ML pose samples | Customisable pose estimation | Bundled model and maintenance burden | Popular PoseEstimation-CoreML sample targets Swift 4/Xcode 9-era APIs | Reject for the hackathon path |

## Failure risks addressed

1. The previous camera output relied on a hard-coded `.leftMirrored` interpretation without explicitly aligning the capture and preview connections. The new capture connection outputs a 90-degree portrait buffer, the preview uses the same orientation, and Vision reads the result as upright.
2. The previous average lower-body confidence gate was `0.70`, while live ankle confidence often falls during movement. Candidate implementations retain points around `0.10–0.30`. GerakMY now retains points at `0.20` and accepts a six-joint lower-body average of `0.35` while still requiring both hips, knees, and ankles.
3. Three stable analysed frames were required at both standing and depth, even though GerakMY analyses every second camera frame. Two stable frames preserve hysteresis without requiring the user to pause unnaturally at the bottom.
4. Detection failures were invisible. The camera screen now reports no body, partial body, pose lock, visible-joint count, and measured knee angle.
5. BGRA capture added unnecessary conversion and memory bandwidth. GerakMY requests native full-range bi-planar YUV when the device supports it, with BGRA only as fallback.

## Physical-device verification

Run this on an iPhone, not as a camera-accuracy test in Simulator:

1. Hold the phone upright in portrait and allow camera access.
2. Stand roughly 2–3 metres away with head, hips, knees, and feet visible.
3. Confirm the skeleton is drawn and the status changes to `Pose locked` with at least 6/10 joints.
4. Stand until the coach says `Ready`, squat until the displayed knee angle approaches 100 degrees, then return above 160 degrees.
5. Complete ten reps at slow, normal, and fast tempos. Record missed and double-counted reps.
6. Repeat in bright indoor light, lower light, loose clothing, and with a second person behind the subject.
7. Acceptance target for the hackathon demo: at least 9/10 clean reps counted, zero double counts, and an actionable framing message within two seconds when the body leaves frame.

## Sources

- [Apple: VNDetectHumanBodyPoseRequest](https://developer.apple.com/documentation/vision/vndetecthumanbodyposerequest)
- [Apple: Detect Body and Hand Pose with Vision](https://developer.apple.com/videos/play/wwdc2020/10653/)
- [Apple: Counting human body action repetitions in a live video feed](https://developer.apple.com/documentation/CreateMLComponents/counting-human-body-action-repetitions-in-a-live-video-feed)
- [Apple: Selecting an AVCaptureVideoDataOutput pixel format](https://developer.apple.com/documentation/technotes/tn3121-selecting-a-pixel-format-for-an-avcapturevideodataoutput)
- [RepCounterSDK](https://github.com/NazarKozak/RepCounterSDK)
- [QuickPose pricing](https://quickpose.ai/sdk-pricing/)
- [QuickPose FitCount demo](https://github.com/quickpose/FitCount)
- [FitPose](https://github.com/Co11inss/FitPose)
- [PoseEstimation-CoreML](https://github.com/tucan9389/PoseEstimation-CoreML)
