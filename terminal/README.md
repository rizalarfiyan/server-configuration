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

## Upload and download

File transfer uses ttyd's built-in trzsz support over the existing authenticated
WebSocket and SSH session. Files are read/written as the VPS's `ubuntu` user,
in the shell's current directory. No extra HTTP route, port, or Traefik change
is needed. The custom font page remains unchanged.

Install the VPS commands from the dotfiles repository once:

```sh
cd ~/dotfiles
./manage.sh install-transfers
source ~/.config/zsh/functions.zsh
```

After applying the Compose update, reload ttyd in desktop Chrome or Edge over
HTTPS. This version of trzsz requires the browser's File System Access API;
Firefox and Safari do not support its file picker.

```sh
upload                       # choose local files; save in the current VPS directory
upload ~/Downloads           # choose local files; save in this VPS directory
upload -d                    # choose a local directory to upload
download ./report.pdf        # choose a local directory and save this VPS file
download ./one.txt ./two.txt # download multiple files
download -d ./project        # download a directory recursively
```

You can also drop local files onto the terminal while the shell is idle; ttyd
starts `trz` automatically in the current directory. The underlying commands
`trz` and `tsz` work directly, including inside tmux. Use `--help` for options;
files with the same name are renamed by default (`-y` explicitly overwrites).
Keep the tab open during transfers. If interrupted, press Ctrl-C and retry.

For a configuration-only update with the existing image:

```sh
docker compose config --quiet
docker compose up -d --no-deps terminal
```

Recreating the container disconnects active browser shells. Reopen the page
afterward; tmux sessions on the VPS remain available.

When upgrading ttyd, update `TTYD_IMAGE` in the Dockerfile and rebuild. The build
fails if the upstream HTML bundle layout changes. To upgrade Nerd Fonts, update
both download URLs and the font checksum together, then rebuild and check icons.
