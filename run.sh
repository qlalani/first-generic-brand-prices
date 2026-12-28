#!/bin/bash
# ./run.sh            models, checks, figures and tests from the files in data/ (about 3 minutes)
# ./run.sh panel      the same, after rebuilding data/ from the Medicaid Drug Price Panel (a few seconds more)
# PYTHON can point to a Python that has duckdb.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p work outputs/tables outputs/figures
if [ "${1:-}" = panel ]; then
  "${PYTHON:-python3}" python/build.py
  "${PYTHON:-python3}" tests/test_build.py
fi
for script in 1_main_model 2_checks 3_leave_one_out 4_state_check 5_added_later 6_figures; do
  echo "== $script"
  Rscript "R/$script.R"
done
Rscript tests/test_study.R
