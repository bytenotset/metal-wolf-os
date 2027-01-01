#!/bin/bash
# Läuft INNERHALB des neuen Systems (chroot): Identität, Sprache, Look, Installationsprogramm.
set -euo pipefail
. /tmp/build/os.conf
B=/tmp/build/branding; V=/tmp/build/overlay

# Identität (Umleitung, damit Updates den Namen nicht zurücksetzen)
dpkg-divert --local --rename --divert /usr/lib/os-release.debian --add /usr/lib/os-release
cat > /usr/lib/os-release <<EOF
NAME="$OS_NAME"
PRETTY_NAME="$OS_NAME $OS_VERSION"
ID=$OS_ID
ID_LIKE=debian
VERSION_ID="$OS_VERSION"
VERSION_CODENAME=$BASE_SUITE
DEBIAN_CODENAME=$BASE_SUITE
LOGO=$OS_ID
EOF
echo "$OS_NAME $OS_VERSION \\n \\l" > /etc/issue
echo "$OS_NAME $OS_VERSION" > /etc/issue.net
: > /etc/motd
echo "$OS_ID" > /etc/hostname
printf '127.0.0.1 localhost\n127.0.1.1 %s\n::1 localhost ip6-localhost\n' "$OS_ID" > /etc/hosts

# Deutsch als Vorgabe
sed -i 's/^# *\(de_DE.UTF-8\|en_US.UTF-8\)/\1/' /etc/locale.gen
locale-gen
echo 'LANG=de_DE.UTF-8' > /etc/locale.conf
ln -sf ../locale.conf /etc/default/locale
printf 'XKBMODEL="pc105"\nXKBLAYOUT="de"\nXKBVARIANT=""\nXKBOPTIONS=""\n' > /etc/default/keyboard
ln -sf /usr/share/zoneinfo/Europe/Berlin /etc/localtime
echo Europe/Berlin > /etc/timezone

# Netzwerk über NetworkManager
printf '[main]\nplugins=ifupdown,keyfile\n[ifupdown]\nmanaged=true\n' > /etc/NetworkManager/NetworkManager.conf

