#!/bin/bash
# Baut das komplette System als startfähiges ISO. Als root auf Debian oder Ubuntu ausführen.
# Aufruf: sudo ./build.sh [Arbeitsordner]
# Ergebnis im Arbeitsordner: das ISO, seine Prüfsumme und die Liste der enthaltenen Debian-Quellpakete (für quelltexte.sh)
# Braucht: curl python3 zstd mmdebstrap debian-archive-keyring squashfs-tools xorriso grub-pc-bin grub-common mtools dosfstools apt-utils
set -euo pipefail
cd "$(dirname "$0")"; . ./os.conf
W=${1:-/var/tmp/$OS_ID-build}; R=$W/rootfs; I=$W/iso; BASE=$W/base; POOL=$W/nvidia
ISO=$W/$OS_ID-$OS_VERSION-amd64.iso
KR=${KEYRING:-/usr/share/keyrings/debian-archive-keyring.gpg}
COMP="main contrib non-free non-free-firmware"
mkdir -p "$W"

mnt() { mount -t proc proc "$1/proc"; mount -t sysfs sys "$1/sys"; mount --bind /dev "$1/dev"; }
umnt() { umount -l "$1"/{proc,sys,dev} 2>/dev/null || true; }
trap 'umnt "$R"; umnt "$W/probe"' EXIT
# Zugang zum Paketserver im chroot (DNS, eventueller Proxy samt Zertifikat)
net() { cp -L /etc/resolv.conf "$1/etc/resolv.conf.build"; rm -f "$1/etc/resolv.conf"; mv "$1/etc/resolv.conf.build" "$1/etc/resolv.conf"
  cat /etc/ssl/certs/ca-certificates.crt > "$1/tmp/ca.crt"
  printf 'Acquire::https::CAInfo "/tmp/ca.crt";\n%s\n' "${https_proxy:+Acquire::https::Proxy \"$https_proxy\";}" > "$1/etc/apt/apt.conf.d/99build"; }

echo "== 1/5 Grundsystem und Programme"
STAMP=$(cat packages.txt <(grep -E 'SUITE|MIRROR|SECURITY' os.conf) | sha256sum)
if [ "$(cat "$W/base.stamp" 2>/dev/null)" != "$STAMP" ]; then
  rm -rf --one-file-system "$BASE" "$POOL" "$W/nvidia.ok"
  PK=$(sed 's/#.*//' packages.txt | xargs | tr ' ' ',')
  S="[signed-by=$KR]"
  mmdebstrap --variant=important --aptopt='APT::Install-Recommends "false"' --include="$PK" \
    "$BASE_SUITE" "$BASE" "deb $S $MIRROR $BASE_SUITE $COMP" \
    "deb $S $MIRROR $BASE_SUITE-updates $COMP" "deb $S $SECURITY $BASE_SUITE-security $COMP"
  echo "$STAMP" > "$W/base.stamp"
fi

