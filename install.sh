#!/bin/sh
# ./install.sh bar island ...   installs those parts.   ./install.sh remove bar ...   takes them out again.
set -eu
cd "$(dirname "$0")"
do=""; if [ "${1:-}" = remove ]; then do=remove; shift; fi
[ $# -gt 0 ] || { echo "Use: ./install.sh [remove] PART..."; echo "Parts:"; for d in */install.sh; do echo "  ${d%/install.sh}"; done; exit 2; }
for part; do [ -x "$part/install.sh" ] || { echo "No such part: $part" >&2; exit 2; }; done
for part; do echo "== $part"; "$part/install.sh" $do; done
