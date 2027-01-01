#!/usr/bin/env python3
"""Startet ein ISO in QEMU über das GRUB-Menü und prüft, ob die Oberfläche läuft.
Aufruf: starttest.py ISO uefi|bios BILD.png   (braucht qemu-system-x86, ovmf und /dev/kvm)"""
import json, re, socket, subprocess, sys, tempfile, time
iso, art, bild = sys.argv[1:4]
d = tempfile.mkdtemp()
cmd = ["qemu-system-x86_64", "-enable-kvm", "-cpu", "host", "-smp", "4", "-m", "6144", "-vga", "std", "-display", "none",
       "-cdrom", iso, "-boot", "d", "-nic", "user", "-serial", f"unix:{d}/ser,server,nowait", "-qmp", f"unix:{d}/qmp,server,nowait"]
if art == "uefi":
    subprocess.run(["cp", "/usr/share/OVMF/OVMF_VARS_4M.fd", f"{d}/vars"], check=True)
    cmd += ["-machine", "q35", "-drive", "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd", "-drive", f"if=pflash,format=raw,file={d}/vars"]
vm = subprocess.Popen(cmd)
def verbinde(n):
    for _ in range(50):
        try: s = socket.socket(socket.AF_UNIX); s.connect(f"{d}/{n}"); return s
        except OSError: time.sleep(.2)
    sys.exit("QEMU startet nicht")
ser, q = verbinde("ser"), verbinde("qmp").makefile("rw"); ser.settimeout(.3)
def qmp(c, **a):
    q.write(json.dumps({"execute": c, "arguments": a}) + "\n"); q.flush()
    while True:
        r = json.loads(q.readline())
        if "error" in r: print("QMP:", r["error"])
        if "return" in r or "error" in r: return
q.readline(); qmp("qmp_capabilities")
log = ""
def lies():
    global log
    try: log += ser.recv(65536).decode(errors="replace")
    except TimeoutError: pass
def warte(muster, sek):
    ende = time.time() + sek
    while time.time() < ende:
        lies()
        if re.search(muster, log): return True
        if vm.poll() is not None: break
    return False
def taste(k): qmp("send-key", keys=[{"type": "qcode", "data": k}]); time.sleep(.25)
def ende(ok, text):
    qmp("screendump", filename=bild, format="png"); vm.kill()
    if not ok: print(re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", log)[-6000:])
    print(f"{art}: {text}"); sys.exit(0 if ok else 1)
# Der letzte Menüpunkt (Fehlersuche) schreibt auf die serielle Schnittstelle. Nach unten, bis der Kernel sich meldet
for versuch in range(3):
    t = time.time()
    while time.time() - t < 75 and not re.search(r"Linux version", log):
        for k in ("down", "down", "down", "down", "ret"): taste(k)
        if warte(r"Linux version", 3): break
    if "Linux version" in log: break
    qmp("system_reset")
else: ende(False, "GRUB startet den Kernel nicht")
if not warte(r"login:|\$ $", 240): ende(False, "System startet nicht bis zur Anmeldung")
time.sleep(8); lies()
if re.search(r"login: $", log): ser.sendall(b"wolf\n"); warte(r"[Pp]ass\w*: $", 15); ser.sendall(b"live\n"); time.sleep(5)
ser.sendall(b"for i in $(seq 90); do pgrep -x cinnamon >/dev/null && break; sleep 2; done; sleep 15; pgrep -x cinnamon >/dev/null && echo DESKTOP-$((40+2))\n")
if not warte(r"DESKTOP-42", 260): ende(False, "Cinnamon läuft nicht")
qmp("screendump", filename=bild, format="png")
# Nachgebildete Installation mit Wahl „Cinnamon“: Olo samt Update-Befehl muss verschwinden
ser.sendall(b"os-olo --version; sudo /usr/local/sbin/os-desktop --install cinnamon; ls /opt/olo /usr/local/bin/os-olo /usr/share/applications/olo-update.desktop 2>/dev/null | wc -l | sed 's/^/REST-/'; "
            b"cat /etc/os-release | head -2; systemctl --failed --no-legend --plain; echo FERTIG-$((40+2))\n")
warte(r"FERTIG-42", 60); print(re.sub(r"\x1b\[[0-9;?]*[A-Za-z]|\r", "", log.split("DESKTOP-42", 1)[1])[-1500:])
vm.kill()
if not re.search(r"REST-0\b", log) or not re.search(r"Olo \d{4}\.", log): print("Olo-Prüfung fehlgeschlagen"); sys.exit(1)
print(f"{art}: Starttest bestanden")
