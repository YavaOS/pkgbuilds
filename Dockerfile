FROM archlinux:latest

COPY mirrorlist /etc/pacman.d/mirrorlist
RUN useradd --create-home --shell /bin/bash builder

COPY build.sh /usr/local/bin/build-packages
WORKDIR /pkgbuilds
ENTRYPOINT ["/usr/local/bin/build-packages"]
