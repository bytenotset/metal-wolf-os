# Metal Wolf OS

Linux für den Alltags-PC, auf Deutsch. Der Unterbau ist Debian 13 „trixie“, die Oberfläche Cinnamon oder wahlweise [Olo](https://github.com/benmyles/olo) (Beta).

![Desktop](bilder/desktop-menue.png)

## Ausprobieren
1. Beim [neuesten Release](https://github.com/bytenotset/metal-wolf-os/releases/latest) alle Dateien mit `teil` im Namen und das Skript zum Zusammenfügen in einen gemeinsamen Ordner laden. Das ISO ist geteilt, weil GitHub höchstens 2 GB pro Datei erlaubt.
2. Unter Windows `zusammenfuegen-windows.bat` doppelklicken, auf Mac oder Linux `sh zusammenfuegen-mac-linux.sh` ausführen.
3. Das ISO auf einen USB-Stick (ab 8 GB) schreiben, zum Beispiel mit balenaEtcher. **Der Stick wird dabei gelöscht.**
4. PC vom Stick starten und „Ausprobieren“ oder „Installieren“ wählen.

## Ändern
| Was | Wo |
|---|---|
| Name, Version, Basis | `os.conf` |
| Enthaltene Programme | `packages.txt` |
| Logo und Hintergrund | `branding/` (Logo in vier Größen, Hintergrund in 4K, alles PNG) |
| Startmenü (GRUB) | `branding/grub/` (`theme.txt` für Aufteilung und Farben, `gestalten.py` erzeugt die Bilder) |
| Farben, Schrift, Vorgaben | `configure.sh` |
| Installationsprogramm | `overlay/calamares/` |
| Seite „Desktop“ | `overlay/calamares/modules/packagechooser_desktop.conf` |
| PocketNT-Version | `pocketnt/SHA256SUMS` |
| NVIDIA-Treiberreihen | `overlay/nvidia/branches` |

## Neue Version veröffentlichen
1. Änderungen machen und `OS_VERSION` in `os.conf` erhöhen.
2. Sobald das im Zweig `main` liegt, baut GitHub das ISO, startet es zur Probe mit UEFI und BIOS und stellt es samt Quelltexten unter [Releases](https://github.com/bytenotset/metal-wolf-os/releases) bereit (`.github/workflows/iso.yml`).

Selbst bauen geht auf Debian oder Ubuntu als root mit etwa 25 GB freiem Platz: `sudo ./build.sh`. Olo und PocketNT lädt `holen.sh` dabei selbst.

## NVIDIA
Beim Installieren erkennt `os-nvidia` die Karte und richtet die passende Treiberreihe ein, auch ohne Internet.

| Reihe | Karten (grob) | Herkunft |
|---|---|---|
| 550 | GeForce 900 bis RTX 40, 750 | Debian 13 non-free |
| 470 | GeForce 600 und 700 | Debian sid non-free |
| 390 | GeForce 400 und 500 | Debian sid non-free |
| 340 | GeForce 8 bis 300 | Debian sid non-free |

- Aus Debian sid kommen nur diese NVIDIA-Pakete, alles andere bleibt auf stable.
- Die Reihen 470, 390 und 340 werden von NVIDIA nicht mehr gepflegt.
- RTX 50 wird von der Reihe 550 noch nicht unterstützt.
- Bei aktivem Secure Boot wird der NVIDIA-Treiber nicht eingerichtet. Nach dem Ausschalten hilft `sudo os-nvidia --install`.
- Vom Stick läuft immer der freie Treiber nouveau.

## Paketquellen
Aktiv sind main, contrib, non-free und non-free-firmware, dazu Sicherheitsupdates und Backports.

## Grafisches Startmenü
- Das Menü mit dem Wolf erscheint auf dem Stick und auf dem installierten System, mit UEFI und im alten BIOS-Modus. Es wartet 5 Sekunden.
- Bei aktivem Secure Boot erlaubt GRUB nur seine eingebaute Schrift. Die Einträge sehen dann schlichter aus, der Rest bleibt gleich.
- Zurück zum Textmenü: in `/etc/default/grub.d/50-os.cfg` die Zeile mit `GRUB_THEME` löschen und `sudo update-grub` ausführen.

## Desktop wählen
- Das Installationsprogramm fragt auf der Seite „Desktop“, ob Cinnamon oder Olo (Beta) eingerichtet wird.
- **Cinnamon:** Olo wird dabei entfernt.
- **Olo:** Olo startet beim Anmelden. Cinnamon bleibt als Reserve installiert und lässt sich am Anmeldebildschirm oben rechts wählen.
- Später umstellen: `sudo os-desktop olo` oder `sudo os-desktop cinnamon` (nur möglich, wenn Olo bei der Installation gewählt wurde).
- Vom Stick startet immer Cinnamon.

## Olo (Beta)
- Offiziell gibt es Olo nur für Fedora und Arch. Die Debian-Fassung baut `olo/build-olo.sh` mit der kleinen Anpassung `olo/debian13.patch`.
- Es fehlen Olos eigenes Terminal, der Browser, die Sprachfunktionen und die mitgelieferten Hintergrundbilder. Die Debian-Programme laufen stattdessen.
- Olo braucht eine Grafikkarte mit 3D-Unterstützung. Im virtuellen PC mit 3D läuft es, auf echter Hardware ist es noch nicht getestet. Für die alten NVIDIA-Reihen 390 und 340 ist Cinnamon die richtige Wahl.
- In VMware muss bei ausgeschalteter VM unter „Display“ die Option „Accelerate 3D graphics“ an sein. Ist sie aus, landet man nach dem Passwort wieder bei der Anmeldung. Cinnamon lässt sich dort oben rechts wählen.
- Updates für Olo kommen nicht über Debian, sondern aus diesem Repository (nächster Abschnitt).

## Olo aktualisieren
Im Menü „Olo aktualisieren“ wählen oder im Terminal:

```
sudo os-olo --update
```

Danach den Rechner neu starten. Läuft etwas nicht, wechselt `sudo os-olo --zurueck` zur vorherigen Version.

## Update-Befehl auf 0.4 nachrüsten
Metal Wolf OS 0.4 kennt den Befehl noch nicht, ab 0.5 ist er dabei. Auf einem installierten System mit Olo:

```
curl -fsSL https://raw.githubusercontent.com/bytenotset/metal-wolf-os/main/olo/nachruesten.sh | sudo bash
```

## Wie neue Olo-Versionen entstehen
- GitHub prüft täglich, ob es eine neue Olo-Version gibt, baut sie für Debian 13, prüft mit einem Probelauf, ob sie startet, und legt sie unter [Releases](https://github.com/bytenotset/metal-wolf-os/releases) ab (`.github/workflows/olo.yml`).
- `olo/debian13.patch` passt Olo an Debian 13 an. Passt sie nicht mehr zu einer neuen Version, schlägt der Bau fehl und die letzte funktionierende Version bleibt verfügbar.
- Nach einer Änderung an Anpassung oder Bauskript die Zahl in `olo/REVISION` erhöhen, damit dieselbe Olo-Version neu gebaut wird.
- Nach 60 Tagen ohne Änderung im Repository schaltet GitHub den täglichen Lauf ab. Unter „Actions“ lässt er sich wieder einschalten.

## Windows-Programme mit PocketNT (Beta)
- [PocketNT](https://pocketnt.com) 0.6.2 liegt unverändert unter `/opt/pocketnt` (GPL-3.0, [Quelltext](https://github.com/everettjf/PocketNT)). Im Menü heißt es „PocketNT (Beta)“, und `.exe`- und `.msi`-Dateien öffnen sich per Doppelklick damit.
- Beim ersten Start lädt es Windows 11 direkt von Microsoft, rund 6,5 GB. Dafür müssen 16 GB frei sein, und du brauchst eine eigene Windows-11-Lizenz. Windows selbst ist nicht im ISO enthalten.
- Windows liegt danach unter `~/.local/share/pocketnt`, für jeden Benutzer getrennt. Zum Entfernen diesen Ordner löschen.
- Windows-Programme können auf deine Dateien zugreifen. Öffne nur Programme, denen du vertraust.
- Viele Programme starten noch nicht, und DirectX 12 rechnet der Prozessor. Mit echten Grafikkarten hat das Projekt selbst noch nicht getestet.
- Aktualisieren: Rechtsklick auf das Symbol, „PocketNT aktualisieren“, oder `sudo os-pocketnt --update`.
- Auf dem Stick läuft PocketNT nicht, erst nach der Installation.

## Lizenzen
Was im ISO steckt und unter welchen Bedingungen du es weitergeben darfst, steht in [LIZENZEN.md](LIZENZEN.md).
