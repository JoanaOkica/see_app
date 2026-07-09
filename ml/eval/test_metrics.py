"""Tests for the eval metrics. Run: pytest ml/eval/test_metrics.py"""
from metrics import Sample, by_stratum, false_good_rate, recall_good


def test_false_good_rate_counts_only_predicted_good():
    samples = [
        Sample(predicted_good=True, actual_good=False),   # false good
        Sample(predicted_good=True, actual_good=True),    # true good
        Sample(predicted_good=False, actual_good=False),  # ignored
    ]
    assert false_good_rate(samples) == 0.5


def test_false_good_rate_zero_when_none_predicted_good():
    assert false_good_rate([Sample(predicted_good=False, actual_good=True)]) == 0.0


def test_recall_good():
    samples = [
        Sample(predicted_good=True, actual_good=True),
        Sample(predicted_good=False, actual_good=True),
        Sample(predicted_good=False, actual_good=False),
    ]
    assert recall_good(samples) == 0.5


def test_by_stratum_separates_cohorts():
    samples = [
        Sample(True, False, stratum="dim"),
        Sample(True, True, stratum="bright"),
    ]
    report = by_stratum(samples)
    assert report["dim"]["false_good_rate"] == 1.0
    assert report["bright"]["false_good_rate"] == 0.0
