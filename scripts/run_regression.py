#!/usr/bin/env python3
"""Run the Safety Island VCS regression and summarize logs."""

from __future__ import annotations

import json
import subprocess
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SIM_DIR = ROOT / "sim"
REPORT_DIR = ROOT / "results" / "reports"

TESTS = [
    "smoke",
    "config",
    "normal",
    "timeout",
    "error",
    "stress",
    "ooo",
    "interleaving",
    "parity",
    "stuckat",
    "transient",
]


def run_make(target: str) -> dict:
    proc = subprocess.run(
        ["make", target],
        cwd=SIM_DIR,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        check=False,
    )
    return {
        "target": target,
        "returncode": proc.returncode,
        "passed": proc.returncode == 0 and "UVM_ERROR" not in proc.stdout,
        "log_tail": proc.stdout[-4000:],
    }


def main() -> int:
    REPORT_DIR.mkdir(parents=True, exist_ok=True)
    results = [run_make(test) for test in TESTS]
    summary = {
        "total": len(results),
        "passed": sum(1 for item in results if item["passed"]),
        "failed": [item["target"] for item in results if not item["passed"]],
        "results": results,
    }
    out = REPORT_DIR / "regression_summary.json"
    out.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(f"Wrote {out}")
    return 0 if not summary["failed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
