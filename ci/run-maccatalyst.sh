#!/usr/bin/env bash
# Runs every case as a Mac Catalyst app and compares what happens with ci/cases.sh
set -u -o pipefail

mkdir -p results
app=$(find bin/Release/net11.0-maccatalyst -maxdepth 1 -name "*.app" | head -1)
[ -n "$app" ] || { echo "No app found."; exit 1; }
executable="$app/Contents/MacOS/Repro"
# Or macOS asks about reopening the windows of a case that ended, and the next case never starts
launch_options="-ApplePersistenceIgnoreState YES"

source ci/cases.sh

failed=0
while read -r leg case _ expected; do
    [ -n "$leg" ] || continue
    log="results/maccatalyst-$case.log"
    REPRO_CASE="$case" "$executable" $launch_options < /dev/null > "$log" 2>&1 &
    launch=$!
    for _ in $(seq 1 15); do
        sleep 2
        grep -aq "TOOLBARREPRO case=$case ALIVE" "$log" && break
        kill -0 "$launch" 2> /dev/null || break
    done
    sleep 3

    state=running
    kill -0 "$launch" 2> /dev/null || state=ended
    screencapture -x "results/maccatalyst-$case.png" 2> /dev/null || echo "No screen picture (no permission to record the screen)."
    report maccatalyst "$leg" "$case" "$expected" "$state" "$log" || failed=1
    kill "$launch" 2> /dev/null
    wait "$launch" 2> /dev/null
    echo "exit status of $case: $?" >> results/maccatalyst-exit-status.txt
done <<< "$cases"

exit "$failed"
