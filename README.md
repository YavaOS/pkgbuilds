# yavaos pkgbuilds
This repository contains PKGBUILD files customized for [YavaOS](https://github.com/yavaos)

### How to use
These are just package builds for [yavaos-archrepo](https://github.com/yavaos/archrepo)

Install `google-chrome`, `nvm`, `sublime-text-4`, `visual-studio-code-bin`, and `calamares-git` with `yay` during the downstream build.

From this checkout, build with Docker Compose on an x86_64 host.

```sh
mkdir -p "$HOME/w/yavaos/pacman_cache" "$HOME/w/yavaos/repo/x86_64"
docker compose run --build --rm build_packages
```

The container uses the December 1, 2026 Arch Linux Archive snapshot and reuses
downloads in `~/w/yavaos/pacman_cache`. After all packages build, it replaces
the previous package archives and regenerates
`yavaos.db` and `yavaos.files` in `~/w/yavaos/repo/x86_64`.

To rebuild one package, pass its directory name from this checkout.

```sh
docker compose run --build --rm build_packages yavaos-hyprland-git
```

This replaces older versions of that package and keeps the other packages
in the repository and both indexes. On an empty repository, only the selected
package is published.

Compose stores makepkg sources in the `makepkg_sources` volume across runs,
including runs with `--rm`. Git fetches updates from upstream on each build.
Each selected recipe still runs in a clean working directory so changed
sources are packaged even when the version stays the same.
