# Sourced by every build script: run at the lowest CPU priority, so building
# Rubric never competes with whatever else the machine is doing. On macOS it
# also clamps the work to the utility service class. Set RUBRIC_QUIET=1 to run
# in the background class instead: efficiency cores only, gentlest, slowest.
if [ -z "${RUBRIC_POLITE:-}" ]; then
    export RUBRIC_POLITE=1
    if [ "$(uname)" = Darwin ]; then
        if [ -n "${RUBRIC_QUIET:-}" ]; then
            exec nice -n 19 taskpolicy -b sh "$0" "$@"
        fi
        exec nice -n 19 taskpolicy -c utility sh "$0" "$@"
    fi
    exec nice -n 19 sh "$0" "$@"
fi
