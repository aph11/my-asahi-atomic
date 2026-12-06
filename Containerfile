# Containerfilebat
# Build on top of https://github.com/fedora-asahi-remix-atomic-desktops/images
ARG FEDORA_VERSION=45
FROM ghcr.io/aph11/fedora-asahi-remix-silverblue:${FEDORA_VERSION}
# FROM quay.io/fedora-asahi-remix-atomic-desktops/silverblue:${FEDORA_VERSION}

# Install Steam and other apps, replace default kernel by Fairydust.
RUN set -eux; \
    dnf group install -y --setopt=install_weak_deps=False development-tools; \
    dnf remove -y --no-autoremove firefox firefox-langpacks; \
    dnf install -y --setopt=install_weak_deps=False \
        distrobox vim procps-ng curl file eza bat steam Carla ardour9; \
    dnf copr enable -y ycollet/audinux; \
    dnf install -y --from-repo='copr:copr.fedorainfracloud.org:ycollet:audinux' BespokeSynth-weekly cardinal; \
    dnf copr enable -y lacamar/fairydust-kernel; \
    dnf install -y \
        --from-repo='copr:copr.fedorainfracloud.org:lacamar:fairydust-kernel' \
        kernel-16k kernel-16k-core kernel-16k-modules \
        kernel-16k-modules-core kernel-16k-modules-extra; \
    # remove every non-fairydust kernel package that is left.
    old="$(rpm -qa 'kernel-16k*' | grep -v fairydust || true)"; \
    [ -z "$old" ] || dnf remove -y --allow-vendor-change $old; \
    for d in /usr/lib/modules/*; do \
        case "$d" in *fairydust*) ;; *) ls -la "$d"; rm -rf "$d" ;; esac; \
    done; \
    test "$(ls /usr/lib/modules | wc -l)" = 1; \
    # remove COPR repo files and caches.
    rm -f /etc/yum.repos.d/_copr:*.repo; \
    dnf clean all; \
    rm -rf /var/cache/* /var/log/* /tmp/*

# Set default keymap and font for the console and LUKS prompt
RUN echo 'KEYMAP="fr-mac"' > /etc/vconsole.conf && \
    echo 'FONT="latarcyrheb-sun32"' >> /etc/vconsole.conf

# Initramfs and lint.
RUN set -xeuo pipefail; \
    mkdir -p /var/roothome; \
    rm -f /usr/lib64/plymouth/label-freetype.so /usr/lib64/plymouth/label-pango.so; \
    KVER="$(ls /usr/lib/modules | grep fairydust)"; \
    dracut --no-hostonly --add ostree --reproducible --zstd -v \
        --force "/usr/lib/modules/${KVER}/initramfs.img" "${KVER}"; \
    chmod 0600 "/usr/lib/modules/${KVER}/initramfs.img"; \
    rm -rf /boot/* /var/roothome /var/cache/* /var/log/* /tmp/*; \
    bootc container lint
