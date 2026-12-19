#!/bin/sh
# Télécharge virtio-win.iso depuis fedorapeople UNIQUEMENT si absent ou obsolète.
# Détecte une nouvelle version via le fichier CHECKSUM publié (latest-virtio).
# Downloads virtio-win.iso from fedorapeople ONLY if missing or outdated.
# Detects a new release through the published CHECKSUM file (latest-virtio).
#
# Usage : get-virtio-win.sh <chemin/vers/virtio-win.iso>
# Usage: get-virtio-win.sh <path/to/virtio-win.iso>
set -eu

DEST="$1"
DESTDIR="$(dirname "$DEST")"
BASE="https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/latest-virtio"
CK_NEW="${DEST}.CHECKSUM.new"
CK_CUR="${DEST}.CHECKSUM"

mkdir -p "$DESTDIR"

# 1) Récupère le CHECKSUM courant
# 1) Fetch the current CHECKSUM
curl -fsSL "${BASE}/CHECKSUM" -o "$CK_NEW"

# 2) Extrait le SHA256 attendu pour virtio-win.iso (formats BSD ou coreutils)
# 2) Extract the expected SHA256 of virtio-win.iso (BSD or coreutils format)
expected_sha=$(awk '
    /^SHA256 \(virtio-win\.iso\)[[:space:]]*=/ { print $NF; exit }
    ($2=="virtio-win.iso" || $2=="*virtio-win.iso") && $1 ~ /^[0-9a-fA-F]{64}$/ { print $1; exit }
' "$CK_NEW" || true)

need_download=0
if [ ! -f "$DEST" ]; then
    need_download=1
elif [ -n "$expected_sha" ]; then
    # On connaît le SHA attendu : on compare à l'empreinte du fichier local
    # Expected SHA known: compare it with the local file's hash
    local_sha=$(sha256sum "$DEST" | awk '{print $1}')
    [ "$local_sha" != "$expected_sha" ] && need_download=1
else
    # Repli (SHA non parsé) : on compare le CHECKSUM à la version mémorisée
    # Fallback (SHA not parsed): compare the CHECKSUM with the stored one
    if [ ! -f "$CK_CUR" ] || ! cmp -s "$CK_NEW" "$CK_CUR"; then
        need_download=1
    fi
fi

if [ "$need_download" -eq 1 ]; then
    echo "virtio-win.iso : nouvelle version ou fichier manquant -> téléchargement"
    curl -fsSL "${BASE}/virtio-win.iso" -o "$DEST"
    # Vérifie l'intégrité si le SHA attendu est connu
    # Check integrity when the expected SHA is known
    if [ -n "$expected_sha" ]; then
        got=$(sha256sum "$DEST" | awk '{print $1}')
        if [ "$got" != "$expected_sha" ]; then
            echo "ERREUR: checksum virtio-win.iso invalide (attendu $expected_sha, obtenu $got)" >&2
            exit 1
        fi
    fi
else
    echo "virtio-win.iso : déjà à jour, pas de téléchargement"
fi

# Mémorise le CHECKSUM courant pour la prochaine comparaison
# Store the current CHECKSUM for the next comparison
mv -f "$CK_NEW" "$CK_CUR"
