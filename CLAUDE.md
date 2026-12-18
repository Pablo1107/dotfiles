# Dotfiles notes

## Updating `packages/more-of-dots.nix`

Bump `version`, then get the new hash (SRI) with:

```sh
nix-prefetch-url https://github.com/aexer0e/more-of-dots/releases/download/v<version>/More.of.Dots_<version>_amd64.AppImage | xargs nix hash to-sri --type sha256
```

(`nix hash convert --hash-algo sha256 --to sri <hash>` is the non-deprecated form of the second step.)

The jailed wrapper lives in `flake.nix` (`packages.more-of-dots`), not in the package file, so a version bump only touches `packages/more-of-dots.nix`.

## Updating `packages/vodka.nix`

Upstream stopped shipping `vodka-linux-x86_64.tar.gz` after v0.7.3, so the native launcher is built from the tagged source and combined with the runtime from `vodka-win64.zip`. On a bump:

1. Bump `version`.
2. Update `src.hash` and `runtime.hash` (both unpacked):

   ```sh
   nix-prefetch-url --unpack https://github.com/skuza-oss/vodka/archive/refs/tags/v<version>.tar.gz | xargs nix hash convert --hash-algo sha256 --to sri
   nix-prefetch-url --unpack https://github.com/skuza-oss/vodka/releases/download/v<version>/vodka-win64.zip | xargs nix hash convert --hash-algo sha256 --to sri
   ```

3. Set `buildId` to the stamp in the release's `vodka.exe` (`grep -aoE 'VODKA-BUILD-ID:[^;]*' vodka.exe`) and `sourceCommit` to the tag's commit, so the launcher pairs with that runtime.
4. Set `cargoHash` and `pnpmDeps.hash` to `lib.fakeHash`, then copy each `got:` hash from `nix build .#vodka` back into the file.

The jailed wrapper lives in `flake.nix` (`packages.vodka`). On first run after a bump it re-copies the release into `~/.local/share/vodka/app` (the launcher needs a writable install dir).

## Updating `packages/nativ64.nix`

Bump `version`, then get the new hash (SRI) with:

```sh
nix-prefetch-url https://git.gtahub.st/Panzanella/linux-native/releases/download/v<version>/nativ64-linux-<version>-x86_64.AppImage | xargs nix hash convert --hash-algo sha256 --to sri
```

The jailed wrapper lives in `flake.nix` (`packages.nativ64`). Check it with `nix run .#nativ64 -- --self-check` (reads no game files).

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

4PlayersCoop's `vodka-coop.exe` is a patched VODKA build, so it is paired with the VODKA release it targets (`upstream.vodka` in the zip's `PROVENANCE.json`), not with `packages/vodka.nix`. On a bump, set `version` and, if the target changed, `vodkaVersion`, then update both hashes (unpacked):

```sh
nix-prefetch-url --unpack https://github.com/vyksav/4PlayersCoop/releases/download/v<version>/4PlayersCoop-v<version>-Windows-x64.zip | xargs nix hash convert --hash-algo sha256 --to sri
nix-prefetch-url --unpack https://github.com/skuza-oss/vodka/releases/download/v<vodkaVersion>/vodka-win64.zip | xargs nix hash convert --hash-algo sha256 --to sri
```

`packages/vodka-coop-play.sh` ports the zip's `scripts/launch-coop.ps1`; diff that script against the previous release and carry over changes (env variables, arguments, game timestamp). The jailed wrapper lives in `flake.nix` (`packages.vodka-coop`). Check it with `nix run .#vodka-coop -- --check` (starts no game).

## `packages/streamline.nix`

Pins NVIDIA Streamline to 2.12 because vkd3d-proton breaks with later versions. The `vodka` and `vodka-coop` jails mount it and set `LARP_STREAMLINE_DIR` to it, which overrides the newer Streamline the VODKA launcher downloads into `~/.local/share/vodka/app/streamline`. The launcher only passes the override on while that folder exists, so keep its Streamline runtime installed. Hash for a different version:

```sh
nix-prefetch-url --unpack https://github.com/NVIDIA-RTX/Streamline/releases/download/v<version>/streamline-sdk-v<version>.zip | xargs nix hash convert --hash-algo sha256 --to sri
```
