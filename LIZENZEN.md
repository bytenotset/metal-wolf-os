# Lizenzen von Metal Wolf OS

Metal Wolf OS ist eine Zusammenstellung fremder Software mit eigener Gestaltung. Jeder Bestandteil behält seine Lizenz. Das System wird kostenlos und ohne Gewähr weitergegeben. Es ist kein Produkt von Debian, NVIDIA, Microsoft oder den anderen genannten Projekten und wird von ihnen nicht unterstützt.

| Bestandteil | Lizenz | Was beim Weitergeben gilt |
|---|---|---|
| Debian-Pakete (main, contrib) | frei, meist GPL, LGPL, MIT, BSD, MPL | Quelltext muss am selben Ort angeboten werden |
| Olo | MIT, Bibliotheken unter MIT, Apache, BSD, MPL und ähnlichen | Lizenztexte beilegen |
| PocketNT | GPL-3.0 mit Zusatz zu Name und Symbol | nur unverändert unter diesem Namen, Quelltext anbieten |
| NVIDIA-Treiber 550, 470, 390, 340 | NVIDIA-Lizenz, nicht frei | erlaubt für Linux, nur unverändert und mit Lizenztext, nicht verkaufen |
| Firmware und Microcode | Lizenzen der Hersteller, nicht frei | nur unverändert, mit Lizenztext und für die jeweilige Hardware |
| Logo und Hintergrundbild | mit KI erzeugt | vermutlich nicht urheberrechtlich geschützt |

## Wo steht was
- **Lizenztexte:** im System unter `/usr/share/doc/<Paket>/copyright`, für Olo unter `/opt/olo/LICENSE` und `/opt/olo/LIZENZEN.txt`, für PocketNT unter `/opt/pocketnt`. Bei den NVIDIA-Treibern steckt der Text in jedem Paket im Ordner `nvidia` des ISO.
- **Quelltexte:** als `quelltexte`-Archive bei demselben [Release](https://github.com/bytenotset/metal-wolf-os/releases) wie das ISO. Sie enthalten die Debian-Quellpakete in genau den verbauten Fassungen und den Quelltext von PocketNT. Der Bauweg steht in diesem Repository.

## Windows
Windows ist nicht enthalten. PocketNT lädt es erst auf Wunsch direkt von Microsoft, dafür ist eine eigene Windows-Lizenz nötig.

## Selbst weitergeben
Gib ISO und Quelltext-Archive zusammen weiter. Wer NVIDIA-Treiber, Firmware oder PocketNT verändert, darf das Ergebnis nicht unter diesen Bedingungen verteilen.
