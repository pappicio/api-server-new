# OC Plugin Manager for SBC

`oc-plugin` brings the OpenCreator plugin management system to Linux-based SBCs running OpenCreator in **Tunneled Mode**.

It allows you to install, manage and run compatible OpenCreator plugins directly on the SBC, without having to manage each plugin manually.

The manager follows the same general workflow used in SoC mode, adapting paths and startup integration to the SBC environment.

## Features

- **Plugin management:** list and manage installed OpenCreator plugins using the `oc-plugin` command.
- **Dedicated plugin directory:** plugins are installed under `~/printer_data/plugins/`.
- **Automatic synchronization:** plugin synchronization is triggered whenever Klipper or Moonraker starts, keeping the plugin environment aligned with the running system.
- **Boot integration:** registered startup items are handled automatically at boot through `oc-plugin-boot.service`.
- **Upstream compatibility:** the original `oc_plugin.py` is downloaded and installed unmodified. The manager does not fork or modify its implementation.
- **Easy updates:** run the installer again to download and install the latest available `oc_plugin.py`.

## Requirements

- A Linux-based SBC running OpenCreator in Tunneled Mode.
- A normal user account with access to `~/printer_data/`.
- `git` and the required system utilities.
- `sudo` access for operations that require system-level permissions.

## Installation

Clone the repository:

```bash
cd ~
git clone https://github.com/pappicio/oc-plugin-manager-for-SBC-.git oc-plugin-manager-for-SBC
cd ~/oc-plugin-manager-for-SBC
```

Run the installer as your normal user (do not run it as root):

```bash
sh install.sh
```

## Usage

List installed plugins:

```bash
oc-plugin list
```

Use the `oc-plugin` command to manage your installed plugins.

## How it works

The plugin manager is installed on the SBC and uses the user's printer data directory as its plugin environment.

- Plugins are stored in `~/printer_data/plugins/`.
- Synchronization runs whenever Klipper or Moonraker starts.
- Startup items are executed at boot through `oc-plugin-boot.service`.
- The manager uses the original upstream `oc_plugin.py` without modifying its source.

This provides an SBC-side plugin environment for OpenCreator's Tunneled Mode, following the same basic management approach as the SoC implementation.

## Updating

To update the manager and its downloaded `oc_plugin.py`, simply run the installer again:

```bash
cd ~/oc-plugin-manager-for-SBC-
sh install.sh
```

## Uninstallation

From the repository directory, run:

```bash
sh uninstall.sh
```

## Compatibility notes

This project targets **SBC / Tunneled Mode**, not the Creator 5 SoC environment.

Plugins that contain hardcoded `/usr/data` paths or depend on SoC-specific services and directories are not automatically compatible with the SBC.

A plugin must support the SBC filesystem layout and runtime environment to work correctly.

## License

GNU General Public License v3.0 (GPL-3.0).
