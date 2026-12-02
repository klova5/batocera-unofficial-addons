#!/bin/bash
# Headless checks for the updater package. Run on a dev machine or
# container, NOT on a Batocera box: the overlay uses fixed /userdata
# paths, so this sets up a throwaway /userdata and removes it after.
#   sudo tests/run_tests.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$HERE")"
if [ -e /userdata ]; then
    echo "/userdata exists (a Batocera box or a previous run): not touching it." >&2
    exit 2
fi
WORK="$(mktemp -d)"
# Remove only what this script creates; rmdir leaves any folder that
# turned out to hold something else.
cleanup() {
    rm -rf /userdata/system/add-ons/bua/updater /userdata/system/add-ons/bua/.updater-cache "$WORK"
    rm -f /userdata/system/add-ons/bua_packages.json /userdata/system/add-ons/bua_history.json
    rmdir /userdata/system/add-ons/bua /userdata/system/add-ons /userdata/system /userdata 2>/dev/null || true
}
trap cleanup EXIT
mkdir -p /userdata/system/add-ons/bua
cp -r "$REPO/updater" /userdata/system/add-ons/bua/updater
# Rebuild the catalog the way a box does (needs internet), then test.
python3 /userdata/system/add-ons/bua/updater/catalog/build_global_update_manifest.py > "$WORK/build.log" 2>&1 \
    || { tail -20 "$WORK/build.log"; exit 1; }
curl -fsSL -o "$WORK/bua_installerx86.py" \
    https://raw.githubusercontent.com/batocera-unofficial-addons/batocera-unofficial-addons/main/app/bua_installerx86.py
cp -r "$HERE/stubs" "$HERE"/test_*.py "$WORK/"
cd "$WORK"
status=0
for test in test_*.py; do
    echo "== $test"
    python3 "$test" || status=1
done
exit $status
