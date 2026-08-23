# GerakMY iOS

GerakMY is a native iOS 17 SwiftUI prototype for the “AI for a Better Malaysia” hackathon. Camera-verified squats generate **tenaga** that restores a trail of Malaysian landmarks. State challenges are normalized by population so smaller states can compete fairly.

## What is implemented

- MapKit mission trail across Kuala Lumpur, Melaka, Pulau Pinang, Sabah, and Sarawak.
- AVFoundation camera capture with Vision human-body pose detection, processed on-device.
- A deterministic squat state machine that requires standing, controlled descent, valid depth, and a return to standing. Shallow or poorly framed movement is rejected.
- Staged landmark construction/power-up animation driven by verified rep progress.
- Simulator-safe demo button, so the pitch still works without a camera or network.
- Population-normalized state leaderboard using official 2026 state population figures from data.gov.my. Completion counts are clearly marked as demo fixtures.

## Build and run

1. On a Mac with Xcode 16 or newer, open `GerakMY.xcodeproj`.
2. Select the **GerakMY** target, then choose your Apple Development Team under Signing & Capabilities.
3. Choose an iPhone running iOS 17 or later and press Run.
4. On a real iPhone, allow camera access and keep the full body visible. On Simulator, tap **LIVE** to switch to **DEMO**, then tap **Simulate squat**.
5. Run `GerakMYTests` to verify the rep counter rejects shallow and incomplete movement.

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

## Evidence boundary

Population source: [Population Table: States — data.gov.my](https://data.gov.my/data-catalogue/population_state), licensed CC BY 4.0. Raw camera frames remain on-device and are not persisted by this prototype.
