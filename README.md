# Packer — generic qcow2 images

[Packer](https://www.packer.io/) templates (HCL2, **qemu** builder) that produce
ready-to-use **UEFI qcow2** images for Nutanix AHV, OpenStack, KVM/libvirt or OVHcloud
bare metal (BYOI).

Linux images ship **with no user and no active password**: configuration (users, SSH
keys, network…) is applied at first boot by **cloud-init**. Windows images are
**sysprepped**.

## Images

| Directory | OS | Version | Build-time access |
|---|---|---|---|
| `alpine-latest` | Alpine Linux | latest stable, detected automatically | SSH `root`, random password |
| `debian13-us-uefi` | Debian 13 (Trixie) | latest 13.x, detected automatically | SSH `root` / `s0m3password` |
| `rocky10` | Rocky Linux 10 | `Rocky-10-latest` minimal | SSH `root` / `packer` (locked at the end of the build) |
| `windows2022-datacenter-fr-uefi` | Windows Server 2022 Datacenter FR | ISO provided by you | WinRM `administrateur` / `PasswOrd4g` |
| `windows2022-datacenter-us-uefi` | Windows Server 2022 Datacenter US | ISO provided by you | WinRM `administrator` / `PasswOrd4g` |
| `windows2025-datacenter-fr-uefi` | Windows Server 2025 Datacenter FR | ISO provided by you | WinRM `Administrateur` / `PasswOrd4g` |
| `windows2025-datacenter-us-uefi` | Windows Server 2025 Datacenter US | ISO provided by you | WinRM `Administrator` / `PasswOrd4g` |

These credentials are only used by Packer during the build. To change them, edit the
`.pkr.hcl` file (and, for Windows, `answer_files/*/Autounattend.xml`).

## Requirements

A Linux x86_64 host with hardware virtualization (KVM) and:

- `packer` ≥ 1.9 (the `qemu` and `windows-update` plugins are installed by `packer init`)
- `qemu-system-x86_64`, `qemu-utils` and the `ovmf` UEFI firmware
- `curl`, `sha256sum`
- for Windows: `7z` (`p7zip-full`), to extract the virtio drivers

## Building an image

```sh
cd debian13-us-uefi
./build
```

Each `build` script:

1. downloads the installation ISO if needed (Alpine, Debian and Rocky: from the
   official mirrors, checking for the latest published release);
2. for Windows, downloads `virtio-win.iso` through `get-virtio-win.sh` (only when a
   new release is published) and extracts the drivers;
3. runs `packer init` then `packer build`;
4. writes the image to `<directory>/images/`.

Logs are written to the image directory (`buildlog_*.log`, `packerlog_*.log`). To
watch or debug an installation, connect to the **VNC** address printed in the Packer
log.

### Useful variables

| Variable | Image | Effect |
|---|---|---|
| `ALPINE_VERSION=3.22.1` | `alpine-latest` | pins the Alpine version |
| `DEBIANVERSION=13.6.0` | `debian13-us-uefi` | pins the Debian version |
| `ISO_URL=<url>` | Windows | downloads the ISO when `OS_ISO/` is empty |

### Windows ISO

Windows ISOs cannot be redistributed: put the installation ISO in
`<directory>/OS_ISO/` before building, or pass its URL:

```sh
ISO_URL=https://example.local/isos/windows-server-2025-en.iso ./build
```

### Building several images

`build-all` runs the `./build` scripts one after another and gathers the logs in
`logs/<timestamp>/` (one log per image plus a summary):

```sh
./build-all                                  # all images
./build-all alpine-latest debian13-us-uefi   # only these, in this order
./build-all --list                           # list available targets
./build-all --stop-on-error                  # stop at the first failure
```

For example, to rebuild every image each evening:

```cron
3 19 * * * /path/to/Packer/build-all
```

## What's in the images

**Alpine**: `setup-alpine` install driven by an answer file (`httpdir/answer`),
`cloud-init`, `python3`, `iptables`, daily `apk upgrade` (`/etc/periodic/daily`) and
root SSH login disabled. 750 MB disk.

**Debian 13**: preseed install (`http/preseed.cfg`), `cloud-init` and
`cloud-guest-utils`. The `make_image_bootable.sh` script is placed in `/root/.ovh/`
for bare-metal BYOI use.

**Rocky Linux 10**: kickstart install (`http/ks.cfg`) from the minimal ISO; QEMU runs
with `-cpu host` because EL10 requires x86-64-v2. `cloud-init` and `qemu-guest-agent`
are enabled, the cloud-init state is reset and the root account is locked
(`passwd -l root`) at the end of the build. `make_image_bootable.sh` is placed in
`/root/.ovh/`.

**Windows Server 2022**: unattended install (`Autounattend.xml`), virtio drivers,
WinRM during the build, RDP enabled, Appx removal and debloating/compaction, then
sysprep.

**Windows Server 2025**: same approach, plus Windows updates (`rgl/windows-update`
plugin), a final cleanup (WinSxS, caches, TRIM) and sysprep preparation. Windows
Defender stays enabled in the image.

## Using the images with cloud-init

[`cloud-init-examples/`](cloud-init-examples/) contains one NoCloud set
(`meta-data` + `user-data`) per Linux distribution: sudo user with an SSH key, package
installation, a post-install service and network configuration.

## Layout

```
.
├── build-all              # runs several builds
├── get-virtio-win.sh      # downloads virtio-win.iso only when it changed
├── cloud-init-examples/   # NoCloud examples (alpine, debian, rocky)
└── <image>/
    ├── build              # build script
    ├── packer.pkr.hcl     # Packer template
    ├── http/ | httpdir/   # preseed, kickstart or answer file served over HTTP
    ├── answer_files/      # Autounattend.xml (Windows)
    ├── scripts/           # provisioners
    ├── OS_ISO/            # installation ISO (not versioned)
    └── images/            # resulting qcow2 (not versioned)
```