echo "== 2/5 NVIDIA-Treiber (550, 470, 390, 340) als Paketvorrat für die Installation"
if [ ! -e "$W/nvidia.ok" ]; then
  rm -rf --one-file-system "$W/probe" "$POOL"; mkdir -p "$POOL"
  cp -a "$BASE" "$W/probe"; mnt "$W/probe"; net "$W/probe"
  rm -f "$W/probe"/etc/apt/sources.list "$W/probe"/etc/apt/sources.list.d/*
  K=/usr/share/keyrings/debian-archive-keyring.gpg
  { for s in $BASE_SUITE $BASE_SUITE-updates $LEGACY_SUITE; do echo "deb [signed-by=$K] $MIRROR $s $COMP"; done
    echo "deb [signed-by=$K] $SECURITY $BASE_SUITE-security $COMP"; } > "$W/probe/etc/apt/sources.list"
  sed "s/@LEGACY_SUITE@/$LEGACY_SUITE/" overlay/nvidia/legacy.pref > "$W/probe/etc/apt/preferences.d/nvidia-legacy"
  A="chroot $W/probe env DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8 apt-get -qq -o APT::Install-Recommends=false -o APT::Sandbox::User=root"
  $A update
  for b in 550 470 390 340; do
    P=$(sed -n "s/^$b: *//p" overlay/nvidia/branches)
    $A -y --download-only install $P linux-headers-amd64
  done
  $A download nvidia-detect
  cp "$W/probe"/var/cache/apt/archives/*.deb "$POOL/"
  D=$(ls "$W"/probe/nvidia-detect_*.deb "$W"/probe/root/nvidia-detect_*.deb 2>/dev/null | head -1 || true)
  dpkg-deb -x "$D" "$W/det"; mkdir -p "$POOL/ids"
  cp "$W"/det/usr/share/nvidia/{nvidia,nvidia-tesla-470,nvidia-legacy-390xx,nvidia-legacy-390xx-amd64,nvidia-legacy-340xx}.ids "$POOL/ids/"
  (cd "$POOL"; apt-ftparchive packages . > Packages)
  umnt "$W/probe"; rm -rf --one-file-system "$W/probe" "$W/det"; touch "$W/nvidia.ok"
fi

echo "== 3/5 Identität, Look, Installationsprogramm"
rm -rf --one-file-system "$R" "$I"; cp -a "$BASE" "$R"
# Olo (vorab mit olo/build-olo.sh gebaut), als zweite Sitzung neben Cinnamon
if [ -d olo/root ]; then cp -r olo/root/. "$R/"
else
  [ -f olo/olo.tar.zst ] || ./holen.sh olo
  tar --zstd --no-same-owner -xf olo/olo.tar.zst -C "$R"
fi
# PocketNT, unveränderte Veröffentlichung des Projekts
./holen.sh pocketnt
mkdir -p "$R/opt/pocketnt"; tar -xzf pocketnt/PocketNT-*-linux-x64.tar.gz -C "$R/opt/pocketnt" --strip-components=1 --no-same-owner
mkdir -p "$R/tmp/build/ids"; cp -r os.conf configure.sh LIZENZEN.md branding overlay "$R/tmp/build/"; cp "$POOL"/ids/* "$R/tmp/build/ids/"
mnt "$R"; chroot "$R" env LC_ALL=C.UTF-8 bash /tmp/build/configure.sh; umnt "$R"
rm -rf "$R/tmp/build"

echo "== 4/5 Dateisystem packen"
mkdir -p "$I"/{live,boot/grub/i386-pc,.disk}
cp "$(ls "$R"/boot/vmlinuz-* | sort -V | tail -1)" "$I/live/vmlinuz"
cp "$(ls "$R"/boot/initrd.img-* | sort -V | tail -1)" "$I/live/initrd.img"
mksquashfs "$R" "$I/live/filesystem.squashfs" -noappend -comp zstd -Xcompression-level ${ZSTD_LEVEL:-15} -no-progress \
  -wildcards -e 'boot/initrd*' 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' >/dev/null
cp -r "$POOL" "$I/nvidia"
# Alle Debian-Quellpakete, aus denen dieses ISO besteht (auch fest eingebaute wie Kernel und GRUB)
F='${source:Package} ${source:Version}\n${Built-Using}\n${Static-Built-Using}\n'
{ dpkg-query --admindir="$R/var/lib/dpkg" -W -f "$F"; for d in "$POOL"/*.deb; do dpkg-deb -W --showformat="$F" "$d"; done; } \
  | tr ',' '\n' | sed -E 's/^ +//; s/ \(= ([^)]*)\)/ \1/; s/:[a-z0-9]+ / /; /^ *$/d' | sort -u > "$W/quellpakete.txt"

echo "== 5/5 ISO"
O="boot=live components username=$LIVE_USER user-fullname=$LIVE_USER hostname=$OS_ID locales=de_DE.UTF-8 keyboard-layouts=de timezone=Europe/Berlin"
T=/boot/grub/themes/$OS_ID
mkdir -p "$I$T"; cp -rT "$R$T" "$I$T"; cp "$R/usr/share/grub/unicode.pf2" "$I/boot/grub/"
cat > "$I/boot/grub/grub.cfg" <<EOF
set timeout=5
set color_normal=light-gray/black
set color_highlight=white/blue
insmod all_video
insmod gfxterm
insmod gfxmenu
insmod png
# Grafisches Menü; klappt das auf einem Rechner nicht, erscheint dasselbe Menü als Text
if [ "\$grub_platform" = efi ]; then set gfxmode=1920x1080,auto; else set gfxmode=auto; fi
loadfont /boot/grub/unicode.pf2
# Das Textfeld braucht eine Schrift mit festen Breiten, sonst stürzt GRUB nach dem Menü ab
set gfxterm_font="GNU Unifont Regular 16"
if terminal_output gfxterm; then
  loadfont $T/wolf15.pf2
  loadfont $T/wolf20.pf2
  set theme=$T/theme.txt
  export theme
fi
menuentry "$OS_NAME $OS_VERSION starten" --class metal { linux /live/vmlinuz $O quiet splash
 initrd /live/initrd.img }
menuentry "$OS_NAME starten (sichere Grafik)" --class screen { linux /live/vmlinuz $O nomodeset
 initrd /live/initrd.img }
menuentry "$OS_NAME starten (Fehlersuche)" --class terminal { linux /live/vmlinuz $O console=tty0 console=ttyS0,115200
 initrd /live/initrd.img }
EOF
echo "$OS_NAME $OS_VERSION" > "$I/.disk/info"
# BIOS-Start
cp /usr/lib/grub/i386-pc/*.{mod,lst} "$I/boot/grub/i386-pc/"
grub-mkimage -O i386-pc-eltorito -p /boot/grub -o "$I/boot/grub/i386-pc/eltorito.img" biosdisk iso9660 part_gpt part_msdos
# UEFI-Start mit signiertem Bootloader (auch mit Secure Boot)
E=$W/efi.img; rm -f "$E"; mkfs.vfat -C "$E" 8192 >/dev/null
mmd -i "$E" ::EFI ::EFI/BOOT
mcopy -i "$E" "$R/usr/lib/shim/shimx64.efi.signed" ::EFI/BOOT/BOOTX64.EFI
mcopy -i "$E" "$(ls "$R"/usr/lib/shim/mmx64.efi* | tail -1)" ::EFI/BOOT/mmx64.efi
mcopy -i "$E" "$R/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed" ::EFI/BOOT/grubx64.efi
xorriso -as mkisofs -r -V "${OS_ID^^}" -o "$ISO" \
  --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img -partition_offset 16 --mbr-force-bootable \
  -append_partition 2 0xef "$E" -appended_part_as_gpt -c boot.catalog \
  -b boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot -e '--interval:appended_partition_2:all::' -no-emul-boot "$I" 2>"$W/iso.log" || { cat "$W/iso.log"; exit 1; }
(cd "$W"; sha256sum "$(basename "$ISO")" > "$ISO.sha256"); ls -lh "$ISO"
