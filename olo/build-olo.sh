#!/bin/bash
# Baut Olo (https://github.com/benmyles/olo, MIT) für Debian 13. In einem Debian-13-System als root ausführen.
#   build-olo.sh v2027.01.01    baut diese Olo-Version, Ergebnis: olo.tar.zst
# Nicht dabei: Terminal, Browser, Sprachfunktionen, Armada und die Hintergrundbilder.
set -euo pipefail
TAG=${1:?Aufruf: build-olo.sh vJJJJ.MM.TT}
cd "$(dirname "$0")"; HERE=$PWD
export DEBIAN_FRONTEND=noninteractive
apt-get update -q
apt-get install -y -q --no-install-recommends build-essential clang libclang-dev llvm nasm mold pkgconf m4 git patchelf openssl musl-tools cmake curl ca-certificates \
  libwayland-dev libxkbcommon-dev libinput-dev libudev-dev libgbm-dev libegl-dev libdrm-dev libseat-dev libpixman-1-dev libdisplay-info-dev \
  libfreetype-dev libharfbuzz-dev libfontconfig-dev zlib1g-dev liblzma-dev libbz2-dev libpipewire-0.3-dev libspa-0.2-dev libelf-dev libssl-dev \
  libpam0g-dev libasound2-dev libpulse-dev libvulkan-dev python3 zstd rustup
SRC=${SRC:-$HERE/src}; rm -rf "$SRC"; git init -q "$SRC"
git -C "$SRC" fetch -q --depth 1 https://github.com/benmyles/olo "refs/tags/$TAG"
git -C "$SRC" checkout -q FETCH_HEAD
git -C "$SRC" apply "$HERE/debian13.patch"
cd "$SRC"
# Modelle der Rauschunterdrückung: bei Olo nur als Git-LFS-Verweis, hier vom Originalprojekt, geprüft gegen Olos Prüfsumme
for z in vendor/deep_filter/models/*.tar.gz; do
  sum=$(sed -n 's/^oid sha256://p' "$z")
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/Rikorose/DeepFilterNet/d375b2d8309e0935d165700c91da9de862a99c31/models/${z##*/}" -o "$z"
  echo "$sum  $z" | sha256sum -c
done
cargo --version   # rustup holt dabei die Rust-Version aus rust-toolchain.toml
P="app_server olo-session olo-deskbar olo-tracker olo-preferences olo-bus olo-notifications olo-portal olo-polkit-agent olo-secrets olo-passwords olo-viewer olo-styled-edit olo-screenshot olo-lock olo-palette olo-screensaver olo-activity olo-deskcalc olo-calendar-app olo-dconf olo-pb olo-emoji-picker olo-supervisor olo-chime-player olo-logs olo-disk-usage olo-weather olo-system olo-todo-app olo-wlproxy"
cargo build --locked --release $(printf -- '-p %s ' $P)
S=$HERE/root; rm -rf "$S"; mkdir -p "$S"/opt/olo/{bin,share/olo/icons} "$S"/usr/share/wayland-sessions "$S"/etc/udev/rules.d
for b in "${CARGO_TARGET_DIR:-target}"/release/olo-*; do [ -f "$b" ] && [ -x "$b" ] && [[ $b != *.* ]] && strip -o "$S/opt/olo/bin/${b##*/}" "$b"; done
cp LICENSE "$S/opt/olo/"; cp -r data/{accents,brand,fonts,ocr,words} "$S/opt/olo/share/olo/"; cp -r data/icons/svg "$S/opt/olo/share/olo/icons/"
for t in data/themes/*/; do mkdir -p "$S/opt/olo/share/olo/themes/$(basename "$t")"; cp -r "$t/icons" "$S/opt/olo/share/olo/themes/$(basename "$t")/"; done
grep -rlI '^version https://git-lfs' "$S" | xargs -r rm
sed 's|^Exec=.*|Exec=/opt/olo/bin/olo-session|;/^TryExec=/d;s|^Name=.*|Name=Olo (Beta)|' data/session/olo.desktop > "$S/usr/share/wayland-sessions/olo.desktop"
cp data/udev/{70-olo-displays,95-olo-input,73-olo-presence}.rules "$S/etc/udev/rules.d/"
python3 -I "$HERE/lizenzen.py" "$SRC" "$P" > "$S/opt/olo/LIZENZEN.txt"
echo "${TAG#v}-$(cat "$HERE/REVISION")" > "$S/opt/olo/VERSION"
chmod -R u=rwX,go=rX "$S"
tar --owner=0 --group=0 -C "$S" -I 'zstd -12 -T0' -cf "$HERE/olo.tar.zst" opt usr etc
ls -lh "$HERE/olo.tar.zst"
