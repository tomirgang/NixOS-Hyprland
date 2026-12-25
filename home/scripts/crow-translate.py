"""Uebersetzt die Primaerauswahl mit crow (CLI) und zeigt das Ergebnis als
Benachrichtigung. Installiert als crow-translate-selection (home/tom.nix),
Tastenkuerzel SUPER+Y in GNOME (home/gnome.nix) und kwm (home/kwm/config.zon).

Die Crow-GUI ist dafuer ungeeignet: das Popup stuerzt unter Wayland ab, und
translateSelection liest die Wayland-Primaerauswahl nicht zuverlaessig.
Unter XWayland kommt die Auswahl gar nicht an. Deshalb liest dieses Skript
die Auswahl selbst mit wl-paste.

Ist die Quelle schon Deutsch (Uebersetzung gleich Quelltext), wird ins
Englische uebersetzt.

Log: journalctl -t CrowTranslate
"""
import json
import subprocess
import syslog

TARGETS = ("de", "en")
MAX_CHARS = 500     # laengere Auswahl ist kein Wort mehr, abschneiden
MAX_OPTIONS = 6     # Zeilen mit Uebersetzungsvarianten in der Meldung
TIMEOUT = 15        # Sekunden fuer die Anfrage an den Uebersetzungsdienst
SHOW_MS = 12000     # Anzeigedauer der Uebersetzung: doppelter swaync-"timeout" (6 s)


def notify(summary, body="", urgency="normal", expire_ms=None):
    cmd = ["notify-send", "-a", "Crow Translate", "-u", urgency]
    if expire_ms:
        cmd += ["-t", str(expire_ms)]
    subprocess.run(cmd + [summary, body], check=False)


def translate(text, target):
    result = subprocess.run(["crow", "-j", "-t", target, text],
                            capture_output=True, text=True, timeout=TIMEOUT,
                            check=True)
    return json.loads(result.stdout)


def options(data):
    lines = []
    for kind, entries in data.get("translationOptions", {}).items():
        for entry in entries:
            lines.append(f"{entry['word']} ({kind}): "
                         + ", ".join(entry["translations"]))
    return lines[:MAX_OPTIONS]


def main():
    selection = subprocess.run(["wl-paste", "--primary", "--no-newline"],
                               capture_output=True, text=True, check=False)
    text = " ".join(selection.stdout.split())[:MAX_CHARS]
    if not text:
        notify("Crow Translate", "Kein Text markiert.")
        return

    try:
        for target in TARGETS:
            data = translate(text, target)
            if data["translation"].strip().casefold() != text.casefold():
                break
    except (subprocess.SubprocessError, json.JSONDecodeError, KeyError) as err:
        syslog.openlog("CrowTranslate")
        syslog.syslog(f"Uebersetzung von {text!r} fehlgeschlagen: {err}")
        notify("Crow Translate", "Uebersetzung fehlgeschlagen.", "critical")
        return

    body = "\n".join([data["translation"], *options(data)])
    notify(text, body, expire_ms=SHOW_MS)


if __name__ == "__main__":
    main()
