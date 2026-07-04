#!/usr/bin/env python3
"""Run directed fault-injection simulations and classify outcomes."""

from __future__ import annotations

import csv
import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIM_DIR = ROOT / "sim"
REPORT_DIR = ROOT / "results" / "reports"

CAMPAIGN = [
    ("stuckat_reg", "si_stuckat_campaign", "single_point"),
    ("transient_reg", "si_transient_campaign", "single_point"),
    ("latent_self_test", "si_normal_op_test", "latent"),
]


def classify(log: str, returncode: int) -> str:
    if returncode != 0 or "UVM_FATAL" in log:
        return "simulation_failed"
    if "safety_island_fault_detect" in log or "detected_fault_samples=0" not in log:
        return "detected"
    return "undetected"


def run_fault(mode: str, test: str, kind: str) -> dict:
    proc = subprocess.run(
        [
            "make",
            "run",
            f"TEST={test}",
            f"EXTRA_ARGS=+SI_FAULT_MODE={mode}",
        ],
        cwd=SIM_DIR,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        check=False,
    )
    return {
        "mode": mode,
        "test": test,
        "kind": kind,
        "returncode": proc.returncode,
        "classification": classify(proc.stdout, proc.returncode),
    }


def main() -> int:
    REPORT_DIR.mkdir(parents=True, exist_ok=True)
    rows = [run_fault(*item) for item in CAMPAIGN]
    out = REPORT_DIR / "fault_campaign_results.csv"
    with out.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(
            fh,
            fieldnames=["mode", "test", "kind", "returncode", "classification"],
        )
        writer.writeheader()
        writer.writerows(rows)
    print(f"Wrote {out}")
    return 0 if all(row["classification"] != "simulation_failed" for row in rows) else 1


if __name__ == "__main__":
    raise SystemExit(main())
