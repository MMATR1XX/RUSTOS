# Axiom OS

An Arch-compatible Linux distribution project aimed first at **older, low-memory computers**
(reference machine: Intel Core i3-5005U, 2 GB RAM, 90 GB disk, Intel HD 5500) and second at
modern desktops and gaming PCs. Package base: Arch Linux repositories plus the CachyOS repository
and `linux-cachyos` kernel.

> **Project status: pre-alpha source tree. No ISO has been built or booted yet.**
> See [Verification status](#verification-status) for exactly what has and has not been tested.
> There is no release, no download link and no published repository.

## Editions

| | **Lite** (primary) | **Full** |
|---|---|---|
| Target | 2 GB RAM, older Intel CPUs, iGPU | 4 GB+ RAM, modern/gaming PCs |
| Desktop | XFCE, compositor **off**, animations off | XFCE, compositor **on**, animations on |
| Default theme | Axiom Dark | Axiom Midnight |
| zram / journald | zram = RAM (≤4 GiB), journal ≤ 50 MB | zram = RAM/2, journal ≤ 200 MB |
| Extras | browser + core tools | VLC, disk tools, GameMode, MangoHud, Gamescope, Lutris, Wine, `[multilib]` |

A KDE Plasma variant is **not implemented** (see [docs/architecture.md](docs/architecture.md)).

## What is in the repository

| Path | Contents |
|---|---|
| `applications/axiom-core` | GUI-free logic: validation, package backends (pacman, Flatpak), performance engine, gaming mode, frame-generation assessment, Wine management, themes, system controls |
| `applications/axiom-hub` | **Axiom Hub** – app store (Home, Categories, Search, Installed, Updates, details with screenshots, install/remove with progress) |
| `applications/axiom-settings` | **Axiom Settings** – 14 pages (Appearance … About), each wired to a real interface or shown as unavailable |
| `applications/axiom-gaming` | **Gaming Center** – gaming mode, tool installer, launch options, frame-generation report, Windows (Wine) environments |
| `applications/axiom-launcher`, `axiom-quicksettings`, `axiom-welcome` | Start menu with search/favourites/recents/power, quick settings popup, first-run window |
| `system/security` | The single root helper (`axiom-helper`) and its polkit policy |
| `editions/` | Package lists, system configuration, services and theme defaults for `common`, `lite`, `full` |
| `iso/` | archiso profile templates, boot configuration (GRUB UEFI + syslinux BIOS), `compose-profile.sh` |
| `installer/` | Calamares configuration (offline install) and post-install script |
| `branding/` | Original logo, 4 wallpapers, Plymouth theme, GRUB theme, login greeter config |
| `scripts/` | `build-iso.sh`, `install-dependencies.sh`, `validate-project.sh`, `validate-iso.sh`, `test-iso-qemu.sh`, `test-system.sh`, `benchmark.sh`, `check-packages.sh` |
| `tests/` | pytest unit + integration tests, benchmark tooling |
| `docs/` | Architecture, installation, building, troubleshooting, gaming, performance, hardware |

## Verification status

| Item | Status |
|---|---|
| Core logic (validation, parsing, perf profiles, gaming mode state, Wine prefixes, launcher logic, themes) | **Unit-tested** (`pytest`, run on a Debian sandbox) |
| Root helper allow-list, protected packages, polkit policy | **Tested** statically and with simulated sysfs; **not** tested with real `pkexec` |
| Profile composition for Lite and Full | **Tested** by `tests/integration` (files, symlinks, package lists, boot config) |
| Shell scripts | `bash -n` + `shellcheck` clean |
| GTK applications | Python-compiled only. **Never launched** (no GTK/display in the build sandbox). Expect first-run bugs |
| Package names in lists | **Not verified against live repositories** – run `scripts/check-packages.sh` on Arch first |
| ISO build (`mkarchiso`) | **Not run** – needs an Arch host with root. Sandbox had no pacman/archiso/qemu |
| Live boot, installer, installed boot | **Not tested** |
| Idle RAM, boot time, CPU use | **Not measured** – see [docs/performance.md](docs/performance.md) |
| i3-5005U hardware | **Not tested on real hardware** – see [docs/hardware-compatibility.md](docs/hardware-compatibility.md) |

## Quick start (developers)

```bash
python3 -m pip install pytest pyyaml      # plus shellcheck
scripts/validate-project.sh               # structure, shellcheck, python, pytest, profile composition
```

Building an ISO requires an Arch/CachyOS host (or privileged Arch container):

```bash
sudo scripts/install-dependencies.sh
scripts/check-packages.sh                 # verify every package exists
sudo scripts/build-iso.sh lite
scripts/test-iso-qemu.sh build/out/axiom-lite-*.iso direct
```

Details: [docs/building.md](docs/building.md). Installing: [docs/installation.md](docs/installation.md).

## Security model in one paragraph

GUI programs run as the user. Anything needing root goes through one allow-listed helper
(`pkexec /usr/lib/axiom/axiom-helper <action> <arg>`) protected by polkit `auth_admin`; arguments are
validated twice, commands are argv lists (never a shell), packages come only from signature-checked
repositories, and core packages are protected from removal. Flatpak apps install per-user without root.
See [SECURITY.md](SECURITY.md).

## Honest limitations

* Axiom does not make an Intel HD 5500 a gaming GPU. Frame generation is **not offered** on it.
* Not every Windows program works under Wine/Proton; Axiom is not a Windows replacement.
* Axiom is **not** a CachyOS spin built with CachyOS's own tooling. It uses CachyOS packages and kernel with
  its own archiso profile and installer config, because CachyOS's installer is online-only and overwrites custom Calamares config.

## Screenshots

None yet. The UI has not been run on a display; screenshots will be added after the first boot test.

## Licence

MIT for Axiom's own code ([LICENSE](LICENSE)). Packages installed from Arch/CachyOS/Flathub keep their own licences.
`lsfg-vk` is not bundled (its licence is non-commercial and it needs a purchased Lossless Scaling DLL).
