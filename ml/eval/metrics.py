"""Evaluation metrics for the aiming detector.

Deliberately dependency-free (stdlib only) so it runs anywhere in CI. The metric
that matters most is the *false good-frame rate*: how often the detector would
confirm a capture that the downstream reader rejects. For blind/low-vision users
this is a safety property, not just accuracy (see ml/model_card.md).
"""
from __future__ import annotations

from dataclasses import dataclass


@dataclass
class Sample:
    """One evaluated frame decision.

    predicted_good: model would confirm capture (all quality gates passed).
    actual_good:    ground-truth that the frame is genuinely readable/usable.
    stratum:        cohort label (e.g. skin tone, lighting, device tier).
    """
    predicted_good: bool
    actual_good: bool
    stratum: str = "all"


def false_good_rate(samples: list[Sample]) -> float:
    """Fraction of *predicted-good* frames that were actually bad.

    This is the safety-critical metric (threat model #6). Undefined (0.0) when
    the model predicted no good frames.
    """
    predicted_good = [s for s in samples if s.predicted_good]
    if not predicted_good:
        return 0.0
    false_goods = sum(1 for s in predicted_good if not s.actual_good)
    return false_goods / len(predicted_good)


def recall_good(samples: list[Sample]) -> float:
    """Of genuinely-good frames, how many the model would confirm.

    A low false-good-rate must not be achieved by simply never confirming; this
    guards the opposite failure (endless retries).
    """
    actual_good = [s for s in samples if s.actual_good]
    if not actual_good:
        return 0.0
    return sum(1 for s in actual_good if s.predicted_good) / len(actual_good)


def by_stratum(samples: list[Sample]) -> dict[str, dict[str, float]]:
    """Per-cohort report so no group is silently underserved (fairness gate)."""
    strata = sorted({s.stratum for s in samples})
    report: dict[str, dict[str, float]] = {}
    for name in strata:
        group = [s for s in samples if s.stratum == name]
        report[name] = {
            "n": float(len(group)),
            "false_good_rate": false_good_rate(group),
            "recall_good": recall_good(group),
        }
    return report
