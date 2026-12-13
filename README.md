# my-asahi-atomic
Personal Fedora Asahi Linux Atomic image built on top of https://github.com/fedora-asahi-remix-atomic-desktops/images

Github Actions build the image weekly or if a kernel update is detected.

Do not use without reading the `Containerfile`, it uses `fr-mac` keymap by default.

Also pre-installs `Steam`, `Fairydust` kernel and packages for `Homebrew`.

Currently daily driving this on a MacBook Air M1 with LUKS-encrypted disk (hence the default keymap).
