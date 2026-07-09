# Model Training — aiming detector

Trains the on-device document/object boundary + quality detector whose outputs
feed the Guidance Engine. **This model never reads or identifies content** — it
only supports aiming (see `ml/model_card.md`).

## Principles

- **Consented, non-user data.** Training data is licensed/consented and does
  **not** include end users' captured documents. Nothing captured in the app is
  ever used for training (privacy policy §3).
- **Stratified from the start.** The training and eval splits are stratified by
  skin tone (hands in frame), document type, lighting, and device tier so
  fairness can be measured, not assumed.
- **On-device budget.** Architecture and quantization are chosen to hit the
  latency/thermal budget on mid-tier phones, exported to Core ML (iOS) and
  TFLite (Android).

## Pipeline (outline)

```
training/
  prepare_data.py    # build stratified manifests from consented sources
  train.py           # train boundary + quality heads
  export.py          # → .mlmodel (Core ML) and .tflite, quantized
  configs/           # hyperparameters, augmentations, strata definitions
```

## Definition of done for a model bump

- [ ] Eval passes on the stratified set (`ml/eval/`) with no stratum breaching
      the false-good-frame ceiling and no regression vs. baseline.
- [ ] On-device latency/battery within budget on the reference mid-tier device.
- [ ] `ml/model_card.md` updated (version, data, known failure modes).
- [ ] Exported artifacts checked into `mobile/shared/models/` via Git LFS.
