# On-host smoke tests, rollback, generation diffs and CI for Nix configs

Research date: 2026-12-23. Repo status (archived / last push) was checked through the GitHub API on that date.

## What do notable personal configs and tools use (CI, update bots, rollback, diffs)?

### Takeaway
Notable personal configs mostly stop at **build/eval CI**: `nix flake check` or building every host and check attribute on GitHub Actions with cachix, plus a bot (Renovate, Dependabot, or a scheduled `flake update` workflow) that opens lock-bump PRs and auto-merges them once CI is green. **None of the configs I examined runs on-host functional smoke tests after switching.** Automatic rollback in the ecosystem only covers connectivity (deploy-rs magic rollback, the switch-fix dead-man switch) or human or timer confirmation (comin confirmers). Mic92's tooling has also changed recently: buildbot-nix is now **archived and replaced by nixbot**, and Mic92/update-flake-inputs is **archived in favour of Dependabot's native Nix support**.

### Cited Findings

**CI and update bots in personal configs**
- **Mic92/dotfiles** has these workflows: `auto-merge.yaml`, `claude.yaml`, `os-ondemand.yaml` and `update-nvim-plugins.yaml`. Lock updates come from Renovate: `renovate.json` contains `{"dependencyDashboard": true, "nix": {"enabled": true}}`. Merging is done by `auto-merge.yaml`, which runs on `pull_request_target` and calls `uses: Mic92/auto-merge@main` ("automatically approve and merge pull requests based on configurable rules"). The repo has a top-level `checks/` directory, and builds run on his own CI rather than on GitHub Actions. — [Mic92/dotfiles renovate.json](https://github.com/Mic92/dotfiles/blob/main/renovate.json); [auto-merge.yaml](https://github.com/Mic92/dotfiles/blob/main/.github/workflows/auto-merge.yaml); [Mic92/auto-merge](https://github.com/Mic92/auto-merge)
- **buildbot-nix is archived.** Its README says: "This project is archived and has been replaced by [nixbot](https://github.com/Mic92/nixbot)" and links a migration guide. — [nix-community/buildbot-nix](https://github.com/nix-community/buildbot-nix)
- **nixbot** is "a rewrite of buildbot-nix … shipped as a single NixOS service". Its features include:
  - nix-eval-jobs evaluation
  - a "build matrix based on `.#checks` plus the `herculesCI` onPush jobs"
  - "No arbitrary code runs outside of the Nix sandbox"
  - "hercules-ci effects to run impure CI steps i.e. deploying NixOS, with dependency ordering and named locks"
  - GitHub and Gitea status checks

  — [Mic92/nixbot](https://github.com/Mic92/nixbot)
- **Mic92/update-flake-inputs is archived.** Its README says: "Dependabot supports Nix flakes natively and opens one pull request per flake input … use it instead" with `.github/dependabot.yml`, `package-ecosystem: "nix"`, `interval: "weekly"`. — [Mic92/update-flake-inputs](https://github.com/Mic92/update-flake-inputs)
- **NobbZ/nixos-config** has `flake-update.yml`, `pull-check.yml` and `check-generated.yml`.
  - `flake-update.yml` runs an `update_flake` job and uploads the new `flake.lock` as an artifact.
  - Matrix jobs then run `nix build .#checks.x86_64-linux.${{ matrix.check }}` and build every package and host from a generated matrix (`fail-fast: false`, `max-parallel: 5`), pushing to the `nobbz` cachix cache.
  - It uses `wimpysworld/nothing-but-nix` to free disk space.

  — [NobbZ flake-update.yml](https://github.com/NobbZ/nixos-config/blob/main/.github/workflows/flake-update.yml); [pull-check.yml](https://github.com/NobbZ/nixos-config/blob/main/.github/workflows/pull-check.yml)
- **fufexan/dotfiles** `check.yml` runs on push and PR: `cachix/install-nix-action@v31` then `nix flake check`. — [fufexan check.yml](https://github.com/fufexan/dotfiles/blob/main/.github/workflows/check.yml)
- **ryan4yin/nix-config** `flake_evaltests.yml` ("Nix Flake Eval Tests") runs evaluation tests on push and PR to main. These are eval tests, not builds. — [ryan4yin flake_evaltests.yml](https://github.com/ryan4yin/nix-config/blob/main/.github/workflows/flake_evaltests.yml)
- **hlissner/dotfiles** `test.yml` deliberately splits CI into two jobs, the `hey` CLI (Janet) and the NixOS half. The file comments: "The two halves of the repo fail for unrelated reasons and at wildly different speeds, so they get a job each". — [hlissner test.yml](https://github.com/hlissner/dotfiles/blob/master/.github/workflows/test.yml)
- **Misterio77/nix-config** is now **archived** on GitHub (`archived: true`). — [Misterio77/nix-config](https://github.com/Misterio77/nix-config)
- **No `.github/workflows` directory** was found (API 404) in nix-community/srvos, EmergentMind/nix-config or oddlama/nix-config. They may use other CI (srvos is a nix-community project, and those usually use the community buildbot), but I did not verify this. — [srvos](https://github.com/nix-community/srvos); [EmergentMind/nix-config](https://github.com/EmergentMind/nix-config); [oddlama/nix-config](https://github.com/oddlama/nix-config)

**Tool status, checked 2026-12**

| Tool | Status |
|---|---|
| deploy-rs | Active, 2.5k stars |
| comin | Active |
| nh | Active, 3.5k stars |
| dix | Active (`faukah/dix`, also `bloxx12/dix`) |
| DeterminateSystems/update-flake-lock | Active |
| Mic92/nix-fast-build | Active |
| nix-community/nix-eval-jobs | Active |
| colmena | Active; maintainers are now stepbrobd, NickCao and zhaofengli |
| magic-nix-cache-action | Active |
| attic | Active |
| impermanence | Active |
| Gabriella439/nix-diff | Last push 2026-06 |

— [deploy-rs](https://github.com/serokell/deploy-rs), [comin](https://github.com/nlewo/comin), [nh](https://github.com/nix-community/nh), [dix](https://github.com/faukah/dix), [update-flake-lock](https://github.com/DeterminateSystems/update-flake-lock), [nix-fast-build](https://github.com/Mic92/nix-fast-build), [nix-eval-jobs](https://github.com/nix-community/nix-eval-jobs), [colmena](https://github.com/zhaofengli/colmena), [magic-nix-cache-action](https://github.com/DeterminateSystems/magic-nix-cache-action), [attic](https://github.com/zhaofengli/attic), [impermanence](https://github.com/nix-community/impermanence), [nix-diff](https://github.com/Gabriella439/nix-diff)

**Rollback and confirmation**
- **deploy-rs magic rollback.** After activation, deploy-rs connects back to the machine "to confirm the machine is still available, and instructing the target node to automatically roll back if it is not confirmed". The options are `autoRollback = true`, `magicRollback = true`, `confirmTimeout` (default 30 s) and `activationTimeout` (default 240 s). `tempPath` is used for an inotify watcher for confirmations. It only checks SSH reachability, not feature health. — [deploy-rs README](https://github.com/serokell/deploy-rs)
- **comin** (pull-based GitOps for NixOS and nix-darwin):
  - Testing branches: "push a commit to the `testing-<hostname>` branch … comin runs `switch-to-configuration test` … the bootloader is not updated."
  - `services.comin.postBuildCommand` runs a script after each build (env `COMIN_PHASE=build`, `COMIN_STATUS` built/failed), and there are "Post deployment user scripts".
  - `buildConfirmer` and `deployConfirmer` have modes `without`, `manual` and `auto` (auto-confirm after `autoconfirm_duration`).
  - Other features: switch inhibitors and Prometheus metrics.
  - Home-manager support is still an open issue (#11), and there is no auto rollback on failed health checks.

  — [comin README](https://github.com/nlewo/comin); [howtos.md](https://github.com/nlewo/comin/blob/main/docs/howtos.md); [generated-module-options.md](https://github.com/nlewo/comin/blob/main/docs/generated-module-options.md)
- **switch-fix.nix** (femtodata/nix-utils, by user aou, May 2025) is a dead-man switch.
  - The workflow is: "set-rollback on the target machine, nixos-rebuild boot … ping … && ssh my-server cancel-rollback". The default is to roll back after 90 s unless cancelled.
  - The proposed improvement is "a systemd-service that waits for network-online, then tries to get confirmation bit from ssh or https, otherwise rollback occurs".

  — [Discourse: Dead man switch for nixos-rebuild](https://discourse.nixos.org/t/dead-man-switch-for-nixos-rebuild-switch-boot/63988)
- The Discourse thread surfaced **NixFleet** (arcanesys), which advertises health gates that control rollout progression and automatic rollback when health checks fail. I did not verify its maturity. — [NixFleet Discourse](https://discourse.nixos.org/t/nixfleet-declarative-nixos-fleet-management-with-signed-gitops/77195); [NixFleet rollback guide](https://arcanesys.github.io/nixfleet/guide/operating/rollback.html)
- Related Discourse threads on health-check-driven updates: [How To: really atomic updates for NixOS](https://discourse.nixos.org/t/how-to-really-atomic-updates-for-nixos-avoiding-breakages/63011), [Rolling back data as well, not only Nix config](https://discourse.nixos.org/t/rolling-back-data-as-well-not-only-nix-config/63169), [automatic upgrade with logging and cleanup](https://discourse.nixos.org/t/please-review-my-automatic-upgrade-with-logging-and-cleanup/64046/7.md), [notification on systemd service failure](https://discourse.nixos.org/t/how-to-setup-a-notification-in-case-of-systemd-service-failure/51706/2)

**Generation diffs**
- **nh** shows upgrade diffs through the **dix** crate (described as "more than twice as fast" as nvd, which nh used before).
  - `--ask` / `NH_ASK=1` asks for confirmation before applying.
  - Subcommands: `nh os switch|boot|test|build|dry-activate`.
  - `nh home` reimplements home-manager and `nh darwin` reimplements darwin-rebuild, with the same features.
  - It can roll back generations "with explicit targeting".

  — [nix-community/nh](https://github.com/nix-community/nh)
- **dix**: "A blazingly fast tool to diff Nix related things". — [faukah/dix](https://github.com/faukah/dix)
- **nix-diff**: "Explain why two Nix derivations differ". It works at derivation level and is useful when the version list looks the same but the closure changed. — [Gabriella439/nix-diff](https://github.com/Gabriella439/nix-diff)

### Inferences
- The fork this repo should copy is the NobbZ pattern:
  1. A scheduled workflow updates the lock into an artifact or branch.
  2. A matrix builds every `checks.*` attribute and every host.
  3. A PR is opened and auto-merged when green, via Renovate or Dependabot `nix` plus Mic92/auto-merge or GitHub native auto-merge. DeterminateSystems/update-flake-lock is the other common opener.
- For this repo's mix of hosts, the CI should build:
  - `nixosConfigurations.<server>.config.system.build.toplevel`
  - `homeConfigurations.<t14s/deck>.activationPackage`
  - `darwinConfigurations.*.system`, which needs a macOS runner
  - aarch64 RPi builds, on an `ubuntu-24.04-arm` runner or via binfmt
- `nix-fast-build` (nix-eval-jobs + nix-output-monitor) is the usual tool for building all of these in one call.
- None of these tools catch stateful `$HOME` breakage. That has to come from on-host checks run after `switch` (or after `nixos-rebuild test` / `nh os test`, which does not touch the bootloader). If a check fails, the host rolls back: `nh os rollback` / `nixos-rebuild switch --rollback`, `home-manager generations` then activating the previous generation, or `nix-env --rollback`.
- deploy-rs and comin give only a confirmation hook. The documented pattern for "health check, then rollback" is still DIY: a systemd oneshot that runs checks and only then confirms. The switch-fix thread and NixFleet are the only explicit examples I found.

### Gaps
- I could not read Mic92's `checks/` directory or confirm whether his machines run nixbot or buildbot-nix today; the GitHub search API hit its rate limit.
- I did not get the per-repo details for EmergentMind, oddlama and srvos (no GitHub workflows found). I also did not verify garnix: the `garnix-io/garnix` repo was not found under that name, and garnix is configured through `garnix.yaml` on garnix.io.
- I did not fetch the nvd repo (on GitLab, khumba/nvd, not GitHub) to confirm its maintenance status. nh has replaced it with dix.
- I did not verify `system.autoUpgrade` options in nixpkgs. My understanding is that it has no built-in health-check-based rollback, but this is unconfirmed.

## Are there per-feature smoke scripts for desktop apps (DAW plugins, wine prefixes, GPU/Vulkan, compositor)?

### Takeaway
I found **no public dotfiles repo with per-feature desktop smoke scripts** (pluginval or carla-discovery plugin scans, wine-prefix checks, `vulkaninfo` gates, compositor start checks) wired into an upgrade workflow. The evidence is mostly Discourse threads where users debug these breakages by hand after an upgrade, which suggests this would be novel tooling rather than copying a known pattern.

### Cited Findings
- Users regularly report GPU, Vulkan and Lutris breakage right after `nixos-rebuild switch --upgrade` or a release bump, and `vulkaninfo` (from `vulkan-tools`) is the usual first check. — [Lutris problems after update to unstable](https://discourse.nixos.org/t/lutris-problems-after-update-to-unstable/70925); [Lutris detects vulkan, the game does not](https://discourse.nixos.org/t/lurtis-detects-vulkan-the-game-does-not/80518.md); [Vulkan issues 24.05 to 24.11](https://discourse.nixos.org/t/nixos-issues-with-vulkan-after-upgrading-from-24-05-to-24-11/56949); [X11/Nvidia problems from 26.05](https://discourse.nixos.org/t/anyone-else-have-major-x11-and-nvidia-problems-from-26-05/78634); [Vulkan problems with Hyprland/Steam/gamescope](https://discourse.nixos.org/t/vulkan-problems-with-hyprland-flake-steam-and-gamescope/69395)
- **yabridge and wine.** nixpkgs yabridge commits hardcode the wine path in the winegcc-generated wrapper scripts (replacing `WINELOADER` with the real wine binary path). yabridgectl is wrapped to prefix `PATH` with that wine. Users also report yabridge using a different wine binary from the one they set through `WINEPREFIX`. This is the same class of bug as the repo's past regression: a prefix gets upgraded by one wine, then the plugin host runs a different wine. — [nixpkgs yabridge commit (mirror)](https://code.ornl.gov/nix/nixpkgs/-/commit/aa263fc8a00458a08837f7c8753f9c485becaf85); [yabridge issue #320](https://www.github.com/robbert-vdh/yabridge/issues/320); [Discourse: Yabridge can't find yabridge-vst3.so](https://discourse.nixos.org/t/yabridge-cant-find-yabridge-vst3-so/74426); [yabridge releases](https://www.github.com/robbert-vdh/yabridge/releases)
- NixOS VM tests (`nixos/lib/testing.nix`, `testers.runNixOSTest`) can boot a compositor and take screenshots or run OCR in the sandbox. They cannot see the real GPU or the user's `$HOME` state. — [NixOS VM tests wiki](https://wiki.nixos.org/wiki/NixOS_VM_tests)

### Inferences
These are proposals, not observed practice. Each would be a script exposed as a flake app, run after `home-manager switch` / `nh home switch`.

- **Wine version stamp check.** Make the script assert that `"$(wine --version)"` from the *yabridge-wrapped* wine matches a version stamp file in each prefix. A prefix's `system.reg` also records the wine build that last updated it. Then run `yabridgectl status` and/or `yabridgectl sync --verbose` and fail on errors.
- **Native plugin scan.** Run a headless scan with `pluginval --strictness-level 1 --validate <plugin>` or `carla-discovery-native`.
- **GPU check.** Run `vulkaninfo --summary` and grep for the expected GPU or driver.
- **Compositor check.** On Wayland, check that the compositor's IPC (`hyprctl version` / `swaymsg -t get_version`) responds after login.
- **Pin wine.** Pin the one wine that touches the prefix: use a single `wine` derivation for both yabridge and any `winetricks`/launcher. Mark that wine's path or version in the prefix (e.g. a `.nix-wine` stamp written by a home-manager activation script). Fail the activation (`home.activation.<name>` with `lib.hm.dag.entryAfter ["writeBoundary"]`) if the stamp and wine disagree, instead of silently running `wineboot -u`.

### Gaps
- I found no real-world repo using pluginval, carla-discovery, `vulkaninfo` or compositor checks as automated post-switch gates. My searches turned up nothing, so I cannot cite any.
- I did not confirm whether home-manager has a native "check" phase separate from activation scripts.

## How do people structure an "upgrade workflow" (branch, CI, diff, switch, verify, rollback)?

### Takeaway
The pieces are well established, but nobody I examined documents the full workflow end to end. People combine them:

1. A bot or scheduled job updates `flake.lock` on a branch or PR.
2. CI builds every host and check (GitHub Actions + cachix/magic-nix-cache, or self-hosted nixbot / hydra / garnix), and the PR is auto-merged when green.
3. On the host, `nh os|home switch --ask` shows a dix diff before switching. Alternatively, comin's `testing-<host>` branch, which uses `switch-to-configuration test`, gives a pull-based trial.
4. Verification is manual or a DIY script.
5. Rollback is manual, or automatic only on lost connectivity (deploy-rs, switch-fix).

### Cited Findings
- **Update to PR to CI to merge**
  - NobbZ: scheduled `flake-update.yml`, then a build matrix, then cachix. — [NobbZ flake-update.yml](https://github.com/NobbZ/nixos-config/blob/main/.github/workflows/flake-update.yml)
  - Mic92: Renovate with `nix.enabled`, merged by Mic92/auto-merge. — [renovate.json](https://github.com/Mic92/dotfiles/blob/main/renovate.json)
  - Dependabot opens one PR per flake input. — [update-flake-inputs README](https://github.com/Mic92/update-flake-inputs)
  - DeterminateSystems/update-flake-lock is an actively maintained alternative. — [update-flake-lock](https://github.com/DeterminateSystems/update-flake-lock)
- **Build everything fast**: nix-fast-build "combine[s] the power of nix-eval-jobs with nix-output-monitor to speed-up your evaluation and building process". — [nix-fast-build](https://github.com/Mic92/nix-fast-build)
- **Self-hosted CI**: nixbot builds `.#checks` plus herculesCI onPush jobs, and can run impure "effects" such as deploying NixOS. That impure path is where post-deploy checks could hook in. — [nixbot](https://github.com/Mic92/nixbot)
- **Diff before switch**: nh with dix and `--ask`. — [nh](https://github.com/nix-community/nh)
- **Trial without committing the bootloader**: comin's `testing-<hostname>` branch, `nixos-rebuild test` / `nh os test`, and `nh os dry-activate`. — [comin howtos](https://github.com/nlewo/comin/blob/main/docs/howtos.md); [nh](https://github.com/nix-community/nh)
- **Rollback**: deploy-rs magic rollback and autoRollback; switch-fix dead-man timer. — [deploy-rs](https://github.com/serokell/deploy-rs); [Discourse dead man switch](https://discourse.nixos.org/t/dead-man-switch-for-nixos-rebuild-switch-boot/63988)
- **Server feature monitoring**: comin exports Prometheus metrics. — [comin](https://github.com/nlewo/comin). I did not research gatus or uptime-kuma configs in specific repos.

### Inferences
A workflow that fits this repo:

1. **CI (GitHub Actions)**
   - Dependabot `nix` or update-flake-lock opens a PR.
   - `nix-fast-build` builds every `nixosConfigurations` (x86 server; aarch64 RPi on an arm runner), `homeConfigurations` (t14s, deck) and `checks`.
   - darwin builds on `macos-latest`.
   - cachix or attic as the cache.
   - The job posts `dix` / `nvd diff` output of old vs new closures as a PR comment.
2. **Merge**: auto-merge only for low-risk inputs. Desktop-affecting inputs (nixpkgs, wine, yabridge) get a label requiring manual on-host verification.
3. **On host**
   - `nh home switch --ask`, or `nh os test` on the server.
   - Then run `nix run .#smoke-<host>`, covering wine-stamp, yabridgectl, `vulkaninfo` and systemd `--failed` checks.
   - If it fails: `home-manager switch --rollback` (HM ≥ 23.x) or `nh os rollback`.
4. **Server**: gatus or uptime-kuma, or `systemctl --failed` plus a comin post-deployment script as ongoing feature checks.

### Gaps
- I found no single blog post or repo documenting the full loop including automated post-switch verification.
- I did not fetch garnix or hydra setups used by personal configs.

## What approaches exist for stateful user data (wine prefixes, `$HOME` app config)?

### Takeaway
The main ecosystem tool is **impermanence**, which makes state explicit by whitelisting persisted paths. Data rollback is discussed on Discourse but not solved generically. Declarative wine prefixes and version-stamped state are not established patterns in the sources I found.

### Cited Findings
- impermanence: "Modules to help you handle persistent state on systems with ephemeral root storage". It is actively maintained. — [nix-community/impermanence](https://github.com/nix-community/impermanence)
- Discourse users ask how to roll back data along with the Nix config. This is recognised as out of scope for generations. — [Rolling back data as well, not only Nix config](https://discourse.nixos.org/t/rolling-back-data-as-well-not-only-nix-config/63169)
- nixpkgs's own yabridge fix pins the wine binary path into the wrappers, which removes the "which wine?" ambiguity at the package level. — [nixpkgs yabridge commit (mirror)](https://code.ornl.gov/nix/nixpkgs/-/commit/aa263fc8a00458a08837f7c8753f9c485becaf85)

### Inferences
- **Version-stamp the prefix.** Keep the wine store path or version in a file next to each prefix. A home-manager activation step (`home.activation`) or a pre-launch wrapper compares it with the wine in use, and refuses to run, or deliberately runs `wineboot -u` and updates the stamp, so nothing silent happens.
- **Snapshot before switching.** A btrfs or ZFS snapshot of `~/.wine*` / `~/.local/share/yabridge`, taken before `nh home switch`, gives a data rollback to pair with generation rollback.

### Gaps
- I found no cited real-world example of declarative or stamped wine prefixes in dotfiles. The `truxnell/nix-config` and `keyruu/shinyflakes` repos appeared in the search results, but I did not inspect them.