# Paketquellen: Debian samt contrib, non-free und non-free-firmware
rm -f /etc/apt/sources.list /etc/apt/sources.list.d/* /etc/apt/apt.conf.d/99mmdebstrap
K=/usr/share/keyrings/debian-archive-keyring.gpg
cat > /etc/apt/sources.list.d/debian.sources <<EOF
Types: deb
URIs: $MIRROR
Suites: $BASE_SUITE $BASE_SUITE-updates $BASE_SUITE-backports
Components: main contrib non-free non-free-firmware
Signed-By: $K

Types: deb
URIs: $SECURITY
Suites: $BASE_SUITE-security
Components: main contrib non-free non-free-firmware
Signed-By: $K
EOF
printf 'APT::Periodic::Update-Package-Lists "1";\nAPT::Periodic::Unattended-Upgrade "1";\n' > /etc/apt/apt.conf.d/20auto-upgrades
cat > /etc/apt/apt.conf.d/52os-upgrades <<EOF
Unattended-Upgrade::Origins-Pattern { "origin=Debian,codename=$BASE_SUITE-security,label=Debian-Security"; };
EOF

# NVIDIA-Erkennung
N=/usr/local/share/os-nvidia; mkdir -p $N/ids
cp /tmp/build/ids/*.ids $N/ids/; cp $V/nvidia/branches $N/
sed "s/@LEGACY_SUITE@/$LEGACY_SUITE/" $V/nvidia/legacy.pref > $N/legacy.pref
cat > $N/legacy.sources <<EOF
Types: deb
URIs: $MIRROR
Suites: $LEGACY_SUITE
Components: main contrib non-free
Signed-By: $K
EOF
install -Dm755 $V/bin/os-nvidia /usr/local/sbin/os-nvidia
install -Dm755 $V/bin/os-desktop /usr/local/sbin/os-desktop

# Olo aktuell halten
install -Dm755 $V/bin/os-olo /usr/local/bin/os-olo
install -Dm644 $V/olo-update.desktop /usr/share/applications/olo-update.desktop

# PocketNT (Windows-Programme)
chmod 755 /opt/pocketnt
install -Dm755 $V/bin/os-pocketnt /usr/local/bin/os-pocketnt
install -Dm644 /opt/pocketnt/pocketnt.png /usr/share/pixmaps/pocketnt.png
install -Dm644 $V/pocketnt.desktop /usr/share/applications/com.pocketnt.linux.desktop
mkdir -p /etc/xdg /usr/share/doc/pocketnt
printf 'PocketNT liegt unveraendert unter /opt/pocketnt (GPL-3.0, siehe LICENSE und ADDITIONAL-TERMS.md dort).\nQuelltext: https://github.com/everettjf/PocketNT\n' > /usr/share/doc/pocketnt/QUELLTEXT
{ echo '[Default Applications]'; for m in vnd.microsoft.portable-executable x-ms-dos-executable x-msdownload x-msi; do echo "application/$m=com.pocketnt.linux.desktop"; done; } >> /etc/xdg/mimeapps.list

# Lizenzen und Quelltexte
install -Dm644 /tmp/build/LIZENZEN.md /usr/share/doc/$OS_ID/LIZENZEN.md

# Anmeldung
mkdir -p /etc/lightdm/lightdm.conf.d
printf '[Seat:*]\nuser-session=cinnamon\ngreeter-hide-users=false\n' > /etc/lightdm/lightdm.conf.d/50-os.conf
# Nur auf dem Stick: direkt anmelden (wird bei der Installation entfernt)
printf '[Seat:*]\nautologin-user=%s\nautologin-user-timeout=0\n' "$LIVE_USER" > /etc/lightdm/lightdm.conf.d/60-live.conf
cat > /etc/lightdm/lightdm-gtk-greeter.conf <<EOF
[greeter]
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=Inter 11
background=/usr/share/backgrounds/$OS_ID/wallpaper.png
EOF

# Bilder
install -Dm644 $B/wallpaper.png /usr/share/backgrounds/$OS_ID/wallpaper.png
for n in 48 96 256 512; do install -Dm644 $B/logo-$n.png /usr/share/icons/hicolor/${n}x$n/apps/$OS_ID.png; done
install -Dm644 $B/logo-256.png /usr/share/pixmaps/$OS_ID.png
gtk-update-icon-cache -f /usr/share/icons/hicolor || true

# Startanimation
P=/usr/share/plymouth/themes/$OS_ID; mkdir -p $P; cp $B/logo-256.png $P/logo.png
printf '[Plymouth Theme]\nName=%s\nModuleName=script\n[script]\nImageDir=%s\nScriptFile=%s/%s.script\n' "$OS_NAME" $P $P $OS_ID > $P/$OS_ID.plymouth
cat > $P/$OS_ID.script <<'EOF'
Window.SetBackgroundTopColor(0.039, 0.063, 0.090);
Window.SetBackgroundBottomColor(0.137, 0.180, 0.212);
img = Image("logo.png");
logo = Sprite(img);
logo.SetX(Window.GetWidth() / 2 - img.GetWidth() / 2);
logo.SetY(Window.GetHeight() / 2 - img.GetHeight() / 2);
t = 0;
fun tick() { t++; logo.SetOpacity(0.7 + 0.3 * Math.Cos(t / 20)); }
Plymouth.SetRefreshFunction(tick);
EOF
plymouth-set-default-theme $OS_ID

# Cinnamon-Vorgaben für alle Benutzer
cat > /usr/share/glib-2.0/schemas/90_$OS_ID.gschema.override <<EOF
[org.cinnamon.desktop.interface]
gtk-theme='Arc-Dark'
icon-theme='Papirus-Dark'
font-name='Inter 10'
[org.cinnamon.desktop.wm.preferences]
theme='Arc-Dark'
titlebar-font='Inter Semi-Bold 10'
[org.cinnamon.theme]
name='Arc-Dark'
[org.cinnamon.desktop.background]
picture-uri='file:///usr/share/backgrounds/$OS_ID/wallpaper.png'
picture-options='zoom'
[org.cinnamon]
app-menu-icon-name='$OS_ID'
favorite-apps=['firefox-esr.desktop','thunderbird.desktop','nemo.desktop','libreoffice-writer.desktop','libreoffice-calc.desktop','org.gnome.Software.desktop','cinnamon-settings.desktop']
[org.nemo.desktop]
computer-icon-visible=false
[org.x.apps.portal]
color-scheme='prefer-dark'
[org.gnome.desktop.interface]
color-scheme='prefer-dark'
gtk-theme='Arc-Dark'
icon-theme='Papirus-Dark'
font-name='Inter 10'
EOF
glib-compile-schemas --strict /usr/share/glib-2.0/schemas

# Installationsprogramm und Begrüßung
rm -rf /etc/calamares; cp -r $V/calamares /etc/calamares
cp $B/logo-256.png /etc/calamares/branding/os/logo.png
cp $B/desktop-*.png /etc/calamares/branding/os/
install -m755 $V/bin/os-finish-install $V/bin/os-live-welcome /usr/local/lib/
sed -i "s/@OS_ID@/$OS_ID/g; s/@OS_NAME@/$OS_NAME/g; s/@OS_VERSION@/$OS_VERSION/g" \
  /etc/calamares/branding/os/{branding.desc,show.qml} /usr/local/lib/os-live-welcome
rm -f /usr/share/applications/calamares.desktop
printf '[Desktop Entry]\nType=Application\nName=%s installieren\nExec=sudo -E calamares\nIcon=%s\nCategories=System;\n' "$OS_NAME" $OS_ID > /usr/share/applications/os-install.desktop
printf '[Desktop Entry]\nType=Application\nName=Willkommen\nExec=/usr/local/lib/os-live-welcome\nNoDisplay=true\n' > /etc/xdg/autostart/os-live-welcome.desktop

# Startmenü des installierten Systems
mkdir -p /etc/default/grub.d
printf 'GRUB_DISTRIBUTOR="%s"\nGRUB_DISABLE_OS_PROBER=false\n' "$OS_NAME" > /etc/default/grub.d/50-os.cfg
T=/boot/grub/themes/$OS_ID; mkdir -p "$T"
cp -r "$B"/grub/{theme.txt,icons} "$B"/grub/*.png "$B"/grub/*.pf2 "$T/"
cat >> /etc/default/grub.d/50-os.cfg <<EOF
# Grafisches Startmenü; für das schlichte Textmenü die nächste Zeile löschen und "sudo update-grub" ausführen
GRUB_THEME=$T/theme.txt
# UEFI meldet nur Auflösungen, die der Bildschirm kann; im alten BIOS-Modus wählt GRUB selbst
if [ -d /sys/firmware/efi ]; then GRUB_GFXMODE=1920x1080,auto; else GRUB_GFXMODE=auto; fi
EOF
# Das Textfeld braucht eine Schrift mit festen Breiten, sonst stürzt GRUB nach dem Menü ab
printf '#!/bin/sh\necho "set gfxterm_font=\\"GNU Unifont Regular 16\\""\n' > /etc/grub.d/01_os-font; chmod +x /etc/grub.d/01_os-font

update-initramfs -u -k all
apt-get clean
rm -rf /var/lib/apt/lists/* /var/log/*.log /etc/resolv.conf
: > /etc/machine-id; rm -f /var/lib/dbus/machine-id
ln -s ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
