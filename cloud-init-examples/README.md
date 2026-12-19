# cloud-init examples

One set of examples per Linux distribution built in this repository, in **NoCloud**
format (`meta-data` + `user-data`). All the configuration, network included, lives in
the `user-data`.

| Directory | Image | Init | Packages | Docker |
|---|---|---|---|---|
| `alpine/` | Alpine (alpine32xx) | OpenRC | apk | `docker` (apk) |
| `debian/` | Debian 13 | systemd | apt | `docker.io` |
| `rocky/`  | Rocky Linux 10 | systemd | dnf | `podman-docker` (Docker CE optional) |

Each `user-data` shows the same features:

1. **`ops` user with sudo** (`NOPASSWD`, `sudo`/`wheel` group).
2. **SSH key as the only login method**: `lock_passwd: true`, `ssh_pwauth: false`,
   `disable_root: true`.
3. **Package installation**: `vim` + Docker.
4. **Post-install service + script** through `write_files` (systemd unit, or OpenRC
   service on Alpine).
5. **Running commands** through `runcmd` (enabling services, adding the user to the
   docker group, `docker run hello-world` test).
6. **Network configuration** in the `user-data`: cloud-init does not apply network
   settings from user-data directly, so a drop-in
   `/etc/cloud/cloud.cfg.d/99-network.cfg` (a valid cloud-init source) is written
   with `write_files`. Network Config v2, **DHCP by default, static IP commented out**.

> ⚠️ You must replace the public key
> `ssh-ed25519 AAAA…_REMPLACEZ_PAR_VOTRE_CLE …` with your own, otherwise you will not
> be able to log in (no password is active).

> ℹ️ **Static IP & first boot**: a drop-in written by `write_files` is read at the
> *next network render* (in practice the 2nd boot). For a **static IP to apply at
> first boot**, provide it through the datasource's `network-config` (separate file)
> rather than the user-data — this is a cloud-init design limit, not a limit of these
> examples.

## Usage

### Nutanix / OpenStack
Paste the content of `user-data` into the VM's *Custom Script / cloud-init* field
(guest customization). The network usually comes from the cluster metadata (DHCP);
the `user-data` drop-in takes over for manual settings.

### Local seed ISO (NoCloud) — to test with QEMU
```sh
cd alpine   # or debian / rocky

# Method 1: cloud-localds (cloud-image-utils package)
cloud-localds seed.iso user-data meta-data

# Method 2: genisoimage / mkisofs (label MUST be cidata)
genisoimage -output seed.iso -volid cidata -joliet -rock \
    user-data meta-data
```
Then attach `seed.iso` as a second CD drive when booting the qcow2:
```sh
qemu-system-x86_64 -enable-kvm -m 2048 -cpu host \
    -drive file=image.qcow2,if=virtio \
    -drive file=seed.iso,media=cdrom \
    -nic user,hostfwd=tcp::2222-:22
# then: ssh -p 2222 ops@localhost
```

## Checking / debugging on the VM
```sh
cloud-init status --long          # status
cloud-init schema --system        # validate the applied config
journalctl -u cloud-init          # (systemd) logs
cat /var/log/cloud-init-output.log
```
To replay cloud-init on a test VM: `cloud-init clean --logs && reboot`.
