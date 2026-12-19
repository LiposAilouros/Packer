# Packer — images qcow2 génériques

Templates [Packer](https://www.packer.io/) (HCL2, builder **qemu**) qui produisent des
images **qcow2 UEFI** prêtes à l'emploi pour Nutanix AHV, OpenStack, KVM/libvirt ou le
baremetal OVHcloud (BYOI).

Les images Linux sont livrées **sans utilisateur ni mot de passe actif** : la
configuration (utilisateurs, clés SSH, réseau…) se fait au premier boot via
**cloud-init**. Les images Windows sont **syspreppées**.

## Images

| Répertoire | Système | Version | Accès pendant le build |
|---|---|---|---|
| `alpine-latest` | Alpine Linux | dernière stable, détectée automatiquement | SSH `root`, mot de passe aléatoire |
| `debian13-us-uefi` | Debian 13 (Trixie) | dernière 13.x, détectée automatiquement | SSH `root` / `s0m3password` |
| `rocky10` | Rocky Linux 10 | `Rocky-10-latest` minimal | SSH `root` / `packer` (verrouillé en fin de build) |
| `windows2022-datacenter-fr-uefi` | Windows Server 2022 Datacenter FR | ISO fournie | WinRM `administrateur` / `PasswOrd4g` |
| `windows2022-datacenter-us-uefi` | Windows Server 2022 Datacenter US | ISO fournie | WinRM `administrator` / `PasswOrd4g` |
| `windows2025-datacenter-fr-uefi` | Windows Server 2025 Datacenter FR | ISO fournie | WinRM `Administrateur` / `PasswOrd4g` |
| `windows2025-datacenter-us-uefi` | Windows Server 2025 Datacenter US | ISO fournie | WinRM `Administrator` / `PasswOrd4g` |

Les identifiants ci-dessus ne servent qu'à Packer pendant la construction. Pour les
changer, modifier le `.pkr.hcl` (et, pour Windows, l'`answer_files/*/Autounattend.xml`).

## Prérequis

Sur une machine Linux x86_64 avec la virtualisation activée (KVM) :

- `packer` ≥ 1.9 (les plugins `qemu` et `windows-update` sont installés par `packer init`)
- `qemu-system-x86_64`, `qemu-utils` et le firmware UEFI `ovmf`
- `curl`, `sha256sum`
- pour Windows : `7z` (`p7zip-full`), afin d'extraire les drivers virtio

## Construire une image

```sh
cd debian13-us-uefi
./build
```

Chaque script `build` :

1. télécharge l'ISO d'installation si nécessaire (Alpine, Debian et Rocky : depuis
   les miroirs officiels, en vérifiant la dernière version publiée) ;
2. pour Windows, télécharge `virtio-win.iso` via `get-virtio-win.sh` (seulement si
   une nouvelle version est publiée) et en extrait les drivers ;
3. lance `packer init` puis `packer build` ;
4. dépose l'image dans `<répertoire>/images/`.

Les logs sont écrits dans le répertoire (`buildlog_*.log`, `packerlog_*.log`). Pour
suivre ou déboguer une installation, se connecter à l'adresse **VNC** indiquée dans
le log Packer.

### Variables utiles

| Variable | Image | Effet |
|---|---|---|
| `ALPINE_VERSION=3.22.1` | `alpine-latest` | fige la version d'Alpine |
| `DEBIANVERSION=13.6.0` | `debian13-us-uefi` | fige la version de Debian |
| `ISO_URL=<url>` | Windows | télécharge l'ISO si `OS_ISO/` est vide |

### ISO Windows

Les ISO Windows ne sont pas redistribuables : déposer l'ISO d'installation dans
`<répertoire>/OS_ISO/` avant le build, ou passer son URL :

```sh
ISO_URL=https://exemple.local/isos/windows-server-2025-fr.iso ./build
```

### Construire plusieurs images

`build-all` enchaîne les `./build` et regroupe les logs dans `logs/<horodatage>/`
(un log par image et un résumé) :

```sh
./build-all                                  # toutes les images
./build-all alpine-latest debian13-us-uefi   # seulement celles-ci, dans cet ordre
./build-all --list                           # cibles disponibles
./build-all --stop-on-error                  # arrêt à la première erreur
```

Par exemple, pour reconstruire toutes les images chaque soir :

```cron
3 19 * * * /chemin/vers/Packer/build-all
```

## Contenu des images

**Alpine** : installation `setup-alpine` avec un answer file (`httpdir/answer`),
`cloud-init`, `python3`, `iptables`, mise à jour quotidienne par `apk upgrade`
(`/etc/periodic/daily`) et connexion SSH root désactivée. Disque de 750 Mo.

**Debian 13** : installation preseed (`http/preseed.cfg`), `cloud-init` et
`cloud-guest-utils`. Le script `make_image_bootable.sh` est déposé dans `/root/.ovh/`
pour un usage baremetal BYOI.

**Rocky Linux 10** : installation kickstart (`http/ks.cfg`) depuis l'ISO minimal ;
QEMU est lancé avec `-cpu host` car EL10 exige x86-64-v2. `cloud-init` et
`qemu-guest-agent` sont activés, l'état cloud-init est réinitialisé et le compte root
est verrouillé (`passwd -l root`) en fin de build. `make_image_bootable.sh` est déposé
dans `/root/.ovh/`.

**Windows Server 2022** : installation sans intervention (`Autounattend.xml`),
drivers virtio, WinRM pendant le build, RDP activé, suppression des Appx et allègement
(debloat, compaction), puis sysprep.

**Windows Server 2025** : même principe, avec en plus l'application des mises à jour
Windows (plugin `rgl/windows-update`), un nettoyage final (WinSxS, caches, TRIM) et la
préparation au sysprep. Windows Defender reste actif dans l'image.

## Utiliser les images avec cloud-init

Le dossier [`cloud-init-examples/`](cloud-init-examples/) contient un jeu NoCloud
(`meta-data` + `user-data`) par distribution Linux : utilisateur sudo avec clé SSH,
installation de paquets, service post-install et configuration réseau.

## Arborescence

```
.
├── build-all              # orchestration de plusieurs builds
├── get-virtio-win.sh      # téléchargement conditionnel de virtio-win.iso
├── cloud-init-examples/   # exemples NoCloud (alpine, debian, rocky)
└── <image>/
    ├── build              # script de build
    ├── packer.pkr.hcl     # template Packer
    ├── http/ | httpdir/   # preseed, kickstart ou answer file servis par HTTP
    ├── answer_files/      # Autounattend.xml (Windows)
    ├── scripts/           # provisioners
    ├── OS_ISO/            # ISO d'installation (non versionné)
    └── images/            # qcow2 produit (non versionné)
```
