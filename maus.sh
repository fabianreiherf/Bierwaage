#!/bin/bash
# Bierwaage-TV: blendet den Mauszeiger auf dem Fernseher dauerhaft aus.
# Aufruf auf dem Raspberry:  curl -fsSL https://fabianreiherf.github.io/Bierwaage/maus.sh | sudo bash
set -e
if [ "$(id -u)" != 0 ]; then echo "Bitte mit sudo starten."; exit 1; fi

DIR=/opt/bierwaage-tv/cursor
echo "1/3  Unsichtbaren Mauszeiger anlegen ..."
mkdir -p "$DIR/unsichtbar/cursors"
python3 - "$DIR/unsichtbar/cursors/left_ptr" <<'PY'
import struct, sys
# Xcursor-Datei mit einem einzigen, durchsichtigen Bildpunkt (Groessen 24 und 48)
sizes = [24, 48]
head = 16 + 12 * len(sizes)
chunks = []
pos = head
toc = b''
for s in sizes:
    img = struct.pack('<9I', 36, 0xfffd0002, s, 1, 1, 1, 0, 0, 0) + struct.pack('<I', 0)
    toc += struct.pack('<3I', 0xfffd0002, s, pos)
    chunks.append(img)
    pos += len(img)
data = b'Xcur' + struct.pack('<3I', 16, 0x10000, len(sizes)) + toc + b''.join(chunks)
open(sys.argv[1], 'wb').write(data)
PY
cd "$DIR/unsichtbar/cursors"
for n in default arrow top_left_arrow left_arrow pointer hand1 hand2 text xterm watch wait progress \
         crosshair cross grab grabbing move fleur not-allowed help question_arrow; do
  ln -sf left_ptr "$n"
done
printf '[Icon Theme]\nName=unsichtbar\n' > "$DIR/unsichtbar/index.theme"
ln -sfn unsichtbar "$DIR/default"

echo "2/3  Fernseher-Anzeige umstellen ..."
mkdir -p /etc/systemd/system/bierwaage-tv-kiosk.service.d
cat > /etc/systemd/system/bierwaage-tv-kiosk.service.d/mauszeiger.conf <<EOF
[Service]
Environment=XCURSOR_PATH=$DIR
Environment=XCURSOR_THEME=unsichtbar
Environment=XCURSOR_SIZE=24
EOF
systemctl daemon-reload

echo "3/3  Fertig. Der Raspberry startet in 5 Sekunden neu ..."
sleep 5
reboot
