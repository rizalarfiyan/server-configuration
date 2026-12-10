# Browser terminal

The image embeds Symbols Nerd Font Mono v3.4.0 in a custom ttyd page. Text
uses the browser's installed monospace fonts; Nerd Font symbols use the embedded
fallback. No browser CDN access or local Nerd Font installation is required.
The client waits for the font before initializing xterm.

The build fetches the stock page from the same pinned ttyd image used at runtime,
then injects the font. Font downloads use an immutable Git commit and a checked
SHA-256 digest. The font license is included in the image. Build dependencies
stay in a separate stage, and the Docker build context excludes SSH keys and
environment files.

Build and apply the update:

```sh
docker compose config --quiet
docker compose build --pull terminal
docker compose up -d --no-deps terminal
```

Reload the browser after deployment. To check icons, run this in the terminal:

```sh
printf '\ue0b0 \uf120 \uf07c \U000f0209\n'
```

Keep this terminal behind the existing Traefik/Authelia authentication. The
container connects through the read-only SSH configuration mount.

When upgrading ttyd, update `TTYD_IMAGE` in the Dockerfile and rebuild. The build
fails if the upstream HTML bundle layout changes. To upgrade Nerd Fonts, update
both download URLs and the font checksum together, then rebuild and check icons.
