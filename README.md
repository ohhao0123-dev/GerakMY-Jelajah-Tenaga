# GerakMY iOS

GerakMY is a native iOS 17 SwiftUI prototype for the “AI for a Better Malaysia” hackathon. Camera-verified squats generate **tenaga** that restores a trail of Malaysian landmarks. State challenges are normalized by population so smaller states can compete fairly.

## What is implemented

- A four-step first-run tutorial followed by a three-rep, Simulator-safe trial round.
- MapKit mission trail across Kuala Lumpur, Melaka, Pulau Pinang, Sabah, and Sarawak.
- AVFoundation camera capture with Vision human-body pose detection, processed on-device.
- Deterministic exercise state machines for squat, lunge, leg raise, and plank. Squat and lunge require complete movement cycles; leg raise and plank progress require sustained correct alignment and are measured in seconds. Shallow, incomplete, or poorly framed movement is rejected.
- Live detection diagnostics show pose-lock state, visible-joint count, framing guidance, and knee angle instead of failing silently.
- Device-aware portrait camera rotation, with an in-session front/back camera switcher.
- A light-mode mission control panel with four selectable exercises, image-based selector icons, and matching correct-form references that expand on tap.
- Malay, English, and Mandarin coaching. Rejected form is latched for the whole movement, produces no rep, and announces a retry through Azure Speech with an offline iOS voice fallback.
- Staged landmark construction/power-up animation driven by verified rep progress.
- Simulator-safe demo button, so the pitch still works without a camera or network.
- A check-in calendar, weekly activity chart, and persistent-looking prototype progress state.
- Population-normalized participation and population charts using official 2026 state population figures from data.gov.my. Completion counts are clearly marked as demo fixtures.
- Community event discovery, join/leave interactions, a safe hosting draft, friend discovery mock-ups, and a working promo share link. Nearby people and events are labelled as prototype data.
- A Malaysia-first welcome journey, short tutorial, and simulator-friendly trial round.
- A floating four-destination drawer for Home, Workouts, Progress, and Profile.
- Six photo-led Malaysian landmark missions with local names, descriptions, coordinates, and source attribution.
- **LencanaMY** achievement badges, **Power points**, and a **Rakan Gerak** fitting room with redeemable Malaysian character outfits.
- A GerakMY app icon derived from the supplied Move. Perform. Malaysia artwork.

## Build and run

1. On a Mac with Xcode 16 or newer, open `GerakMY.xcodeproj`.
2. Select the **GerakMY** target, then choose your Apple Development Team under Signing & Capabilities.
3. Choose an iPhone running iOS 17 or later and press Run.
4. On a real iPhone, allow camera access, place the phone upright, and step back until the app reports **Pose locked**. Use the camera-rotate button to change between front and back cameras. On Simulator, use **DEMO** and tap **Simulate squat**; Simulator results do not validate live pose detection.
5. Run `GerakMYTests` to verify squat rejection, the lunge cycle, and timed leg-raise and plank holds.

### Azure Speech coaching

The project intentionally does not commit Speech credentials. In the **GerakMY** target's Build Settings, add these two user-defined settings for both Debug and Release:

- `AZURE_SPEECH_KEY`: the key for your Azure Speech resource
- `AZURE_SPEECH_REGION`: the resource region, for example `southeastasia`

The values are substituted into `Info.plist` at build time. If either setting is absent or Azure cannot be reached, the app keeps working with the matching iOS device voice. For production, proxy Speech requests through a server and rotate any key that has been pasted into chat or committed elsewhere.

To replay onboarding during testing, delete the app from the Simulator/device and run again. The completion flag is stored with `AppStorage`.

From Terminal on that Mac, the equivalent validation command is:

```sh
chmod +x validate-on-mac.sh
./validate-on-mac.sh
```

## Hackathon architecture

- **iPhone + Apple Vision:** owns camera privacy, body landmarks, squat validation, and rep events.
- **OpenClaw + Qwen:** proposed orchestration layer for multilingual coaching, mission selection, accessibility, and impact narration. It consumes verified events; it never decides whether a rep happened.
- **Devin:** development and deployment workflow for the iOS client and the small server-side orchestration service.
- **data.gov.my:** official population denominator for fair, per-10,000 state rankings.

Keep ModelScope and OpenClaw credentials on the orchestration server or in developer-only configuration. Never embed them in the iOS bundle. The native demo intentionally works without those credentials.

## Reference mechanics, reinterpreted

- The virtual-world reference becomes an original Malaysian landmark trail.
- The city-builder reference becomes staged restoration powered by movement.
- The exercise reference becomes on-device form checking, verified reps, rewards, and recovery cues.

No reference artwork, layouts, names, or assets are copied.

## Gym Mentor AI adaptation

The app does not embed the referenced Python/Streamlit runtime. It adapts useful deterministic movement mechanics for native iOS: squat and lunge joint angles, timed leg-raise alignment, timed plank body-line holds, visibility gating, bilateral comparison, and torso feedback. Apple Vision supplies body landmarks locally, and GerakMY's own Swift state machines remain the authority for verified progress. See `THIRD_PARTY_NOTICES.md` for attribution.

The native implementation was further checked against Apple documentation and the MIT-licensed RepCounterSDK Swift reference. The resulting camera path uses upright portrait pixel buffers, Vision-native YUV input where supported, bilateral lower-body landmarks, and hysteresis-style state transitions. See `POSE_DETECTION_RESEARCH.md` for the decision record and physical-device test protocol.

## Evidence boundary

Population source: [Population Table: States — data.gov.my](https://data.gov.my/data-catalogue/population_state), Department of Statistics Malaysia, data as of 2026, licensed CC BY 4.0. The app uses rows where sex, age, and ethnicity are all `overall`; population is expressed in thousands. Raw camera frames remain on-device and are not persisted by this prototype.
