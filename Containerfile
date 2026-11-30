# Containerfile
# Build on top of https://github.com/fedora-asahi-remix-atomic-desktops/images
FROM quay.io/fedora-asahi-remix-atomic-desktops/silverblue:44

# Enable COPR repos.
# Fairydust kernel
RUN dnf copr enable -y lacamar/fairydust-kernel
RUN dnf copr enable -y slp/steam-arm64
RUN dnf copr enable -y ycollet/audinux

# Install fairydust kernel,steam-arm64 and other stuff.
RUN dnf install -y \
    --from-repo='copr:copr.fedorainfracloud.org:lacamar:fairydust-kernel' \
    kernel-16k \
    kernel-16k-core \
    kernel-16k-modules \
    kernel-16k-modules-core \
    kernel-16k-modules-extra
RUN dnf install -y steam-arm64

# Remove the default non-fairydust kernel.
RUN OLD_KERNEL=$(rpm -q --qf '%{VERSION}-%{RELEASE}\n' kernel-16k | grep -v fairydust | head -n1) && \
    dnf remove -y \
      --allow-vendor-change \
      kernel-16k-${OLD_KERNEL} \
      kernel-16k-core-${OLD_KERNEL} \
      kernel-16k-modules-${OLD_KERNEL} \
      kernel-16k-modules-extra-${OLD_KERNEL} && \
    rm -rf "/usr/lib/modules/${OLD_KERNEL}.aarch64+16k"

# Generate initramfs.img right next to vmlinuz in /usr/lib/modules/<kver>/
RUN set -xeuo pipefail && \
    mkdir -p /var/roothome && \
    KVER=$(ls /usr/lib/modules | grep fairydust) && \
    dracut --no-hostonly --add ostree --reproducible --zstd -v \
      --force "/usr/lib/modules/${KVER}/initramfs.img" "${KVER}" && \
    chmod 0600 "/usr/lib/modules/${KVER}/initramfs.img" && \
    rm -rf /boot/* /var/roothome

# Clean up repos and verify layout with bootc
RUN rm -f /etc/yum.repos.d/_copr:*.repo && \
    dnf clean all && \
    bootc container lint
