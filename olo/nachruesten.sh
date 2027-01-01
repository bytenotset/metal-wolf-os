#!/bin/bash
# Rüstet auf einem installierten Metal Wolf OS den Befehl "os-olo" und den Menüeintrag "Olo aktualisieren" nach.
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "Bitte mit sudo ausführen."; exit 1; }
[ -d /opt/olo ] || { echo "Olo ist auf diesem System nicht installiert."; exit 1; }
Q=${OS_OLO_QUELLE:-https://raw.githubusercontent.com/bytenotset/metal-wolf-os/main/overlay}
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
curl -fsSL "$Q/bin/os-olo" -o "$w/os-olo"; curl -fsSL "$Q/olo-update.desktop" -o "$w/olo-update.desktop"
bash -n "$w/os-olo"
install -Dm755 "$w/os-olo" /usr/local/bin/os-olo
install -Dm644 "$w/olo-update.desktop" /usr/share/applications/olo-update.desktop
echo "Fertig. Aktualisieren mit: sudo os-olo --update (oder im Menü „Olo aktualisieren“)"
