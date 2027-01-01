#!/bin/bash
# Maintainer: Hamed Mahmoudkhani <ainyava+distro@gmail.com>
set -euo pipefail
shopt -s nullglob

if (( $# > 1 )); then
  echo "Usage: ${0##*/} [package-directory]" >&2
  exit 2
fi

pkgbuilds=(./*/PKGBUILD)
if (( $# == 1 )); then
  if [[ ! $1 =~ ^[[:alnum:]_+@-][[:alnum:]_.+@-]*$ || ! -f ./$1/PKGBUILD ]]; then
    echo "Unknown package: $1" >&2
    exit 2
  fi
  pkgbuilds=("./$1/PKGBUILD")
  if [[ $1 == openrgb-bin ]]; then
    pkgbuilds=(./mbedtls2/PKGBUILD "${pkgbuilds[@]}")
  fi
fi
if ((${#pkgbuilds[@]} == 0)); then
  echo "No package recipes found in $PWD" >&2
  exit 1
fi

pacman-key --init
pacman-key --populate archlinux
pacman -Sy --needed --noconfirm base-devel git
install -d -m 0750 /etc/sudoers.d
printf 'builder ALL=(root) NOPASSWD: /usr/bin/pacman\n' >/etc/sudoers.d/makepkg
chmod 0440 /etc/sudoers.d/makepkg

workdir=$(mktemp -d)
publish_dir=
trap 'rm -rf -- "$workdir" "${publish_dir:-}"' EXIT
mkdir "$workdir/packages"
chown builder:builder "$workdir" "$workdir/packages"

for pkgbuild in "${pkgbuilds[@]}"; do
  recipe_dir=${pkgbuild%/PKGBUILD}
  if [[ ${recipe_dir##*/} == openrgb-bin ]]; then
    pacman -U --needed --noconfirm "$workdir/packages"/mbedtls2-[0-9]*.pkg.tar.zst
  fi
  package_dir="$workdir/${recipe_dir##*/}"
  cp -R -- "$recipe_dir" "$package_dir"
  # Submodule Git pointers refer to the host checkout.
  rm -f -- "$package_dir/.git"
  patch_file="/pkgbuilds/patches/${recipe_dir##*/}.patch"
  if [[ -f $patch_file ]]; then
    patch --batch --forward -d "$package_dir" -p0 < "$patch_file"
  fi
  chown -R builder:builder "$package_dir"
  source_dir="/var/cache/makepkg/${recipe_dir##*/}"
  install -d -o builder -g builder "$source_dir"
  echo "Building ${recipe_dir##*/}"
  (
    cd "$package_dir"
    # Serialize updates to this recipe's Git mirrors.
    exec 8<"$source_dir"
    flock 8
    runuser -u builder -- env SRCDEST="$source_dir" PKGDEST="$workdir/packages" \
      makepkg --cleanbuild --syncdeps --noconfirm
  )
done

cd "$workdir/packages"
packages=()
for archive in *.pkg.tar.zst; do
  [[ ${archive%-*-*-*} == *-debug ]] || packages+=("$archive")
done
if ((${#packages[@]} == 0)); then
  echo "No package archives were built" >&2
  exit 1
fi
repo=/repo
exec 9<"$repo"
flock 9

# Arch filenames end in -pkgver-pkgrel-arch.pkg.tar.zst.
# Keep unrelated archives in the index and exclude superseded versions.
declare -A rebuilt=()
for archive in "${packages[@]}"; do
  rebuilt["${archive%-*-*-*}"]=1
done
index_packages=("${packages[@]}")
superseded=()
for old_package in "$repo"/*.pkg.tar.zst; do
  archive=${old_package##*/}
  if [[ ! ${rebuilt[${archive%-*-*-*}]+yes} ]]; then
    index_packages+=("$old_package")
  elif [[ ! -f $archive ]]; then
    superseded+=("$old_package")
  fi
done
runuser -u builder -- repo-add yavaos.db.tar.gz "${index_packages[@]}"

repo_uid=$(stat -c '%u' "$repo")
repo_gid=$(stat -c '%g' "$repo")
publish_dir=$(mktemp -d "$repo/.build.XXXXXXXX")
install -o "$repo_uid" -g "$repo_gid" -m 0644 -- "${packages[@]}" "$publish_dir"
for index in yavaos.db yavaos.files; do
  install -o "$repo_uid" -g "$repo_gid" -m 0644 -- "$index.tar.gz" "$publish_dir/$index"
done

for artifact in "${packages[@]}" yavaos.files yavaos.db; do
  mv -fT -- "$publish_dir/$artifact" "$repo/$artifact"
done
rm -f -- "${superseded[@]}"
