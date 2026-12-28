# yavalinux pkgbuilds
This repository contains PKGBUILD files customized for [YavaLinux](https://github.com/yavalinux)

### How to use
These are just package builds for [yavalinux-archrepo](https://github.com/yavalinux/archrepo)

Install `google-chrome`, `nvm`, `sublime-text-4`, `visual-studio-code-bin`, and `calamares-git` with `yay` during the downstream build.

From this checkout, build with Docker Compose on an x86_64 host.

```sh
mkdir -p "$HOME/w/yavaos/pacman_cache" "$HOME/w/yavaos/repo/x86_64"
docker compose run --build --rm build_packages
```

The container uses the December 1, 2026 Arch Linux Archive snapshot and reuses
downloads in `~/w/yavaos/pacman_cache`. After all packages build, it replaces
the previous package archives and regenerates
`yavalinux.db` and `yavalinux.files` in `~/w/yavaos/repo/x86_64`.
