# Security policy

## Reporting
Report vulnerabilities privately to the maintainers (set a contact address here when the project is published;
none exists yet). Do not open public issues for exploitable bugs.

## Design
* One root helper (`/usr/lib/axiom/axiom-helper`) via `pkexec`, polkit `auth_admin` on every call, fixed action allow-list,
  arguments validated in the client and again in the helper, no shell, protected-package list.
* Packages: signature checking is required (`SigLevel = Required DatabaseOptional`); only configured repositories and Flathub.
* Flathub metadata and screenshots: HTTPS only, host-pinned, size-limited.
* Passwords: set during installation by Calamares and stored hashed. Axiom applications never handle or store account passwords;
  Wi-Fi passwords are passed to `nmcli` over stdin, not on the command line.
* Live session: passwordless sudo for `liveuser` exists **only** in the live image and is removed during installation.

## Known limitations
* Not independently audited. The helper has been tested only with simulated inputs, not under real `pkexec`.
* The default firewall (ufw) is enabled but its rules are ufw's defaults.
* No Secure Boot signing, no disk encryption by default (Calamares offers LUKS for automated partitioning).
* Lite's live user has an empty password (live session only; do not expose a live system to a network you do not trust).
* Trust in the CachyOS repository depends on the builder verifying its signing key.
