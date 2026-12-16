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
