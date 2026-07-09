# Model Evaluation — accuracy + fairness

The evaluation here protects a **safety** property: blind/low-vision users
cannot visually catch a bad detection, so the detector must not fail silently or
unevenly. See `ml/model_card.md`.

## What we measure

1. **False "good frame" rate** — the primary gate (threat model #6). A confirmed
   capture the downstream reader would reject. Must stay below the configured
   ceiling in *every* stratum.
2. Rectangle precision/recall; skew/blur/glare error vs. labels.
3. Per-stratum breakdowns: skin tone (hands in frame), document type, lighting,
   device tier.
4. On-device latency (proxy) and stability across frames.

## Layout

```
eval/
  run_eval.py        # entry point: loads predictions + labels, emits report
  metrics.py         # metric implementations (precision/recall, false-good-rate)
  strata.py          # stratification (documented, auditable)
  datasets/          # references/manifests only — NO user data committed
  reports/           # generated; git-ignored
```

## Run

```sh
cd ml
python -m venv .venv && source .venv/bin/activate
pip install -r eval/requirements.txt
python eval/run_eval.py --predictions preds.jsonl --labels labels.jsonl --out eval/reports/latest.json
```

The CI job fails if the false-good-frame rate exceeds the ceiling in any
stratum, or if any stratum regresses beyond tolerance vs. the baseline.
