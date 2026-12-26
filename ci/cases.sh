# Shared by the iOS and Mac Catalyst runs: "<leg> <case> <expected on iOS> <expected on Mac Catalyst>"
#   ended             the ArgumentNullException ended the app
#   page-never-shown  the exception was thrown, the app stayed up and the page with the item never appeared
#   threw             the exception was thrown, the app stayed up and the page appeared
#   ok                the page appeared and nothing was thrown
cases="
bug      shell-icon-no-text                   ended             ended
bug      shell-no-icon-no-text                ended             ended
bug      navigation-icon-no-text              ended             page-never-shown
bug      navigation-no-icon-no-text           ended             page-never-shown
bug      shell-icon-no-text-at-start          ended             threw
bug      navigation-icon-no-text-at-start     page-never-shown  page-never-shown
control  shell-with-text                      ok                ok
control  navigation-with-text                 ok                ok
control  shell-primary-no-text                ok                ok
control  navigation-primary-no-text           ok                ok
workaround shell-empty-text                   ok                ok
workaround navigation-empty-text              ok                ok
"

# wait_for_outcome <case> <log> <process id>: the first launch on a new simulator can take minutes
wait_for_outcome() {
    local after_exception=0
    for _ in $(seq 1 90); do
        sleep 2
        grep -aq "TOOLBARREPRO case=$1 ALIVE" "$2" && break
        kill -0 "$3" 2> /dev/null || break
        grep -aq "FIRSTCHANCE" "$2" && after_exception=$((after_exception + 1))
        [ "$after_exception" -ge 15 ] && break
    done
    sleep 3
}

# read_outcome <running|ended> <log>
read_outcome() {
    local state="$1" log="$2" threw=no shown=no

    grep -aq "FIRSTCHANCE System.ArgumentNullException.*title" "$log" &&
        grep -aq "UIKit.UIAction.Create" "$log" &&
        grep -aq "ToolbarItemExtensions.CreateSecondaryPlatformAction\|ToolbarItemExtensions.ToSecondarySubToolbarItem" "$log" && threw=yes
    grep -aq "TOOLBARREPRO case=.* ALIVE" "$log" && shown=yes

    case "$state $threw $shown" in
        "ended yes "*) echo ended ;;
        "running yes no") echo page-never-shown ;;
        "running yes yes") echo threw ;;
        "running no yes") echo ok ;;
        *) echo "something else ($state, exception seen: $threw, page shown: $shown)" ;;
    esac
}

# report <platform> <leg> <case> <expected> <state> <log>
report() {
    local platform="$1" leg="$2" case="$3" expected="$4" actual
    actual=$(read_outcome "$5" "$6")

    echo "--- $case"
    grep -a "TOOLBARREPRO case=\|FIRSTCHANCE\|UIAction.Create\|CreateSecondaryPlatformAction\|ToSecondarySubToolbarItem\|uncaught exception\|Unhandled exception" "$6" | cut -c1-200 | head -8
    echo "RESULT $platform leg=$leg case=$case outcome=$actual expected=$expected" | tee -a "results/$platform-results.txt"
    [ "$actual" = "$expected" ]
}
