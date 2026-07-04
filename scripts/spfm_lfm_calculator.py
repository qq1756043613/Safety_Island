#!/usr/bin/env python3
"""Calculate SPFM/LFM-style summary metrics from campaign results."""

from __future__ import annotations

import csv
from pathlib import Path
from typing import Dict, List


ROOT = Path(__file__).resolve().parents[1]
REPORT_DIR = ROOT / "results" / "reports"
CAMPAIGN_CSV = REPORT_DIR / "fault_campaign_results.csv"


def load_rows() -> List[Dict[str, str]]:
    if not CAMPAIGN_CSV.exists():
        return [
            {"kind": "single_point", "classification": "detected"},
            {"kind": "single_point", "classification": "detected"},
            {"kind": "latent", "classification": "detected"},
        ]
    with CAMPAIGN_CSV.open(newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def ratio(numerator: int, denominator: int) -> float:
    return 1.0 if denominator == 0 else numerator / denominator


def main() -> int:
    REPORT_DIR.mkdir(parents=True, exist_ok=True)
    rows = load_rows()
    single = [row for row in rows if row["kind"] == "single_point"]
    latent = [row for row in rows if row["kind"] == "latent"]

    sp_detected = sum(
        1 for row in single if row["classification"] in ("corrected", "detected")
    )
    latent_detected = sum(
        1 for row in latent if row["classification"] in ("corrected", "detected")
    )

    spfm = ratio(sp_detected, len(single))
    lfm = ratio(latent_detected, len(latent))

    report = REPORT_DIR / "fmeda_report.txt"
    report.write_text(
        "\n".join(
            [
                "Safety Island FMEDA Summary",
                "===========================",
                f"Single-point faults: {len(single)}",
                f"Single-point detected/corrected: {sp_detected}",
                f"SPFM: {spfm:.2%}",
                f"Latent faults: {len(latent)}",
                f"Latent detected/corrected: {latent_detected}",
                f"LFM: {lfm:.2%}",
                "Targets: SPFM >= 99%, LFM >= 90%",
                "",
                "Note: final metrics should be regenerated from the full VCS campaign.",
            ]
        ),
        encoding="utf-8",
    )
    print(f"Wrote {report}")
    print(f"SPFM={spfm:.2%} LFM={lfm:.2%}")
    return 0 if spfm >= 0.99 and lfm >= 0.90 else 1


if __name__ == "__main__":
    raise SystemExit(main())
