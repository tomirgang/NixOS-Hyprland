#!/usr/bin/env bash
# Entsperrt und mountet die externe USB-Platte "FrameData" beim Login.
# Gestartet per XDG-Autostart (home/autostart.nix) in GNOME und river/kwm.
#
# Die LUKS-Passphrase liegt im Secret Service (KeePassXC, Gruppe
# "Secret Service"): Eintrag "Verschluesselungspassphrase fuer 1TB Card",
# Attribute xdg:schema=org.gnome.GVfs.Luks.Password und gvfs-luks-uuid.
# Der Mount laeuft ueber GVfs:
# "gio mount" liest die Passphrase selbst aus dem Secret Service, sie muss also
# nirgends im Klartext durch ein Skript oder eine Datei laufen.
#
# Polkit fragt nicht nach: /dev/sda ist USB (HintSystem=false) und steht nicht
# in /etc/crypttab, damit greift org.freedesktop.udisks2.encrypted-unlock mit
# allow_active=yes.
#
# Log: journalctl -t FrameDataMount

set -u

LUKS_UUID="08d4e84a-cf17-4a15-84ba-9b14aa475706"
MAPPER="/dev/mapper/luks-$LUKS_UUID"
BY_UUID="/dev/disk/by-uuid/$LUKS_UUID"

DEVICE_TIMEOUT=60    # Sekunden, bis die Platte am Bus sein muss
KEYRING_TIMEOUT=300  # Sekunden, bis die KeePassXC-Datenbank entsperrt sein muss
MOUNT_RETRIES=3

log() { logger -t FrameDataMount -- "$*"; }

is_mounted() {
    findmnt -rn -S "$MAPPER" >/dev/null 2>&1
}

# Wartet auf das LUKS-Volume; USB-Erkennung kann dem Compositor hinterherhinken
wait_for_device() {
    local i
    for i in $(seq 1 $((DEVICE_TIMEOUT * 2))); do
        [ -e "$BY_UUID" ] && return 0
        sleep 0.5
    done
    return 1
}

# KeePassXC wird nach dem Login von Hand entsperrt (Eingabetaste, Touch am
# YubiKey); bis dahin ist die Standard-Collection gesperrt oder fehlt.
keyring_unlocked() {
    local state
    state=$(gdbus call --session \
                --dest org.freedesktop.secrets \
                --object-path /org/freedesktop/secrets/aliases/default \
                --method org.freedesktop.DBus.Properties.Get \
                    org.freedesktop.Secret.Collection Locked 2>/dev/null) || return 1
    [ "$state" = "(<false>,)" ]
}

wait_for_keyring() {
    local i
    for i in $(seq 1 $((KEYRING_TIMEOUT * 2))); do
        keyring_unlocked && return 0
        sleep 0.5
    done
    return 1
}

if is_mounted; then
    log "FrameData ist bereits eingehaengt, nichts zu tun"
    exit 0
fi

if ! wait_for_device; then
    log "Abbruch: LUKS-Volume $LUKS_UUID nach ${DEVICE_TIMEOUT}s nicht vorhanden"
    exit 1
fi

if ! wait_for_keyring; then
    log "Abbruch: Secret Service nach ${KEYRING_TIMEOUT}s nicht entsperrt"
    exit 1
fi

# gio erwartet den Geraetepfad, den der Volume-Monitor kennt, nicht den Symlink
device=$(readlink -f "$BY_UUID")

for attempt in $(seq 1 "$MOUNT_RETRIES"); do
    if out=$(gio mount -d "$device" 2>&1); then
        break
    fi
    log "Mount-Versuch $attempt fehlgeschlagen: $out"
    sleep 2
done

if is_mounted; then
    log "FrameData eingehaengt: $(findmnt -rn -S "$MAPPER" -o TARGET)"
    exit 0
fi

log "Abbruch: FrameData konnte nicht eingehaengt werden"
exit 1
