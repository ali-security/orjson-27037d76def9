#!/usr/bin/env bash
# Install the optional test dependencies that test/requirements.txt gates out on most
# platforms (numpy, pandas, psutil, pendulum, and tzdata for zoneinfo), so the tests that
# import them run instead of skipping. Only prebuilt wheels are taken: a package that has
# no wheel for this platform/Python is recorded with that reason and printed after the
# test run by `--report`, so every remaining skip in the log has a stated cause.
#
# usage: ci/seal-optional-test-deps.sh <pip install command...>   e.g. venv/bin/pip install
#        ci/seal-optional-test-deps.sh --report
# env:   SEAL_PLATFORM          label for the reason lines (target triple / Python version)
#        SEAL_OPTIONAL_EXCLUDE  "pkg=reason" entries separated by ';' that must not be installed
set -u
report=optional-test-deps-skipped.txt

if [ "${1:-}" = "--report" ]; then
    echo "=== optional test dependency report (${SEAL_PLATFORM:-this platform}) ==="
    if [ -s "$report" ]; then
        cat "$report"
    else
        echo "all optional test dependencies (numpy, pandas, psutil, pendulum, tzdata) installed"
    fi
    exit 0
fi

: > "$report"
excluded=" "
IFS=';' read -r -a exclusions <<< "${SEAL_OPTIONAL_EXCLUDE:-}"
for entry in "${exclusions[@]}"; do
    [ -n "$entry" ] || continue
    excluded="$excluded${entry%%=*} "
    echo "optional test dependency ${entry%%=*} not installed on ${SEAL_PLATFORM:-this platform}: ${entry#*=}" >> "$report"
done

# pandas < 2.2.2 is built against numpy 1.x and fails to import next to numpy 2, so
# Python >= 3.9 takes a numpy-2-compatible pandas; Python 3.8 tops out at numpy 1.24.
for spec in "numpy" "pandas>=2.2.2; python_version >= '3.9'" "pandas<2.1; python_version < '3.9'" "psutil" "pendulum" "tzdata"; do
    name="${spec%%[<>=;]*}"
    case "$excluded" in *" $name "*) continue ;; esac
    if ! "$@" --only-binary=:all: "$spec"; then
        echo "optional test dependency $name not installed on ${SEAL_PLATFORM:-this platform}: no prebuilt wheel is published for this platform/Python, so the tests that import it are skipped" >> "$report"
    fi
done
exit 0
