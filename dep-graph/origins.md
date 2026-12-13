# incus-image-server Origins

Original project — unified simplestreams image server for LXC/LXD/Incus with multi-distro build pipeline.

| Origin | Host | Fork in I-D-1896 |
|--------|------|-----------------|
| [lxc/incus](https://github.com/lxc/incus) | GitHub | ✅ |
| [lxc/distrobuilder](https://github.com/lxc/distrobuilder) | GitHub | ✅ |
| [sebanc/chromiumos-stage3](https://github.com/sebanc/chromiumos-stage3) via [Interested-Deving-1896/chromiumos-stage3](https://github.com/Interested-Deving-1896/chromiumos-stage3) | GitHub | ✅ |

The Incus image-server ChromiumOS stage3 integration uses the Interested-Deving-1896 fork as its canonical ChromiumOS stage3 repository/artifact source. The Incus component retains its local multi-board extensions; upstream-derived changes should be reconciled with the fork rather than switching the backend back to sebanc directly.
