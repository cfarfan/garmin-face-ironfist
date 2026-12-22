#!/usr/bin/env bash
# Builds Iron Fist for every supported watch, or the store package.
#
#   ./build.sh                 one .prg per watch in bin/ (for the simulator or sideloading)
#   ./build.sh fenix847mm      just that watch
#   ./build.sh --export        bin/IronFist.iq, the package uploaded to the Connect IQ Store
#
# Each build stamps its time into the face's Customize menu ("Build"), so the copy on the
# watch can be told apart from older ones.
#
# Environment:
#   CIQ_KEY   developer key (.der); default ~/.garmin/developer_key.der
#   CIQ_SDK   Connect IQ SDK folder; default the one chosen in the SDK Manager
set -euo pipefail
cd "$(dirname "$0")"

KEY="${CIQ_KEY:-$HOME/.garmin/developer_key.der}"
if [[ ! -f "$KEY" ]]; then
    echo "No developer key at $KEY (set CIQ_KEY). Make one with:" >&2
    echo "  openssl genrsa -out key.pem 4096 && openssl pkcs8 -topk8 -inform PEM -outform DER -in key.pem -out developer_key.der -nocrypt" >&2
    exit 1
fi

SDK="${CIQ_SDK:-}"
if [[ -z "$SDK" && -f "$HOME/.Garmin/ConnectIQ/current-sdk.cfg" ]]; then
    SDK="$(tr -d '\r\n' < "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")"
fi
if [[ -n "$SDK" ]]; then
    MONKEYC="$SDK/bin/monkeyc"
elif command -v monkeyc >/dev/null; then
    MONKEYC="$(command -v monkeyc)"
else
    echo "Connect IQ SDK not found: install it with the SDK Manager, or set CIQ_SDK." >&2
    exit 1
fi

mkdir -p bin resources/build
cat > resources/build/build.xml <<EOF
<strings>
    <!-- written by build.sh -->
    <string id="BuildStamp">$(date '+%Y-%m-%d %H:%M')</string>
</strings>
EOF

if [[ "${1:-}" == "--export" ]]; then
    "$MONKEYC" -e -r -w -o bin/IronFist.iq -f monkey.jungle -y "$KEY"
    echo "Store package: bin/IronFist.iq"
    exit 0
fi

devices=("$@")
if [[ ${#devices[@]} -eq 0 ]]; then
    devices=($(grep -o 'product id="[^"]*"' manifest.xml | cut -d'"' -f2))
fi
for d in "${devices[@]}"; do
    "$MONKEYC" -w -o "bin/IronFist-$d.prg" -f monkey.jungle -y "$KEY" -d "$d"
    echo "bin/IronFist-$d.prg"
done
