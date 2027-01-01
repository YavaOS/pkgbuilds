# yavaos pkgbuilds
This repository contains PKGBUILD files customized for [YavaOS](https://github.com/yavaos)

### How to use
These are just package builds for [yavaos-archrepo](https://github.com/yavaos/archrepo)

Run both builds on an x86_64 host before preparing an ISO.

```sh
mkdir -p ../pacman_cache ../repo/x86_64
docker compose run --build --rm build_packages
./build-aur.sh
```

The first command after setup builds the top-level YavaOS recipes. The AUR
script initializes the pinned Git submodules under `AUR/` and uses the same
Docker builder. Both builds use the December 1, 2026 Arch Linux Archive,
replace older versions of the packages they build, and preserve the other
packages in `../repo/x86_64`. Both regenerate `yavaos.db` and `yavaos.files`.

To rebuild one recipe, pass its directory name.

```sh
docker compose run --build --rm build_packages yavaos-hyprland-git
./build-aur.sh google-chrome
```

Keep Nekoray pinned to 3.26-7. Its original source build references a deleted
sing-box commit. The local patch packages the official 3.26 Linux executables
with system Qt 5 libraries. OpenRGB also builds its dependency
`mbedtls2`, which uses Clang to pass its test suite on this snapshot.
The builder applies matching files in `patches/` to temporary
recipe copies. Other patches update the OpenRGB download location and replace
removed Sing releases with checksummed databases and pinned rule sets.
Review the patches when updating the corresponding submodules.

Common ISO lists group these packages under `# AUR` at the end of each
file in `../iso-common/packages/`. Comment out individual package names
there to omit them from all desktop images.

Compose stores makepkg sources in the `makepkg_sources` volume across runs,
including runs with `--rm`. Git fetches updates from upstream on each build.
Each selected recipe still runs in a clean working directory so changed
sources are packaged even when the version stays the same.
