# Exemples cloud-init

Un jeu d'exemples par distribution Linux construite ici, au format **NoCloud**
(`meta-data` + `user-data`). Toute la configuration, réseau compris, est portée
par le `user-data`.

| Dossier | Image | Init | Paquets | Docker |
|---|---|---|---|---|
| `alpine/` | Alpine (alpine32xx) | OpenRC | apk | `docker` (apk) |
| `debian/` | Debian 13 | systemd | apt | `docker.io` |
| `rocky/`  | Rocky Linux 10 | systemd | dnf | `podman-docker` (Docker CE en option) |

Chaque `user-data` illustre les mêmes fonctionnalités :

1. **Utilisateur `ops` avec sudo** (`NOPASSWD`, groupe `sudo`/`wheel`).
2. **Clé SSH comme seule méthode de connexion** : `lock_passwd: true`,
   `ssh_pwauth: false`, `disable_root: true`.
3. **Installation de paquets** : `vim` + Docker.
4. **Service post-install + script associé** via `write_files` (unité systemd ou
   service OpenRC pour Alpine).
5. **Exécution de commandes** via `runcmd` (activation des services, ajout au
   groupe docker, test `docker run hello-world`).
6. **Configuration réseau** dans le `user-data` : cloud-init n'applique pas le
   réseau depuis le user-data directement, on écrit donc un drop-in
   `/etc/cloud/cloud.cfg.d/99-network.cfg` (source cloud-init valide) via
   `write_files`. Network Config v2, **DHCP par défaut, IP fixe en commentaire**.

> ⚠️ Remplacez impérativement la clé publique
> `ssh-ed25519 AAAA…_REMPLACEZ_PAR_VOTRE_CLE …` par la vôtre, sinon vous ne
> pourrez pas vous connecter (aucun mot de passe n'est actif).

> ℹ️ **IP fixe & premier boot** : un drop-in écrit par `write_files` est lu au
> *rendu réseau suivant* (en pratique le 2ᵉ boot). Pour qu'une **IP fixe
> s'applique dès le premier boot**, il faut la fournir via le `network-config`
> du datasource (fichier séparé) plutôt que par le user-data — c'est une limite
> de conception de cloud-init, pas de ces exemples.

## Utilisation

### Nutanix / OpenStack
Coller le contenu de `user-data` dans le champ *Custom Script / cloud-init*
de la VM (guest customization). Le réseau est en général fourni par les
métadonnées du cluster (DHCP) ; le drop-in du `user-data` prend le relais pour
un réglage manuel.

### Seed ISO local (NoCloud) — pour tester avec QEMU
```sh
cd alpine   # ou debian / rocky

# Méthode 1 : cloud-localds (paquet cloud-image-utils)
cloud-localds seed.iso user-data meta-data

# Méthode 2 : genisoimage / mkisofs (label OBLIGATOIRE = cidata)
genisoimage -output seed.iso -volid cidata -joliet -rock \
    user-data meta-data
```
Puis attacher `seed.iso` en second lecteur CD au démarrage du qcow2 :
```sh
qemu-system-x86_64 -enable-kvm -m 2048 -cpu host \
    -drive file=image.qcow2,if=virtio \
    -drive file=seed.iso,media=cdrom \
    -nic user,hostfwd=tcp::2222-:22
# puis : ssh -p 2222 ops@localhost
```

## Vérifier / déboguer sur la VM
```sh
cloud-init status --long          # état
cloud-init schema --system        # validation de la config appliquée
journalctl -u cloud-init          # (systemd) logs
cat /var/log/cloud-init-output.log
```
Pour rejouer cloud-init sur une VM de test : `cloud-init clean --logs && reboot`.
