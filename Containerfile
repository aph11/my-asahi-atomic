# Containerfile
# Build on top of https://github.com/fedora-asahi-remix-atomic-desktops/images
ARG FEDORA_VERSION=45
FROM quay.io/fedora-asahi-remix-atomic-desktops/silverblue:${FEDORA_VERSION}

# Install some packages and fairydust kernel swap.
RUN set -euxo pipefail; \
    dnf group install -y --setopt=install_weak_deps=False development-tools; \
    dnf remove -y --no-autoremove firefox firefox-langpacks gnome-software gnome-software-rpm-ostree; \
if rpm -q gnome-software >/dev/null 2>&1; then echo "gnome-software is still installed" >&2; exit 1; fi; \
    dnf install -y --setopt=install_weak_deps=False \
        distrobox vim procps-ng curl file eza bat steam gtk2 GraphicsMagick Carla ardour9; \
    dnf copr enable -y ycollet/audinux; \
    dnf install -y --setopt=install_weak_deps=False \
        --from-repo='copr:copr.fedorainfracloud.org:ycollet:audinux' \
        BespokeSynth-weekly cardinal; \
    dnf copr enable -y lacamar/fairydust-kernel; \
    dnf install -y \
        --from-repo='copr:copr.fedorainfracloud.org:lacamar:fairydust-kernel' \
        kernel-16k kernel-16k-core kernel-16k-modules \
        kernel-16k-modules-core kernel-16k-modules-extra; \
    # remove every non-fairydust kernel package that is left
    old="$(rpm -qa 'kernel-16k*' | grep -v fairydust || true)"; \
    [ -z "$old" ] || dnf remove -y --allow-vendor-change $old; \
    # rpm leaves the old /usr/lib/modules/<kver> directory behind: delete it
    for d in /usr/lib/modules/*; do \
        case "$d" in *fairydust*) ;; *) ls -la "$d"; rm -rf "$d" ;; esac; \
    done; \
    test "$(ls /usr/lib/modules | wc -l)" = 1; \
    # remove COPR repo files and caches
    rm -f /etc/yum.repos.d/_copr:*.repo; \
    dnf clean all; \
    rm -rf /var/cache/* /var/log/* /tmp/*

# Change keymap and console font, set plymouth theme and scale factor. Checks and lint.
RUN set -euxo pipefail; \
    printf 'KEYMAP="fr-mac"\nFONT="latarcyrheb-sun32"\n' > /etc/vconsole.conf; \
    mkdir -p /etc/plymouth /var/roothome; \
    printf '[Daemon]\nTheme=spinner\nDeviceScale=1\n' > /etc/plymouth/plymouthd.conf; \
    rm -f /usr/lib64/plymouth/label-freetype.so /usr/lib64/plymouth/label-pango.so; \
    KVER="$(ls /usr/lib/modules | grep fairydust)"; \
    IMG="/usr/lib/modules/${KVER}/initramfs.img"; \
    dracut --no-hostonly --add ostree --add crypt --add plymouth \
        --install /etc/vconsole.conf --reproducible --zstd -v \
        --force "$IMG" "$KVER"; \
    chmod 0600 "$IMG"; \
    # verify the finished initramfs
    lsinitrd "$IMG" > /tmp/initrd.list; \
    for p in etc/vconsole.conf fr-mac latarcyrheb-sun32 crypt etc/plymouth/plymouthd.conf; do \
        grep -q "$p" /tmp/initrd.list || { echo "missing in initramfs: $p" >&2; exit 1; }; \
    done; \
    rm -rf /tmp/initrd.list /boot/* /var/roothome /var/cache/* /var/log/* /tmp/*; \
    bootc container lint
