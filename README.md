# Ricelul Quickshell

A personal desktop shell configuration for [Quickshell](https://github.com/quickshell-mirror/quickshell), built with QML.

## Overview

This repository contains the configuration and components used to customize my desktop environment. It may include panels, widgets, launchers, notifications, or other shell elements depending on the local setup.

## Requirements

- Quickshell
- A compatible desktop environment (Use Niri btw)
- QML modules required by the individual components

## Installation

Back up any existing configuration before replacing it:

```bash
cp -r ~/.config/quickshell ~/.config/quickshell.backup
```

Place this repository at:

```text
~/.config/quickshell
```

Then restart Quickshell or the desktop session.

## Usage

Start or reload Quickshell according to the method used by your desktop environment:

```bash
quickshell
```

Consult the Quickshell documentation for service setup and desktop integration options.

## Customization

Most visual settings and component behavior can be changed by editing the QML and configuration files in this directory. Restart or reload Quickshell after making changes.

## License

MIT License.