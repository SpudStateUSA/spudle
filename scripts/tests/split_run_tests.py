#!/usr/bin/env python3
"""Regenerate scripts/tests/suites from run_tests.gd (dev only)."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent
RUN = ROOT / "run_tests.gd"

# See repository history for full splitter; run manually when adding _test_* functions.

if __name__ == "__main__":
    print("Edit suites directly or extend this script; split is already applied in-tree.")
