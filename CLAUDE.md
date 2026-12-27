# Dotfiles notes

## Updating `packages/more-of-dots.nix`

Bump `version`, then get the new hash (SRI) with:

```sh
nix-prefetch-url https://github.com/aexer0e/more-of-dots/releases/download/v<version>/More.of.Dots_<version>_amd64.AppImage | xargs nix hash to-sri --type sha256
```

(`nix hash convert --hash-algo sha256 --to sri <hash>` is the non-deprecated form of the second step.)

The jailed wrapper lives in `flake.nix` (`packages.more-of-dots`), not in the package file, so a version bump only touches `packages/more-of-dots.nix`.

## Updating `packages/vodka.nix`

The GitHub repo is offline, so the package uses the prebuilt `vodka-linux-x86_64.tar.gz` from AlphaJack's backup (its release notes list upstream's `SHA256SUMS.txt`; check the download against them). On a bump, set `version` and update the hash (unpacked):

```sh
nix-prefetch-url --unpack https://git.gtahub.st/AlphaJack/vodka_backup/releases/download/v<version>/vodka-linux-x86_64.tar.gz | xargs nix hash convert --hash-algo sha256 --to sri
```

The jailed wrapper lives in `flake.nix` (`packages.vodka`). On first run after a bump it re-copies the release into `~/.local/share/vodka/app` (the launcher needs a writable install dir).

## Updating `packages/larp-more-better.nix`

Windows-only release (the backup option if VODKA stops). Bump `version`, then update the hash (unpacked) and compare the zip against the SHA-256 in the release notes:

```sh
nix-prefetch-url --unpack https://github.com/larp-more-better/larp-more-better/releases/download/v<version>/LarpMoreBetter-<version>.zip | xargs nix hash convert --hash-algo sha256 --to sri
```

The package also fetches Microsoft's `d3dcompiler_47.dll` (the engine imports it), which needs no change on a bump. The jailed wrapper lives in `flake.nix` (`packages.larp-more-better`) and runs `larp-launcher.exe` through umu with the newest GE-Proton. Check it with `nix run .#larp-more-better -- --hardware-json` (no GUI, reads no game files). The game is bound to `G:\XboxGames\GTA6`, one of the places the launcher auto-detects: it refuses folders under a reparse point, and Proton reports the mounts behind `X:\` and `Z:\` as junctions.

## Updating `packages/nativ64.nix`

Bump `version`, then get the new hash (SRI) with:

```sh
nix-prefetch-url https://git.gtahub.st/Panzanella/linux-native/releases/download/v<version>/nativ64-linux-<version>-x86_64.AppImage | xargs nix hash convert --hash-algo sha256 --to sri
```

The jailed wrapper lives in `flake.nix` (`packages.nativ64`). Check it with `nix run .#nativ64 -- --self-check` (reads no game files).

## Updating `packages/darner.nix`

Releases are a single Windows `darner.exe`, and the release notes give its sha256. Bump `version`, then set the hash from the notes (and check it against the download, which fetchurl does):

```sh
nix hash convert --hash-algo sha256 --to sri <sha256 from the release notes>
```

Darner only runs one game build (`BUILD` in `apps/darner/src/native.rs`, the BLAKE3 of `game_scarlett_master.exe`). The jailed wrapper lives in `flake.nix` (`packages.darner`) and runs `darner.exe` through umu with the newest GE-Proton. It copies the exe to `~/.local/share/darner/app`, where Darner writes `native/`. Check it with `nix run .#darner -- config` (reads no game files). After a bump, `nix run .#darner -- --prepare` makes `render.pack` and compiles the pipelines, then stops the jail when the game starts. It needs an X display (over SSH, use a private `Xvfb :99` and `DISPLAY=:99`). The DLSS/FSR files must already be fetched (`nix run .#darner-online -- get-dlss`): otherwise Darner asks in a Yes/No box, which nobody sees under Xvfb.

## Updating `packages/epic-games-launcher.nix`

The public download URL is unversioned; it redirects to a versioned build URL, which is what the package pins. Find the current one with:

```sh
curl -sI https://launcher-public-service-prod06.ol.epicgames.com/launcher/api/installer/download/EpicGamesLauncher-x86_64.AppImage | grep -i ^location
```

It looks like `.../Builds/EGLv2/<version>%2B<build>/Linux/EpicGamesLauncher-x86_64.AppImage`. Set `version` and `build` from it, then get the hash with:

```sh
nix-prefetch-url '<that url>' | xargs nix hash convert --hash-algo sha256 --to sri
```

## Updating `packages/vodka-coop.nix`

4PlayersCoop's `vodka-coop.exe` is a patched VODKA build. Its release targets VODKA v0.7.3, so the package builds the host itself instead: `packages/vodka-coop-host.nix` cross-compiles VODKA's source (AlphaJack's backup) for `x86_64-pc-windows-msvc` with `packages/vodka-coop-host.patch` (vyksav/4PlayersCoop PR 17's patch, rebased onto v0.9.2), and the result replaces the release's exe. `runtime/` (ScriptHook VI, plugin) still comes from the release zip, and `shader-replace/` and `linux/` from the matching VODKA `vodka-win64.zip` (not from the build: nixpkgs' dxc builds different shader blobs). The build uses Rust's official dist tarballs (the version in the source's `rust-toolchain.toml`) and nixpkgs' `windows.sdk`, which needs `microsoftVisualStudioLicenseAccepted` (set in `flake.nix`).

On a 4PlayersCoop bump, set `version` and update its hash, check whether `runtime/` or the host patch changed upstream, and if a release targets VODKA 0.9.x again, consider dropping the source build:

```sh
nix-prefetch-url --unpack https://github.com/vyksav/4PlayersCoop/releases/download/v<version>/4PlayersCoop-v<version>-Windows-x64.zip | xargs nix hash convert --hash-algo sha256 --to sri
```

On a VODKA bump, set `vodkaVersion` and the host's `version`, rebase the patch (`git apply --reject` on the new source, port the rejects, regenerate it, keep its header), then update the zip, source and vendor hashes (the source and vendor ones from the build's hash-mismatch errors):

```sh
nix-prefetch-url --unpack https://git.gtahub.st/AlphaJack/vodka_backup/releases/download/v<vodkaVersion>/vodka-win64.zip | xargs nix hash convert --hash-algo sha256 --to sri
```

The co-op unit tests (`gameinput::`, `first_person_fov::`) only build for Windows: build them with `cargo test --no-run` for the Windows target (as the host derivation builds) and run them under Wine inside a jail.nix sandbox, never bare. `mnk::tests::menu_child_mouse_activate_only_absorbs_when_parent_is_foreground` fails under Wine even without the patch.

`packages/vodka-coop-play.sh` ports the zip's `scripts/launch-coop.ps1`; diff that script against the previous release and carry over changes (env variables, arguments, game timestamp). The jailed wrapper lives in `flake.nix` (`packages.vodka-coop`). Check it with `nix run .#vodka-coop -- --check` (starts no game).

## `packages/streamline.nix`

Pins NVIDIA Streamline to 2.12 because vkd3d-proton breaks with later versions. The `vodka` and `vodka-coop` jails mount it and set `LARP_STREAMLINE_DIR` to it, which overrides the newer Streamline the VODKA launcher downloads into `~/.local/share/vodka/app/streamline`. The launcher only passes the override on while that folder exists, so keep its Streamline runtime installed. Hash for a different version:

```sh
nix-prefetch-url --unpack https://github.com/NVIDIA-RTX/Streamline/releases/download/v<version>/streamline-sdk-v<version>.zip | xargs nix hash convert --hash-algo sha256 --to sri
```
