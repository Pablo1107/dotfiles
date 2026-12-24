# NixOS VM integration tests for host "features" in personal dotfiles

Method note: repos were shallow-cloned on 2026-12-23 (commit dates noted) and grepped for `runNixOSTest|nixosTest|makeTest|runTest|testScript|enableOCR`. nixpkgs was sparse-cloned from master (2026-12-23, `.version` 26.11). GitHub code search hit the API rate limit after one query, so the GitHub-wide survey is partial (see Gaps).

## Which personal configs ship VM tests, and what do they test?

### Takeaway
Few of the well-known personal configs run real VM tests. Most "check" only that each host builds. The ones that do run VM tests (ryan4yin, oddlama, Fynnwind/nixos-homelab) test one module or service per test, not the whole host. Only ryan4yin and LorenzBischof's nixos-agent-test-vm boot a whole `nixosConfigurations.<host>` module list inside `runNixOSTest`. None of the surveyed personal repos has a graphical (compositor/waybar) or audio VM test.

### Cited Findings
**Repos with real VM tests**
- **ryan4yin/nix-config** (2026-12-21) has a `tests/` dir with `security-auditd.nix`, `security-exporters.nix` and `security-preservation-etc.nix`, wired into flake `checks` in `outputs/default.nix`. Each test imports a single repo module (for example `../modules/nixos/base/auditd.nix`) plus `agenix.nixosModules.default`, then checks with `auditctl -l` and `ausearch` over SSH. — [tests/security-auditd.nix](https://github.com/ryan4yin/nix-config/blob/main/tests/security-auditd.nix)
- ryan4yin also has a **whole-host** test, `outputs/x86_64-linux/nixos-tests/idols-ruby.nix`. It uses `pkgs.testers.runNixOSTest { node = { inherit pkgs; specialArgs = genSpecialArgs system; pkgsReadOnly = false; }; nodes.ruby.imports = nixos-modules; testScript = ''ruby.wait_for_unit("network-online.target"); ruby.succeed("curl https://baidu.com")''; }`. It imports the host's full module list and builds `pkgs` with `config.allowUnfree = true`. Note that the `curl` to the internet cannot work in the sandboxed VM, so the test looks aspirational or unmaintained. — [idols-ruby.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/x86_64-linux/nixos-tests/idols-ruby.nix)
- **oddlama/nix-config** (2026-12-21) has `modules/tests/antirion.nix` and `modules/tests/baalda.nix` (per-module service tests). It also has a **host-scoped** test, `hosts/sire/tests/antirion.nix` ("sire-ai-gateway"). That test takes `gatewaySettings` (the host's evaluated settings) and builds a two-node network: a `gateway` node running the service, and a `proxy` node running `services.nginx` with the repo's shared `antirion-proxy.nix` routes. The test script then curls through nginx and checks that direct access to ports fails. Its header comment: "Uses sire's evaluated settings and the shared nginx routes, including the admin plane as routed on ward-web-proxy." — [hosts/sire/tests/antirion.nix](https://github.com/oddlama/nix-config/blob/main/hosts/sire/tests/antirion.nix), [modules/tests/antirion.nix](https://github.com/oddlama/nix-config/blob/main/modules/tests/antirion.nix)
- **Fynnwind/nixos-homelab** (2026-11-30) is the closest match to the target server. It describes a three-layer pyramid: "L1 static, L2 eval suites (`tests/eval/`), L3 NixOS VM tests (`tests/`): real systemd, Postgres, Caddy and the services in VMs". The VM tests are `alerts, backup, caddy-tailnet, forgejo, identity, immich, ingress, matrix, nextcloud, notes, tasktrove`. — [README](https://github.com/Fynnwind/nixos-homelab)
  - `tests/immich.nix` checks that Immich answers through Caddy with Pocket ID OIDC login, that an uploaded image is processed by the ML service with build-time models (thumbnail, CLIP search, faces, OCR), that containers reach loopback only, and that the backup restores a DB dump. It sets `virtualisation = { memorySize = 3584; cores = 2; diskSize = 12288; }`. It uses an image generated at build time (ImageMagick gradient with the text "HOMELAB") and a test CA generated at build time, installed as the minica ACME placeholder so HTTPS works offline. — [tests/immich.nix](https://github.com/Fynnwind/nixos-homelab/blob/main/tests/immich.nix)
  - Its flake exposes `lib.checks { src, nixosConfigurations, homeConfigurations }` for downstream host flakes. That path sets `withVmTests = false` and comments "VM tests stay here", so VM tests run in the module repo, while host flakes get eval checks only. — [flake.nix](https://github.com/Fynnwind/nixos-homelab/blob/main/flake.nix)
- **LorenzBischof/nixos-agent-test-vm** (2026-09-25) has `mkAgentVm`, which "wraps pkgs.testers.runNixOSTest, importing your nixosConfiguration's modules so the VM boots the real system". It is built for interactive or agent-driven use over a Unix socket, not for pass/fail CI. — [repo](https://github.com/LorenzBischof/nixos-agent-test-vm)

**Repos with no VM tests (build or eval checks only)**
- **Mic92/dotfiles** (2026-12-23): `checks/flake-module.nix` builds `self.nixosConfigurations.${name}.config.system.build.toplevel` for each machine, plus packages, `pkg.tests`, devShells and HM activation scripts. It contains no `runNixOSTest` or `testScript`. — [checks/flake-module.nix](https://github.com/Mic92/dotfiles/blob/main/checks/flake-module.nix)
- **nix-community/srvos** `dev/checks.nix`: a single `makeTest` that imports `self.nixosModules.server` and only runs `machine.wait_for_unit("sshd.service")  # TODO: what else to test for?`. The other checks are toplevel builds of `test-configurations.nix`. It still uses the legacy `import "${pkgs.path}/nixos/lib/testing-python.nix"` / `makeTest` API. — [dev/checks.nix](https://github.com/nix-community/srvos/blob/main/dev/checks.nix)
- **EmergentMind/nix-config** (`checks/`: a pre-commit / unwanted-builtins script), **NobbZ/nixos-config** (`checks/`: alejandra and statix), **Misterio77/nix-config** and **fufexan/dotfiles**: grep found no `runNixOSTest`, `nixosTest`, `makeTest` or `testScript`. — [EmergentMind](https://github.com/EmergentMind/nix-config), [NobbZ](https://github.com/NobbZ/nixos-config), [Misterio77](https://github.com/Misterio77/nix-config), [fufexan](https://github.com/fufexan/dotfiles)
- **sodiboo/niri-flake** (2026-08-04): `checks` build NixOS toplevels with `programs.niri.enable` (stable and unstable) and validate an empty settings config via `validated-config-for`, which runs niri's config validation. It has no VM test. — [flake.nix](https://github.com/sodiboo/niri-flake/blob/main/flake.nix)

**Other examples from the GitHub code search (only the first query succeeded)**
- Projects using `runNixOSTest`: `feel-co/hjem internal/checks.nix`, `snugnug/hjem-rum` (docs/TESTING.md), `NotAShelf/nvf flake/checks.nix`, `nix-community/impermanence flake.nix`, `pinpox/lollypops checks/multiuser`, `xremap/nix-flake .dev/checks/x11-system.nix`, `Mic92/tribuchet`, `hercules-ci/hercules-ci-agent`. — [GitHub code search "runNixOSTest"](https://github.com/search?q=runNixOSTest&type=code)

### Inferences
- The realistic pattern for the target server (immich, vaultwarden, reverse proxy, syncthing, samba, gatus) is Fynnwind's or oddlama's: one test per module or feature, importing the repo's own module plus a stub proxy, with secrets generated at build time. Booting the whole host is rare and, where tried (ryan4yin `idols-ruby`), shallow.
- For the desktop side, the most common practice in personal repos is build/eval checks (toplevel and HM activation builds, `niri validate`). That catches config regressions cheaply without a VM.

### Gaps
- GitHub-wide code search was rate-limited (HTTP 403) after one query, so searches for `runNixOSTest nixosConfigurations`, `enableOCR niri`, `runNixOSTest agenix/sops/pipewire/yabridge` returned nothing usable. The absence of personal repos with niri, waybar or audio VM tests is not proven.
- I could not fetch the NotAShelf blog post "NixOS Testing Framework I: On VM Tests" (HTTP 403). — https://notashelf.dev/posts/nixos-testing-i

## How do they handle secrets (agenix/sops) and hardware-specific config in tests?

### Takeaway
Three approaches appear:
1. Run the real agenix module with a throwaway age or SSH key generated at build time, and point `age.identityPaths` and `age.secrets.*.file` at it (ryan4yin, oddlama).
2. Skip agenix and pass `pkgs.writeText` fixtures into the module's `*File` options (Fynnwind).
3. Reuse `nixosConfig._module.args.modules` and override with `lib.mkForce` (agent-test-vm).

Hardware config is avoided by importing only feature modules, or overridden because the test framework's `qemu-vm.nix` replaces fileSystems and boot.

### Cited Findings
- ryan4yin generates the key and secret at build time: `testSecrets = pkgs.runCommand "auditd-test-secrets" { nativeBuildInputs = [ pkgs.age ]; } '' age-keygen -o $out/key.txt; echo not-a-real-secret | age -r "$(age-keygen -y $out/key.txt)" -o $out/secret.age ''`, then sets `age.identityPaths = [ "${testSecrets}/key.txt" ]; age.secrets.test-secret.file = "${testSecrets}/secret.age";`. — [tests/security-auditd.nix](https://github.com/ryan4yin/nix-config/blob/main/tests/security-auditd.nix)
- oddlama (agenix plus agenix-rekey) creates an ed25519 host key with `ssh-keygen` and encrypts fixtures with `rage -R host-key.pub`. It sets `age.identityPaths = [ "${fixtures}/host-key" ]` and `age.rekey.extraEncryptionPubkeys = [ dummyRecipient ]`, and per secret uses `generator = lib.mkForce null; file = "${fixtures}/bootstrap.age";`. Its comment: "Exercise real agenix activation and root-only files. Bypass generation and rekeying only for these test fixtures; never touch the repo's real secrets." It also uses `prunedSettings = genAttrs [...] (_: mkForce {})` to strip host-specific settings. — [modules/tests/antirion.nix](https://github.com/oddlama/nix-config/blob/main/modules/tests/antirion.nix)
- oddlama's host test overrides host-specific networking: `admin.listen = "0.0.0.0:8081"; # sire binds its proxy-home WireGuard address, which this VM lacks.` — [hosts/sire/tests/antirion.nix](https://github.com/oddlama/nix-config/blob/main/hosts/sire/tests/antirion.nix)
- Fynnwind uses no agenix in VM tests. Its comment is "Test values inline (no agenix in VM tests)", for example `environmentFile = pkgs.writeText "pocket-id.env" "ENCRYPTION_KEY=vm-test-..."` and `passphraseFile = pkgs.writeText "borg-passphrase" "vm-test-passphrase"`. ACME (DNS-01 via deSEC) is neutralized by pre-seeding `/var/lib/acme/.minica` with a CA built at build time and adding it to `security.pki.certificateFiles`. A local `egress-target` service stands in for the internet. — [tests/immich.nix](https://github.com/Fynnwind/nixos-homelab/blob/main/tests/immich.nix)
- The whole-host reuse pattern (nixos-agent-test-vm) is `node.specialArgs = nixosConfig._module.specialArgs; nodes.vm.imports = nixosConfig._module.args.modules ++ [ { console.keyMap = lib.mkForce "us"; system.switch.enable = lib.mkForce true; virtualisation = { memorySize = 4096; cores = 4; graphics = true; mountHostNixStore = lib.mkForce true; useNixStoreImage = lib.mkForce false; qemu.options = [ "-vga none" "-device virtio-gpu-pci" "-display gtk,gl=off" ]; }; } extraConfig ];` with `node.pkgs = pkgs; node.pkgsReadOnly = false;` and `globalTimeout = 7 * 24 * 60 * 60`. — [flake.nix](https://github.com/LorenzBischof/nixos-agent-test-vm/blob/main/flake.nix)
- The same `imports = self.nixosConfigurations.${NAME}._module.args.modules` idiom is recommended in the Discourse thread "nixosTest with flake configurations", together with using runNixOSTest. — [Discourse](https://discourse.nixos.org/t/nixostest-with-flake-configurations/11542)
- ryan4yin's whole-host test passes `specialArgs = genSpecialArgs system` and `pkgsReadOnly = false`. This is needed when host modules set `nixpkgs.config` or overlays, because runNixOSTest makes `nixpkgs.*` read-only by default. — [idols-ruby.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/x86_64-linux/nixos-tests/idols-ruby.nix); [nixpkgs manual: "pkgs.* are read only by default. You can opt out with `node.pkgsReadOnly = false;`"](https://github.com/NixOS/nixpkgs/blob/master/nixos/doc/manual/development/writing-nixos-tests.section.md)

### Inferences
- For this repo: generate an age key with `runCommand` and add an override module that points every `age.secrets.<n>.file` at fixtures. This exercises the real agenix activation and file ownership. A stub module that sets the secret paths directly to `writeText` files is cheaper but skips agenix ordering bugs.
- When reusing a whole host, `hardware-configuration.nix` fileSystems and boot settings are generally overridden by the test framework's qemu-vm module. Problem areas are host networking (static IPs, WireGuard, bridges), GPU or NVIDIA settings, and secrets. These need `mkForce` overrides or exclusion via a module-list filter.

### Gaps
- I did not find a personal repo that uses sops-nix in a VM test. home-manager's own `tests/integration/standalone/rclone/sops-nix.nix` and `rclone/agenix.nix` show both secret tools working inside HM VM tests, but I did not inspect their key handling. — [home-manager tests/integration/standalone/rclone](https://github.com/nix-community/home-manager/tree/master/tests/integration/standalone/rclone)

## Which nixpkgs nixos/tests can serve as templates (desktop, compositors, wine, pipewire, server services)?

### Takeaway
nixpkgs master (26.11) has **no niri, hyprland, waybar or dedicated pipewire VM test**. There are NixOS modules for niri, hyprland and waybar under `nixos/modules/programs/wayland/`, but no tests. The best templates are:
- Wayland compositors: `sway.nix` (IPC-based window waits, pixman renderer, virtio-gpu), `miriway.nix`, `cage.nix`, `cagebreak.nix`, `phrog.nix`, `xfce-wayland.nix`
- Wine: `wine.nix`
- Pipewire: `gpu-screen-recorder.nix` (pipewire plus OCR)
- Server side: dedicated tests exist for immich, vaultwarden, syncthing, samba, gatus and caddy

### Cited Findings
- `nixos/tests/sway.nix` (`runTest ./sway.nix`):
  - Autologin with `services.getty.autologinUser = "alice"`, starting sway from `programs.bash.loginShellInit` on tty1.
  - `"WLR_RENDERER" = "pixman"` with the comment "We currently have to use the Pixman software renderer since the GLES2 renderer doesn't work inside the VM".
  - `virtualisation.qemu.options = [ "-vga none -device virtio-gpu-pci" ]` ("Need to switch to a different GPU driver than the default one (-vga std) so that Sway can launch").
  - A foot.ini with a large font and black-on-white colors "To help with OCR".
  - A Python `wait_for_window(pattern)` that walks `swaymsg -t get_tree` instead of OCR, plus `machine.send_key("alt-ret")` and `machine.screenshot(...)`.
  - [sway.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/sway.nix)
- Tests that set `enableOCR` on Wayland or graphical sessions include `miriway.nix`, `cage.nix`, `cagebreak.nix`, `phrog.nix`, `cinnamon-wayland.nix` and `xfce-wayland.nix`. In total 67 test files use `wait_for_window`/`wait_for_text` and 125 use `screenshot(`. — [nixpkgs nixos/tests](https://github.com/NixOS/nixpkgs/tree/master/nixos/tests)
- `nixos/tests/wine.nix` builds tests for each package set and variant (`base full minimal staging unstable wayland ...`). Each runs a mingw-cross `hello.exe` with `wine ${exe}` and asserts `'Hello, world!'`, and for `full` checks that the Wine Gecko warning is absent. It runs headless with `virtualisation.diskSize = 800`. — [wine.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/wine.nix)
- `nixos/tests/gpu-screen-recorder.nix` sets `enableOCR = true`, imports `./common/x11.nix`, and sets `services.pipewire = { enable = true; pulse.enable = true; }`. It then runs `machine.wait_for_unit("pipewire-pulse.socket", "${user.name}")`, checks that `--list-audio-devices` output matches `'^default_output|'`, and uses `machine.wait_for_text("Recording has started")`. Comment: "Actual recording is not tested, gsr refuses to run on llvmpipe". — [gpu-screen-recorder.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/gpu-screen-recorder.nix)
- Audio-app templates that use pulseaudio (with pipewire disabled) and OCR: `pt2-clone.nix`, `ft2-clone.nix`, `sfxr-qt.nix`. For example `pt2-clone.nix` uses `machine.wait_for_window(r"ProTracker"); machine.wait_for_text("LENGTH")` with the comment "One of the few words that actually get recognized". Tests that reference a QEMU audio device or a dummy sound card: `sfxr-qt, pt2-clone, mpd, slimserver, domination, ft2-clone`. — [pt2-clone.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/pt2-clone.nix)
- Server templates registered in `all-tests.nix`:
  - `immich = runTest ./web-apps/immich.nix` (plus immich-public-proxy, immich-kiosk, immichframe, immich-vectorchord-reindex)
  - `vaultwarden = discoverTests (import ./vaultwarden.nix)`
  - `syncthing*` (`./syncthing/main.nix`, folders, guiPasswordFile, init, relay, ...)
  - `samba`, `samba-wsdd`, `gatus`, `caddy`, `nginx`
  - `firejail` (sandbox, a possible model for bubblewrap jails; no bubblewrap test exists)
  - [all-tests.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/all-tests.nix)
- The test driver API (`nixos/lib/test-driver/src/test_driver/machine/__init__.py`) defines `wait_for_window`, `send_key`, `screenshot`, `get_screen_text_variants`, `get_screen_text`, `wait_for_text`, `wait_until_tty_matches`, `wait_for_console_text` and `wait_for_x`. `enableOCR` is a test-level option in `nixos/lib/testing/driver.nix` (default false). — [driver.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/lib/testing/driver.nix)
- A recent driver fix, "nixos/test-driver: stop OCR after matching text" (PR #543115), says: "wait_for_text() currently waits for every OCR variant before checking whether any matches. A slow processed variant can therefore block a test even when raw OCR already found the text." — [PR #543115](https://github.com/NixOS/nixpkgs/pull/543115)
- Discourse best-practice advice:
  - "wait_for_text uses OCR to detect whether text has appeared, however this can sometimes fail for smaller fonts."
  - "wait_for_window is more reliable, faster, and less resource-hungry than wait_for_text."
  - "put plenty of calls to machine.screenshot() in your test".
  - [Discourse: graphical tests best practice](https://discourse.nixos.org/t/nixos-integration-tests-with-graphical-applications-best-practice/11617)

### Inferences
- A niri test can be adapted from `sway.nix`:
  - autologin plus a loginShellInit that runs `niri --session` (or greetd)
  - virtio-gpu plus a software renderer
  - waiting on niri IPC (`niri msg -j windows`) instead of OCR
  - OCR (`wait_for_text`) only for waybar text, with a large font
  Whether niri (smithay) runs on llvmpipe or pixman in QEMU is unverified (see Gaps).
- For waybar, asserting on `systemctl --user is-active waybar` plus OCR of a known module label (clock format or custom module text) is more robust than pixel comparison.
- Wine headless tests are cheap (`wine.nix` pattern). A yabridge smoke test could run `yabridgectl sync`/`status` against a stub prefix without audio hardware. No precedent exists.

### Gaps
- No niri, hyprland or waybar VM test exists in nixpkgs master. I found no evidence of a niri VM test anywhere, apart from the stylix interactive testbed below.
- No pipewire-plus-wine/yabridge/carla/VST-host VM test was found in nixpkgs, home-manager or any personal repo searched. A web search for "nixos vm test pipewire wine yabridge carla" returned only setup docs. — [search: NixOS Wiki PipeWire](https://wiki.nixos.org/wiki/PipeWire)
- Bitwig (unfree, needs license and GPU) has no test anywhere.

## Practical limits: KVM in CI, no GPU, runtime cost, unfree packages, interactive debugging

### Takeaway
VM tests need the `kvm` system feature, which is set automatically when nodes exist and can be turned off for slow emulation. Linux GitHub runners can expose /dev/kvm via the Determinate or cachix installers. VMs have no GPU, so compositors need virtio-gpu plus a software renderer, and GPU-bound apps (gpu-screen-recorder recording, and likely Bitwig and games) cannot really run. `driverInteractive` and `interactive.sshBackdoor` are the debugging tools. nixpkgs now also supports systemd-nspawn `containers.<name>` in tests.

### Cited Findings
- KVM requirement: "the machine must have `kvm` in its system features list, or `apple-virt` in case of macOS." — [running-nixos-tests.section.md](https://github.com/NixOS/nixpkgs/blob/master/nixos/doc/manual/development/running-nixos-tests.section.md)
- `requiredFeatures.kvm` defaults to `isLinux && nodes != { }` ("Whether Linux KVM virtualization is required when running this test. Can be disabled to allow emulated execution."). `requiredFeatures.uid-range` defaults to true when containers are present ("Containers use systemd-nspawn, which requires pid 0 inside of the sandbox"). — [nixos/lib/testing/run.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/lib/testing/run.nix)
- The test framework supports `systemd-nspawn` containers alongside VMs ("A test can contain both virtual machines and containers"). Interactive container tests need root (`sudo ./result/bin/nixos-test-driver`). — [writing-nixos-tests.section.md](https://github.com/NixOS/nixpkgs/blob/master/nixos/doc/manual/development/writing-nixos-tests.section.md), [running-nixos-tests-interactively.section.md](https://github.com/NixOS/nixpkgs/blob/master/nixos/doc/manual/development/running-nixos-tests-interactively.section.md)
- nix.dev: "Running integration tests on CI requires hardware acceleration, which many CIs do not support." — [nix.dev tutorial](https://nix.dev/tutorials/nixos/integration-testing-using-virtual-machines.html)
- GitHub Actions: the Determinate Nix installer action enables KVM on Linux runners by default. The udev rule it writes is `KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"`. cachix/install-nix-action has an `enable_kvm` input. — [Determinate Systems: KVM on GitHub Actions](https://determinate.systems/posts/kvm-on-github-actions), [jnsgr.uk: NixOS VMs in GitHub Actions](https://jnsgr.uk/2024/02/nixos-vms-in-github-actions)
- Interactive debugging:
  - `nix-build . -A nixosTests.login.driverInteractive; ./result/bin/nixos-test-driver`, then `start_all()`, `test_script()`, `machine.succeed(...)`.
  - "the VMs executed may gain network & Internet access via their backdoor control interface".
  - `interactive.sshBackdoor.enable = true;` gives SSH over vsock (root, empty password).
  - [running-nixos-tests-interactively.section.md](https://github.com/NixOS/nixpkgs/blob/master/nixos/doc/manual/development/running-nixos-tests-interactively.section.md)
- No GPU: sway uses `WLR_RENDERER=pixman` because GLES2 fails in the VM. gpu-screen-recorder "refuses to run on llvmpipe", so actual recording is not tested. — [sway.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/sway.nix), [gpu-screen-recorder.nix](https://github.com/NixOS/nixpkgs/blob/master/nixos/tests/gpu-screen-recorder.nix)
- Runtime cost signals: Fynnwind's immich test sizes the VM at 3584 MB RAM, 2 cores and a 12 GB disk. The default `globalTimeout` is one hour (`60 * 60` in `driver.nix`), and nixos-agent-test-vm raises it because "The test framework's default of one hour kills the VM mid-session". — [tests/immich.nix](https://github.com/Fynnwind/nixos-homelab/blob/main/tests/immich.nix), [agent-test-vm flake.nix](https://github.com/LorenzBischof/nixos-agent-test-vm/blob/main/flake.nix)
- Unfree packages: runNixOSTest "assigns this Nixpkgs package set as the pkgs of the test and makes the nixpkgs.* options read-only". Unfree must therefore be allowed on the `pkgs` passed in (ryan4yin: `import inputs.nixpkgs { inherit system; config.allowUnfree = true; }`), or the test must opt out with `node.pkgsReadOnly = false`. — [testers.chapter.md](https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md), [idols-ruby.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/x86_64-linux/nixos-tests/idols-ruby.nix)
- API status:
  - `pkgs.testers.runNixOSTest` is a thin wrapper: `nixos.runTest { imports = [ testModule ]; hostPkgs = pkgs; node.pkgs = pkgsLinux; }`.
  - `pkgs.testers.nixosTest` still exists, built on the legacy `nixos/lib/testing-python.nix`. The docs describe it as "primarily for external use", "mostly equivalent to `import ./make-test-python.nix`".
  - Inside nixpkgs, tests are registered with `runTest ./foo.nix` in `all-tests.nix`.
  - srvos still uses `testing-python.nix`'s `makeTest`.
  - [pkgs/build-support/testers/default.nix](https://github.com/NixOS/nixpkgs/blob/master/pkgs/build-support/testers/default.nix), [testers.chapter.md](https://github.com/NixOS/nixpkgs/blob/master/doc/build-helpers/testers.chapter.md)

### Inferences
- For a laptop or desktop dev loop, `nix build .#checks.x86_64-linux.<test>.driverInteractive` plus `sshBackdoor` is the practical way to iterate on graphical tests.
- Jailed gaming launchers (bubblewrap via jail.nix) plus GPU-bound games, and Bitwig, are poor fits for VM tests. A jail's `--self-check` or `--check` mode (as in this repo's `nativ64` and `vodka-coop` wrappers) could be run headless inside a VM or even as a plain derivation check, without the game.

### Gaps
- I found no measured runtime numbers for graphical (compositor) tests, and no confirmation that niri or smithay starts under QEMU virtio-gpu without virgl.
- No information was found on whether GitHub's free Linux runners currently guarantee nested virtualization. The sources describe installer workarounds only.

## home-manager module testing: nmt, HM tests/ layout, and whether personal repos test their own HM modules

### Takeaway
home-manager has two layers:
1. **nmt** unit tests (`tests/modules/...`), which build the activation package with stubbed packages and compare generated files to expected files. These run fast and need no VM.
2. **VM integration tests** (`tests/integration/{nixos,standalone}`), which boot a VM with a user and check activation, files and user services.

Stylix additionally has interactive graphical "testbeds" (NixOS plus HM plus hyprland/gnome/kde/bspwm) for visual checks. Among the personal repos surveyed, none VM-tests its own HM modules. The closest is Mic92, which builds `homeConfigurations.*.activation-script` as a check.

### Cited Findings
- HM `tests/default.nix` fetches nmt (`https://git.sr.ht/~rycee/nmt/archive/v0.5.1.tar.gz`). It scrubs derivations so that `outPath` becomes `"@package-name@"`, which lets tests reference packages "without establishing an actual dependency on the derivation output". — [tests/default.nix](https://github.com/nix-community/home-manager/blob/master/tests/default.nix)
- HM's waybar tests (`tests/modules/programs/waybar/`: `settings-complex.nix` + `settings-complex-expected.json`, `styling.nix` + `styling-expected.css`, `systemd-with-graphical-session-target.nix` + `.service`) use `package = config.lib.test.mkStubPackage { outPath = "@waybar@"; };` and assert on the generated config. — [tests/modules/programs/waybar](https://github.com/nix-community/home-manager/tree/master/tests/modules/programs/waybar)
- HM has nmt test dirs for sway-easyfocus, swaylock, swayr, hyprlock, hyprpanel, hyprshot and waybar. No `niri` test directory exists, because niri's HM module lives in niri-flake rather than HM. — [tests/modules/programs](https://github.com/nix-community/home-manager/tree/master/tests/modules/programs)
- HM VM integration test `tests/integration/nixos/basics.nix`:
  - Imports `../../../nixos` (the HM NixOS module), defines `users.users.alice` and `home-manager.users.alice = { home.file.test.text = "testfile"; services.pueue.enable = true; }`.
  - Runs `machine.wait_for_console_text("Finished Home Manager environment for alice.")`, then checks the symlink and its contents.
  - Logs in via `wait_until_tty_matches`/`send_chars` to test the user service.
  - Defines helper `alice_cmd = su -l alice ... export XDG_RUNTIME_DIR=/run/user/$UID`.
  - [basics.nix](https://github.com/nix-community/home-manager/blob/master/tests/integration/nixos/basics.nix)
- Standalone integration tests cover `flake-basics`, `standard-basics`, `specialisation`, `kitty` (theme good/bad homes), `dconf`, `nh`, `restic`, `openlinkhub`, `mu`, and `rclone` (including `agenix.nix` and `sops-nix.nix` variants). — [tests/integration/standalone](https://github.com/nix-community/home-manager/tree/master/tests/integration/standalone)
- Stylix testbeds (`stylix/testbed/`) build `lib.nixosSystem` with `inputs.home-manager.nixosModules.home-manager` and a graphical environment chosen from `graphical-environments/{bspwm,gnome,hyprland,kde}.nix`. The Hyprland one sets `programs.hyprland.enable`, `environment.loginShellInit = start-hyprland`, and HM `wayland.windowManager.hyprland` with `exec-once` running dex autostart. These are interactive VMs for visual inspection, not `runNixOSTest` pass/fail tests. — [stylix testbed default.nix](https://github.com/nix-community/stylix/blob/master/stylix/testbed/default.nix), [graphical-environments/hyprland.nix](https://github.com/nix-community/stylix/blob/master/stylix/testbed/graphical-environments/hyprland.nix)
- Mic92 adds `home-manager-${name} = config.activation-script` for each `homeConfigurations` entry to flake checks (a build-only HM regression check). — [checks/flake-module.nix](https://github.com/Mic92/dotfiles/blob/main/checks/flake-module.nix)
- feel-co/hjem and snugnug/hjem-rum (HM alternatives) run `runNixOSTest`-based checks for their modules (`internal/checks.nix`, `docs/TESTING.md`). I identified them from code search only and did not inspect them. — [GitHub code search "runNixOSTest"](https://github.com/search?q=runNixOSTest&type=code)

### Inferences
- For this repo's HM modules (niri, waybar, bitwig/yabridge), a cheap first tier is:
  - eval or build of `homeConfigurations`/HM activation
  - golden-file asserts on generated configs (an nmt-style pattern, without needing nmt itself)
  - `niri validate -c <generated>` as a derivation
  An HM-in-VM test following `basics.nix` (wait for "Finished Home Manager environment for <user>", then check files and user units) is the next tier. A compositor or waybar OCR test would be the most expensive and most fragile tier.

### Gaps
- I did not inspect how hjem or hjem-rum structure their VM tests, or whether they use graphical sessions.
- No personal repo was found that runs an HM-managed niri or waybar session inside a VM test.
