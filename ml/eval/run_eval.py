"""Evaluate detector predictions against labels and gate on the fairness/safety
thresholds. Exit non-zero (fails CI) if any stratum breaches a ceiling.

Usage:
    python eval/run_eval.py --predictions preds.jsonl --labels labels.jsonl \
        --out eval/reports/latest.json [--max-false-good 0.05]

Each JSONL line pairs by index:
    preds.jsonl:  {"predicted_good": true}
    labels.jsonl: {"actual_good": false, "stratum": "lighting:dim"}
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from metrics import Sample, by_stratum, false_good_rate, recall_good


def _load(path: str) -> list[dict]:
    return [json.loads(line) for line in Path(path).read_text().splitlines() if line.strip()]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--predictions", required=True)
    ap.add_argument("--labels", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--max-false-good", type=float, default=0.05,
                    help="Per-stratum ceiling on the false good-frame rate.")
    args = ap.parse_args()

    preds, labels = _load(args.predictions), _load(args.labels)
    if len(preds) != len(labels):
        print(f"ERROR: {len(preds)} predictions vs {len(labels)} labels", file=sys.stderr)
        return 2

    samples = [
        Sample(predicted_good=bool(p["predicted_good"]),
               actual_good=bool(l["actual_good"]),
               stratum=l.get("stratum", "all"))
        for p, l in zip(preds, labels)
    ]

    report = {
        "overall": {
            "n": len(samples),
            "false_good_rate": false_good_rate(samples),
            "recall_good": recall_good(samples),
        },
        "by_stratum": by_stratum(samples),
        "max_false_good": args.max_false_good,
    }

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2))

    breaches = [
        (name, s["false_good_rate"])
        for name, s in report["by_stratum"].items()
        if s["false_good_rate"] > args.max_false_good
    ]
    print(json.dumps(report, indent=2))
    if breaches:
        for name, rate in breaches:
            print(f"FAIL: stratum '{name}' false-good-rate {rate:.3f} > {args.max_false_good}",
                  file=sys.stderr)
        return 1
    print("PASS: all strata within the false-good-frame ceiling.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
