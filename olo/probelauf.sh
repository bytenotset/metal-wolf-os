#!/bin/bash
# Startet das gebaute Olo ohne Bildschirm und prüft, ob es bis zur Hauptschleife kommt und weiterläuft.
set -euo pipefail
O=${1:-$(dirname "$0")/root/opt/olo}; d=$(mktemp -d); trap 'rm -rf "$d"' EXIT; chmod 700 "$d"
export DEBIAN_FRONTEND=noninteractive
apt-get install -y -q --no-install-recommends libegl-mesa0 libgles2 libgl1-mesa-dri xkb-data fonts-dejavu-core >/dev/null
r=0; HOME=$d XDG_RUNTIME_DIR=$d LIBGL_ALWAYS_SOFTWARE=1 timeout 20 "$O/bin/olo-app-server" --headless > "$d/log" 2>&1 || r=$?
# 124: lief noch, als die Zeit um war; 0: hat sich auf das Zeitsignal hin sauber beendet
if grep -q 'starting the main loop' "$d/log" && { [ $r = 124 ] || [ $r = 0 ]; }; then echo "Probelauf bestanden"; else tail -40 "$d/log"; echo "Probelauf fehlgeschlagen ($r)"; exit 1; fi
