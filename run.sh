#!/bin/bash
# ./run.sh            models, checks, figures and tests from the files in data/ (about 3 minutes)
# ./run.sh raw        the same, after building data/ from the raw files in raw/ (about 30 seconds more, once downloaded)
# PYTHON can point to a Python that has duckdb.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p work outputs/tables outputs/figures
if [ "${1:-}" = raw ]; then
  "${PYTHON:-python3}" python/00_download.py
  "${PYTHON:-python3}" python/build.py
  "${PYTHON:-python3}" tests/test_build.py
fi
for script in 1_main_model 2_checks 3_leave_one_out 4_state_check 5_added_later 6_figures; do
  echo "== $script"
  Rscript "R/$script.R"
done
Rscript tests/test_study.R
