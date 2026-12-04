# incus-image-server

A unified simplestreams image server for LXC/LXD/Incus, with a multi-distro
build pipeline and live-ISO remastering support.

## Structure

```
incus-image-server/
├── server/              # Elixir/Phoenix simplestreams server (polar base)
├── manifests/           # Distrobuilder YAMLs + wrapper scripts
├── chromiumos-stage3/   # Arch-agnostic ChromiumOS stage3 builder
└── penguins-eggs/       # ChromiumOS family support for penguins-eggs
```

## Components

### server/
Phoenix application serving the simplestreams protocol for LXC, LXD, and Incus.
- Multi-tenant spaces with per-space credential generation
- Storage-backend agnostic: S3/S3-compatible or local filesystem
- Direct multipart upload endpoint alongside CI/CD publish pipeline
- No architecture or distro constraints in the data model

### manifests/
Distrobuilder YAML manifests and wrapper scripts covering:
- Debian, Ubuntu, Devuan, Alpine, Arch Linux
- Fedora, AlmaLinux, Rocky Linux, openSUSE
- Gentoo (OpenRC + systemd, container + VM)
- ChromiumOS (via stage3 wrapper script)
- Talos Linux (VM only, via wrapper script)

### chromiumos-stage3/
Parameterized ChromiumOS stage3 builder integrated from the canonical
[Interested-Deving-1896/chromiumos-stage3](https://github.com/Interested-Deving-1896/chromiumos-stage3)
fork of sebanc/chromiumos-stage3. The Incus integration retains its multi-board
extensions for amd64 (`reven`) and arm64 (generic + hardware-specific boards
from openFyde). Board configurations are in `boards/`.

The Incus image wrapper resolves its amd64 `reven` release artifact from the
Interested-Deving-1896 fork by default. The fork must publish compatible
board-specific `.tar.xz` release assets before that download path can succeed.

### penguins-eggs/
ChromiumOS family backend for penguins-eggs live-ISO remastering tool.
Covers package management via Portage + Chromebrew, derivative detection,
and browser flavour selection.

## Sources

| Component | Upstream |
|---|---|
| server | upmaru/polar |
| server upload | Hye-Ararat/Image-Server |
| manifests/ubuntu.yml | f-bn/incus-images |
| manifests/gentoo/ | liangyongxiang/my-gentoo-incus-scripts |
| chromiumos-stage3 | [Interested-Deving-1896/chromiumos-stage3](https://github.com/Interested-Deving-1896/chromiumos-stage3) (fork of sebanc/chromiumos-stage3) |
| chromiumos-stage3 arm64 board overlays | openFyde |
| penguins-eggs distro matrix | openos-project/penguins-eggs |
