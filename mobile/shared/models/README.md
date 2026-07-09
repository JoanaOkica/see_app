# On-device model files

Compiled, quantized detector artifacts consumed by the app at runtime, fully
offline:

- `aiming_detector.mlmodel` — iOS (Core ML), loaded by `Vision/FrameAnalyzer.swift`
- `aiming_detector.tflite` — Android (TFLite/ML Kit), loaded by `vision/FrameAnalyzer.kt`

## Not committed as raw binaries

Model binaries are tracked with **Git LFS** (see `.gitattributes` rules in
`.gitignore`), not committed as raw blobs, to keep the repo lean and history
clean. Fetch with `git lfs pull` after cloning.

Each artifact is versioned alongside the app and documented in
[`../../../ml/model_card.md`](../../../ml/model_card.md). A model must pass the
stratified eval (`ml/eval/`) before its artifact lands here.

## Privacy

These models run entirely on-device. No frame is transmitted for inference, and
no user-captured content is used to produce them (see
[`../../../docs/PRIVACY_POLICY.md`](../../../docs/PRIVACY_POLICY.md) §3).
