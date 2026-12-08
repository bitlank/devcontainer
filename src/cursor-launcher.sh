#!/bin/sh
set -e

launcher="$(readlink -f /usr/local/share/cursor-agent/launcher)"
exec "$launcher" --disable-auto-update "$@"
