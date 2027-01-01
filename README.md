# Metal Wolf OS

Debian-13-System für den Alltags-PC. Dieses Repository hält den Desktop [Olo](https://github.com/benmyles/olo) (Beta) aktuell.

## Olo aktualisieren
Im Menü „Olo aktualisieren“ wählen oder im Terminal:

```
sudo os-olo --update
```

Danach den Rechner neu starten. Läuft etwas nicht, wechselt `sudo os-olo --zurueck` zur vorherigen Version.

## Einmalig nachrüsten
Metal Wolf OS 0.4 kennt den Befehl noch nicht. Auf einem installierten System mit Olo:

```
curl -fsSL https://raw.githubusercontent.com/bytenotset/metal-wolf-os/main/olo/nachruesten.sh | sudo bash
```

## Wie neue Versionen entstehen
- GitHub prüft täglich, ob es eine neue Olo-Version gibt, baut sie für Debian 13, prüft mit einem Probelauf, ob sie startet, und legt sie unter [Releases](https://github.com/bytenotset/metal-wolf-os/releases) ab (`.github/workflows/olo.yml`).
- `olo/debian13.patch` passt Olo an Debian 13 an. Passt sie nicht mehr zu einer neuen Version, schlägt der Bau fehl und die letzte funktionierende Version bleibt verfügbar.
- Nach einer Änderung an Anpassung oder Bauskript die Zahl in `olo/REVISION` erhöhen, damit dieselbe Olo-Version neu gebaut wird.
- Nach 60 Tagen ohne Änderung im Repository schaltet GitHub den täglichen Lauf ab. Unter „Actions“ lässt er sich wieder einschalten.

Olo steht unter der MIT-Lizenz, das Paket enthält den Lizenztext.
