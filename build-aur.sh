#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

if (( $# > 1 )) || [[ $# == 1 && ! $1 =~ ^[[:alnum:]_+@-][[:alnum:]_.+@-]*$ ]]; then
  echo "Usage: $0 [package-directory]" >&2
  exit 2
fi

git submodule update --init -- AUR
exec docker compose run --build --rm --workdir /pkgbuilds/AUR build_packages "$@"
