#!/bin/sh

# Preserve explicit daemon choices and commands that manage or use a server.
for arg in "$@"; do
    case "$arg" in
        --no-daemon|--remote|--remote=*|agents|remote-control)
            exec /usr/bin/codex "$@"
            ;;
        --)
            break
            ;;
    esac
done

exec /usr/bin/codex --no-daemon "$@"
