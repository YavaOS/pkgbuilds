#!/bin/bash
# Maintainer: Hamed Mahmoudkhani <ainyava+distro@gmail.com>
set -euo pipefail
shopt -s nullglob

pkgbuilds=(./*/PKGBUILD)
if (( ${#pkgbuilds[@]} == 0 )); then
  echo "No package recipes found in $PWD" >&2
  exit 1
fi

pacman-key --init
pacman-key --populate archlinux
pacman -Syuu --needed --noconfirm base-devel git
install -d -m 0750 /etc/sudoers.d
printf 'builder ALL=(root) NOPASSWD: /usr/bin/pacman\n' > /etc/sudoers.d/makepkg
chmod 0440 /etc/sudoers.d/makepkg

workdir=$(mktemp -d)
publish_dir=
trap 'rm -rf -- "$workdir" "${publish_dir:-}"' EXIT
mkdir "$workdir/packages"
chown builder:builder "$workdir" "$workdir/packages"

for pkgbuild in "${pkgbuilds[@]}"; do
  recipe_dir=${pkgbuild%/PKGBUILD}
  package_dir="$workdir/${recipe_dir##*/}"
  cp -R -- "$recipe_dir" "$package_dir"
  chown -R builder:builder "$package_dir"
  echo "Building ${recipe_dir##*/}"
  (
    cd "$package_dir"
    runuser -u builder -- env PKGDEST="$workdir/packages" \
      makepkg --cleanbuild --syncdeps --noconfirm
  )
done

cd "$workdir/packages"
packages=(*.pkg.tar.zst)
if (( ${#packages[@]} == 0 )); then
  echo "No package archives were built" >&2
  exit 1
fi
runuser -u builder -- repo-add yavalinux.db.tar.gz "${packages[@]}"

repo=/repo
repo_uid=$(stat -c '%u' "$repo")
repo_gid=$(stat -c '%g' "$repo")
publish_dir=$(mktemp -d "$repo/.build.XXXXXXXX")
install -o "$repo_uid" -g "$repo_gid" -m 0644 -- "${packages[@]}" "$publish_dir"
for index in yavalinux.db yavalinux.files; do
  install -o "$repo_uid" -g "$repo_gid" -m 0644 -- "$index.tar.gz" "$publish_dir/$index"
done

exec 9< "$repo"
flock 9
for artifact in "${packages[@]}" yavalinux.files yavalinux.db; do
  mv -fT -- "$publish_dir/$artifact" "$repo/$artifact"
done
for old_package in "$repo"/*.pkg.tar.*; do
  if [[ ! -f ${old_package##*/} ]]; then
    rm -f -- "$old_package"
  fi
done
