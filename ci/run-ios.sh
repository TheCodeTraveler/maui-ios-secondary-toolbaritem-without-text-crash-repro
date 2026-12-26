#!/usr/bin/env bash
# Runs every case on a new simulator and compares what happens with ci/cases.sh
set -u -o pipefail

bundle="com.example.secondaryitemrepro"
mkdir -p results
app=$(find bin/Release/net11.0-ios/iossimulator-arm64 -maxdepth 1 -name "*.app" | head -1)
[ -n "$app" ] || { echo "No app found."; exit 1; }

runtime="com.apple.CoreSimulator.SimRuntime.iOS-27-2"
device=$(xcrun simctl create "${SIMULATOR_NAME:-secondary-item-repro}" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro "$runtime") || exit 1
trap 'xcrun simctl shutdown "$device"; xcrun simctl delete "$device"' EXIT
xcrun simctl bootstatus "$device" -b > /dev/null
xcrun simctl install "$device" "$app" || exit 1

source ci/cases.sh

failed=0
while read -r leg case expected _; do
    [ -n "$leg" ] || continue
    log="results/ios-$case.log"
    SIMCTL_CHILD_REPRO_CASE="$case" xcrun simctl launch --console-pty --terminate-running-process "$device" "$bundle" < /dev/null > "$log" 2>&1 &
    launch=$!
    for _ in $(seq 1 15); do
        sleep 2
        grep -aq "TOOLBARREPRO case=$case ALIVE" "$log" && break
        kill -0 "$launch" 2> /dev/null || break
    done
    sleep 3

    state=running
    kill -0 "$launch" 2> /dev/null || state=ended
    xcrun simctl io "$device" screenshot "results/ios-$case.png" > /dev/null 2>&1
    report ios "$leg" "$case" "$expected" "$state" "$log" || failed=1
    xcrun simctl terminate "$device" "$bundle" > /dev/null 2>&1
    wait "$launch"
done <<< "$cases"

exit "$failed"
