#!/bin/bash
# Teilt ein ISO für GitHub Releases (Grenze 2 GiB pro Datei) und legt die Skripte zum Zusammenfügen dazu.
# Aufruf: teilen.sh ISO ZIELORDNER
set -euo pipefail
iso=$1; z=$2; n=$(basename "$iso"); mkdir -p "$z"
split -b 1900M --numeric-suffixes=1 -a 1 "$iso" "$z/$n.teil-"
s=$(sha256sum "$iso" | cut -d' ' -f1); echo "$s  $n" > "$z/$n.sha256"
t=$(cd "$z"; ls "$n".teil-* | sed 's/.*/"&"/' | paste -sd+ | sed 's/+/ + /g')
cat > "$z/zusammenfuegen-mac-linux.sh" <<EOF
#!/bin/sh
cd "\$(dirname "\$0")" || exit 1
cat $n.teil-? > $n
if command -v sha256sum >/dev/null; then s=\$(sha256sum $n); else s=\$(shasum -a 256 $n); fi
if [ "\${s%% *}" = $s ]; then echo "Fertig: $n ist vollständig."; else echo "FEHLER: Bitte alle Teile neu herunterladen."; exit 1; fi
EOF
sed 's/$/\r/' > "$z/zusammenfuegen-windows.bat" <<EOF
@echo off
cd /d "%~dp0"
copy /b $t "$n"
certutil -hashfile "$n" SHA256 | findstr /i $s >nul && (echo Fertig: $n ist vollstaendig.) || (echo FEHLER: Bitte alle Teile neu herunterladen.)
pause
EOF
ls -lh "$z"
