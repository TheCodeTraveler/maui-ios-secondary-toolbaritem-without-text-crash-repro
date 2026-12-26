#!/usr/bin/env bash
# Runs cases on the booted emulator: the page must appear and nothing may be thrown, then a picture of the overflow menu
set -u -o pipefail

package="com.example.secondaryitemrepro"
mkdir -p results

apk=$(find bin/Release -name "$package-Signed.apk" | head -1)
[ -n "$apk" ] || { echo "No signed APK found."; exit 1; }
timeout 300 adb install -r "$apk" || { sleep 10; timeout 300 adb install -r "$apk"; } || exit 1
adb logcat -G 16M

failed=0
for case in shell-icon-no-text shell-no-icon-no-text navigation-icon-no-text navigation-no-icon-no-text shell-with-text; do
    log="results/android-$case.log"
    adb shell am force-stop "$package"
    adb logcat -c
    adb logcat -v threadtime > "$log" &
    logcat=$!
    adb shell am start -W -n "$package/.MainActivity" -e case "$case"
    for _ in $(seq 1 45); do
        sleep 2
        grep -aqE "E AndroidRuntime: +Process: $package,|TOOLBARREPRO.*case=$case ALIVE" "$log" && break
    done
    sleep 2
    adb shell input keyevent KEYCODE_MENU
    sleep 2
    adb exec-out screencap -p > "results/android-$case.png"

    if grep -aq "case=$case ALIVE" "$log" && ! grep -aq "FIRSTCHANCE\|E AndroidRuntime: +Process: $package," "$log" && [ -n "$(adb shell pidof "$package")" ]; then
        outcome=ok
    else
        outcome="not ok"
        failed=1
    fi
    echo "RESULT android case=$case outcome=$outcome expected=ok" | tee -a results/android-results.txt
    kill "$logcat"
    wait "$logcat" 2> /dev/null
done

exit "$failed"
