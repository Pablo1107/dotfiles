# Flake checks and eval-time tests in public NixOS/home-manager dotfiles

Method: the repos were read directly with the GitHub API on 2026-12-23 (default branch HEAD), plus web searches for tools. Line excerpts are verbatim but trimmed. Repo status is from the GitHub API (`archived`, `pushed_at`).

## Which well-known personal configs have a `checks` output, and how is it structured?

### Takeaway
The common pattern is a per-system `checks` attrset built by `lib.mapAttrs` over `nixosConfigurations` (`.config.system.build.toplevel`), `darwinConfigurations` (`.system`) and home configs (`activationPackage`), with name prefixes like `nixos-<host>`. Packages, devShells and `passthru.tests` are usually merged into the same attrset. Mic92/dotfiles is the most complete hand-written example. numtide/blueprint and srvos generate the host checks for you. Several popular configs (NobbZ, EmergentMind, fufexan) only put lint or pre-commit in `checks` and build hosts some other way, or not at all.

### Cited Findings
- **Mic92/dotfiles** (active, pushed 2026-12-23), `checks/flake-module.nix` (a flake-parts perSystem module). It keeps an explicit `machinesPerSystem = { aarch64-linux = [ "eva" ]; x86_64-linux = [ "blob64" "eve" "turingmachine" ... ]; }` and `darwinMachinesPerSystem = { aarch64-darwin = [ "evo" ]; }`. It maps them to `self.nixosConfigurations.${name}.config.system.build.toplevel` and `self.darwinConfigurations.${name}.system`, with prefixes `nixos-`/`darwin-`. It also adds `package-*` (minus a `blacklistPackages` list: `install-iso`, `nspawn-template`, `netboot-pixie-core`, `netboot`), `package-<p>-test-<t>` from `pkg.tests`, `devShell-*`, and `home-manager-<name>` from `self'.legacyPackages.homeConfigurations.<name>.activation-script`. Final line: `checks = nixosMachines // darwinMachines // packages // packageTests // devShells // homeConfigurations;` — [checks/flake-module.nix](https://github.com/Mic92/dotfiles/blob/main/checks/flake-module.nix)
- Mic92 also has `checks/effects.nix`, a "dogfood for nixbot effects" (scheduled CI effects that push git/gh changes). CI runs through his own bot (nixbot/buildbot-style), not GitHub Actions builds. The GH workflows are only auto-merge, claude, os-ondemand and update-nvim-plugins — [checks/effects.nix](https://github.com/Mic92/dotfiles/blob/main/checks/effects.nix), [repo tree](https://github.com/Mic92/dotfiles/tree/main/.github/workflows)
- **Misterio77/nix-config** (the GitHub API reports `archived: true`; last push 2026-12-22), `ci.nix`. It is a separate (non-`checks`) output for CI (Hydra-style jobsets): `hosts = lib.mapAttrs (_: cfg: cfg.config.system.build.toplevel) outputs.nixosConfigurations; homes = lib.mapAttrs (_: cfg: cfg.activationPackage) outputs.homeConfigurations;`. Packages are filtered with `notBroken`, `hasPlatform sys`, and `isDistributable` (`lib.licenses.isRedistributable`) — [ci.nix](https://github.com/Misterio77/nix-config/blob/main/ci.nix)
- **NobbZ/nixos-config** (active). `checks.x86_64-linux = import ./checks inputs;` contains only `alejandra` and `statix` (formatter and linter). Hosts are built as *packages* instead. The CI (`.github/workflows/pull-check.yml`, generated from CUE files in `cicd/`) runs `nix flake show --json`, extracts `.packages."x86_64-linux" | keys` and `.checks."x86_64-linux" | keys` into a matrix, and runs `nix build .#${{ matrix.package }}` per entry. It excludes `installer-iso`, uses `max-parallel: 5`, `fail-fast: false`, `wimpysworld/nothing-but-nix` to free disk, and pushes to cachix. A separate `nix flake check --keep-going` job is `continue-on-error: true` — [checks/default.nix](https://github.com/NobbZ/nixos-config/blob/main/checks/default.nix), [pull-check.yml](https://github.com/NobbZ/nixos-config/blob/main/.github/workflows/pull-check.yml)
- **EmergentMind/nix-config** (active, default branch `dev`), `checks/default.nix`. It holds only a `pre-commit-check` (git-hooks.nix) with custom hooks `forbid-submodules` and `destroyed-symlinks`, plus `checks/unwanted-builtins.sh`. There is no host build in checks — [checks/default.nix](https://github.com/EmergentMind/nix-config/blob/dev/checks/default.nix)
- **fufexan/dotfiles** (active). `.github/workflows/check.yml` just runs `nix develop --command tack materialize` and then `nix flake check`, which by default evaluates, but does not build, `nixosConfigurations` — [check.yml](https://github.com/fufexan/dotfiles/blob/main/.github/workflows/check.yml)
- **ryan4yin/nix-config** (active). `outputs/default.nix` defines `checks = forAllSystems (system: { eval-tests = ...; pre-commit-check = ...; })`. The eval-test result (an attrset of failures) is wrapped into a derivation because "`nix flake check` requires every check to be a derivation": `pkgs.runCommand "eval-tests" { } (if results == { } then "touch $out" else "echo 'eval tests failed...' >&2; exit 1")`. The `flake_evaltests.yml` CI runs `test "$(nix eval .#evalTests --json --show-trace)" = "true"`, with a comment that `nix eval` "still exits 0 on failure". There is also a `runtime-security` job running VM tests — [outputs/default.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/default.nix), [flake_evaltests.yml](https://github.com/ryan4yin/nix-config/blob/main/.github/workflows/flake_evaltests.yml)
- **oddlama/nix-config** (active). Its `flake.nix` has no host-building `checks` that I found. Instead it has hand-written eval tests run via `nix eval --impure --json --expr 'import ./hosts/sire/tests/eval.nix { flake = builtins.getFlake (toString ./.); }'`, plus NixOS-test files (`modules/tests/antirion.nix`, `modules/tests/baalda.nix`, `pkgs/tests/omnivoice-loopback.nix`) — [hosts/sire/tests/eval.nix](https://github.com/oddlama/nix-config/blob/main/hosts/sire/tests/eval.nix)
- **hlissner/dotfiles** (active). `test/` and `.github/workflows/test.yml` test his `hey` CLI (zsh/janet dispatch, completion), not Nix evaluation. I found no `checks` building hosts — [repo tree](https://github.com/hlissner/dotfiles/tree/master/test)
- **nix-community/srvos**, `dev/checks.nix`. `nixosChecks = lib.mapAttrs' (name: value: { name = "${prefix}-${name}"; value = value.config.system.build.toplevel; }) (lib.filterAttrs (_name: value: value != null) configurations);` builds the test configurations from `dev/test-configurations.nix`. It is merged with `moduleTests` (a `nixosTest.makeTest` that waits for `sshd.service`) — [dev/checks.nix](https://github.com/nix-community/srvos/blob/main/dev/checks.nix)

### Inferences
- For the target repo, the Mic92 pattern (an explicit per-system host list, prefixed names, merged with packages, `passthru.tests` and devShells) transfers most directly. The other option is the blueprint-style filter on `hostPlatform.system`, covered in the multi-system question.
- Plain `nix flake check` without `--no-build` builds the derivations listed in `checks`. Hosts that are only in `nixosConfigurations` are evaluated, not built. That is why people copy toplevels into `checks` or a CI matrix.
- Putting home-manager configs in checks is less common. Mic92 (`activation-script`) and Misterio77 (`activationPackage`) are the clear examples.

### Gaps
- I did not find a host-building `checks` output in fufexan's, hlissner's or EmergentMind's configs. If one exists, it is built indirectly (CI matrix, deploy tool). I did not read every file.
- I found no surveyed config that adds mobile-nixos or nix-on-droid outputs to `checks`. I did not search for that specifically.

## How do they handle multiple systems and very large or unfree packages in checks?

### Takeaway
Multiple systems are handled either with an explicit per-system host table (Mic92) or by filtering configs on `pkgs.stdenv.hostPlatform.system == system` (blueprint). Many repos simply hard-code `checks.x86_64-linux` (NobbZ). Heavy or unfree items are handled with blacklists (Mic92, NobbZ), with license/broken/platform filters (Misterio77), and by scoping tests to hosts that CI can fetch (ryan4yin).

### Cited Findings
- numtide/blueprint `lib/default.nix` builds `nixos-<host>` checks from `x.config.system.build.toplevel` with `lib.filterAttrs (_: x: x.pkgs.stdenv.hostPlatform.system == system)`. `darwin-<host>` (`x.system`) and `system-<host>` (system-manager) use the same filter, and packages use `filterPlatforms system` — [blueprint lib/default.nix](https://github.com/numtide/blueprint/blob/main/lib/default.nix)
- Mic92: `machinesPerSystem.${system} or [ ]` and `darwinMachinesPerSystem`, so each system only builds its own hosts — [flake-module.nix](https://github.com/Mic92/dotfiles/blob/main/checks/flake-module.nix)
- Misterio77 `ci.nix` filters packages by `notBroken`, `hasPlatform sys pkg` (`lib.elem sys (pkg.meta.platforms or [sys])`) and `isDistributable` (`lib.licenses.isRedistributable`). This keeps unfree packages out of package CI, but the host toplevels are still included — [ci.nix](https://github.com/Misterio77/nix-config/blob/main/ci.nix)
- NobbZ excludes `installer-iso` from the package matrix, frees runner disk with `wimpysworld/nothing-but-nix`, uses cachix (`nix-community`, own `nobbz` cache), and caps `max-parallel: 5` — [pull-check.yml](https://github.com/NobbZ/nixos-config/blob/main/.github/workflows/pull-check.yml)
- Mic92 blacklists image-like packages (`install-iso`, `netboot`, `nspawn-template`, ...) from checks — [flake-module.nix](https://github.com/Mic92/dotfiles/blob/main/checks/flake-module.nix)
- ryan4yin's `colmena-parity` test only checks host `akane`, because the x86_64 nodes "all read the private mysecrets input, which CI cannot fetch" — [colmena-parity/expr.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/aarch64-linux/tests/colmena-parity/expr.nix)
- ryan4yin keeps per-system output dirs (`outputs/x86_64-linux`, `outputs/aarch64-linux`, `outputs/aarch64-darwin`), each with its own `evalTests` and `tests/` — [outputs tree](https://github.com/ryan4yin/nix-config/tree/main/outputs)

### Inferences
- For a repo with x86 servers, an aarch64 rpi, a phone and a darwin home, a per-system filter plus `--no-build`-style evaluation in CI (or comparing `drvPath` only) avoids needing aarch64/darwin builders. Full builds can stay local or on a builder that has a cache.
- Unfree, large packages (for example game launchers or AppImage wrappers) are cheap to *evaluate* but expensive or unredistributable to *build* in public CI. A blacklist or an `isDistributable` filter for the build tier is the pattern seen in practice.

### Gaps
- I did not see an explicit "eval-only check" helper in the surveyed repos, such as a check whose output is just the `drvPath` string. ryan4yin's `drvPath` comparisons come closest.
- I did not verify how Mic92's CI provides aarch64-darwin builders.

## Are there examples of using assertions to encode feature invariants?

### Takeaway
Yes, but mostly simple ones: a required companion attribute, "exactly one primary monitor", "a mount point exists", "no duplicate names across two sources". The strongest invariant-style checks I found are outside modules: oddlama's eval file asserts concrete nginx routing facts, and ryan4yin's `colmena-parity` test asserts that two outputs produce the same `drvPath`. I found no public example of a "these two packages must use the same wine/library" assertion.

### Cited Findings
- EmergentMind `modules/hosts/common/host-spec.nix`: `assertion = !config.hostSpec.isWork || (config.hostSpec.isWork && !builtins.isNull config.hostSpec.work); message = "isWork is true but no work attribute set is provided";` — [host-spec.nix](https://github.com/EmergentMind/nix-config/blob/dev/modules/hosts/common/host-spec.nix)
- EmergentMind `modules/hosts/common/monitors.nix`: `((lib.length config.monitors) != 0) -> ((lib.length (lib.filter (m: m.primary) config.monitors)) == 1)`, with message "Exactly one monitor must be set to primary." — [monitors.nix](https://github.com/EmergentMind/nix-config/blob/dev/modules/hosts/common/monitors.nix)
- ryan4yin `modules/nixos/base/btrbk.nix`: `assertion = builtins.hasAttr cfg.volume config.fileSystems;`, with a message explaining that the btrfs top-level subvolume must be mounted — [btrbk.nix](https://github.com/ryan4yin/nix-config/blob/main/modules/nixos/base/btrbk.nix)
- ryan4yin `home/base/tui/agents/skills.nix` (a home-manager assertion): `assertion = lib.all (name: !(upstream ? ${name}) && name != "humanizer") localNames; message = "agents/skills and the upstream skill set define the same skill name";` — [skills.nix](https://github.com/ryan4yin/nix-config/blob/main/home/base/tui/agents/skills.nix)
- oddlama `hosts/sire/tests/eval.nix` re-checks the assertions of another host (`lib.all (a: a.assertion) proxy.assertions`) and asserts cross-host invariants: `nginx.upstreams.antirion.servers` must equal the wireguard IP of `sire`, old domains must be gone (`!(builtins.hasAttr old nginx.virtualHosts)`), `routes."/".return == "404"`, and so on. It is one boolean expression run with `nix eval` — [eval.nix](https://github.com/oddlama/nix-config/blob/main/hosts/sire/tests/eval.nix)
- ryan4yin `colmena-parity`: expr = `inputs.self.colmenaHive.toplevel.${name}.drvPath`, expected = `outputs.nixosConfigurations.${name}.config.system.build.toplevel.drvPath`. Comment: "Colmena must deploy the system that nixosConfigurations evaluates and builds." — [expr.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/aarch64-linux/tests/colmena-parity/expr.nix), [expected.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/aarch64-linux/tests/colmena-parity/expected.nix)

### Inferences
- An invariant like "vodka and vodka-coop jails use the same Streamline" or "the same runtime/wine" can be written in two ways:
  - As a `drvPath` equality test, in the style of colmena-parity, comparing e.g. the derivation each jail mounts.
  - As an assertion inside the wrapper module, e.g. `assertion = cfgA.streamline == cfgB.streamline`.
- The drvPath test style is more robust for packages defined in `flake.nix` rather than as module options, because `config.assertions` only exists inside module evaluations.
- `config.assertions` only fires when that config is evaluated, so invariants about standalone packages need a `checks` entry (for example a `runCommand` that fails, as ryan4yin does) to be caught by `nix flake check`.

### Gaps
- I found no public dotfiles assertion comparing package versions or shared dependencies (the "same wine" case). The code search was limited to four owners, so absence there is weak evidence.
- I did not find usage of `lib.asserts.assertMsg` / `assertOneOf` in the surveyed dotfiles.

## Does anyone snapshot- or unit-test evaluated config values for dotfiles, and is it worth it?

### Takeaway
ryan4yin/nix-config is the main real-world dotfiles example. It has about 56 haumea `loadEvalTests` test dirs (`expr.nix` + `expected.nix`) across x86_64-linux, aarch64-linux and aarch64-darwin, asserting hostnames, nixpkgs config, home-manager settings, btrbk, and colmena/nixosConfigurations parity. namaka (snapshot) and nix-unit (runTests-compatible) are the tools. blueprint runs nix-unit automatically for `lib.tests`. The value is highest for cross-output invariants and for config values with a known correct answer, less for raw snapshots of large configs.

### Cited Findings
- ryan4yin `outputs/x86_64-linux/default.nix`: `evalTests = haumea.lib.loadEvalTests { src = ./tests; inputs = args // { inherit outputs; }; };`. Each test is a directory with `expr.nix` and `expected.nix`. Example (`aarch64-darwin/tests/hostname`): expr = `lib.genAttrs (builtins.attrNames outputs.darwinConfigurations) (name: outputs.darwinConfigurations.${name}.config.networking.hostName)`, expected = `lib.genAttrs hostsNames (name: name)` — [default.nix](https://github.com/ryan4yin/nix-config/blob/main/outputs/x86_64-linux/default.nix), [hostname test](https://github.com/ryan4yin/nix-config/tree/main/outputs/aarch64-darwin/tests/hostname)
- Count: 56 test directories under `outputs/*/tests/` (counted with the GitHub tree API on 2026-12-23) — [outputs tree](https://github.com/ryan4yin/nix-config/tree/main/outputs)
- ryan4yin also has `hardening/tests/policy.nix` and many `hardening/tests/policy/<app>.nix` (for example firefox, chromium, heroic, obs-studio). These are per-application sandbox policy tests — [hardening/tests](https://github.com/ryan4yin/nix-config/tree/main/hardening/tests)
- namaka: "Instead of `assert foo == bar;`, you only need to have `foo`" and namaka stores `bar` in a snapshot. `namaka check` wraps `nix flake check`, and `namaka review` (which runs `nix eval .#checks` by default since 0.2.0) lets you accept snapshots. It is based on haumea — [namaka](https://github.com/nix-community/namaka)
- nix-unit "runs an attribute set of tests compatible with `lib.debug.runTests`" and uses the evaluator C++ API, so individual tests can fail (even on eval errors) without aborting the whole suite — [nix-unit](https://github.com/nix-community/nix-unit)
- blueprint auto-adds a `lib-tests` check when `self.lib.tests` is non-empty. It runs `nix-unit --flake ${flake}#lib.tests` with `--override-input` for each input — [blueprint lib/default.nix](https://github.com/numtide/blueprint/blob/main/lib/default.nix)
- oddlama uses a plain one-file `nix eval --impure --json` boolean test, not a framework — [eval.nix](https://github.com/oddlama/nix-config/blob/main/hosts/sire/tests/eval.nix)

### Inferences
- Snapshotting a whole evaluated config is brittle because every nixpkgs bump changes it. Targeted `expr`/`expected` pairs are cheap and survive flake updates. ryan4yin's choices show this: hostnames, parity, specific module settings.
- For the target repo, good candidates are:
  - jail mount sets and env vars (e.g. `LARP_STREAMLINE_DIR` pointing at the pinned streamline);
  - `nixpkgs.config` (allowUnfree lists) per host;
  - overlay-provided package versions (e.g. streamline stays at 2.12).
- Wrapping the boolean in a `runCommand`, as ryan4yin does, makes it fail `nix flake check`.

### Gaps
- I found no dotfiles repo using namaka in practice. Its examples are in its own README and template.
- I found no published retrospective weighing cost and benefit for dotfiles specifically.

## Which tools diff closures between generations, in CI or before switching?

### Takeaway
nvd and dix (a faster Rust rewrite inspired by nvd; nh now uses dix for its built-in diffs) answer "what package versions changed". nix-diff answers "why do these derivations differ". `natsukium/nix-diff-action` posts dix diffs of chosen flake attributes (for example `nixosConfigurations.<h>.config.system.build.toplevel`, `darwinConfigurations.<h>.system`) as PR comments. Several personal configs post nvd/dix diffs on flake.lock-update PRs.

### Cited Findings
- dix "is heavily inspired by nvd" and is a Rust rewrite with better version diffing. It only supports closures. It can read Nix's SQLite DB with `?immutable=1` for speed (`--force-correctness` falls back to nix commands) — [dix README](https://raw.githubusercontent.com/manic-systems/dix/main/README.md)
- nh's README lists "Pretty diffs of changes via **dix**" and says diffs used to come from nvd — [nh README](https://github.com/nix-community/nh/blob/master/docs/README.md)
- nvd vs nix-diff: nvd works on store paths and answers "what user-visible things changed", while nix-diff works on derivations and answers "what causes this derivation to be different" — [nvd Discourse thread](https://discourse.nixos.org/t/nvd-simple-nix-nixos-version-diff-tool/12397/9), [nix-diff](https://hackage.haskell.org/package/nix-diff)
- natsukium/nix-diff-action (alpha) compares Nix derivations between the base and PR branches using dix. dix is built from the base branch's `nixpkgs` input. It supports dix 1.x–3.x and renders JSON reports for 2.x+. It takes an `attributes:` list with `displayName` and `attribute`, and works on GitHub and Forgejo Actions — [nix-diff-action](https://github.com/natsukium/nix-diff-action)
- matteo-pacini/nixos-configs PR #524: weekly lock/package update PRs with a sticky dix diff comment, one section per host, using dix from the locked nixpkgs instead of `nix store diff-closures` — [PR #524](https://github.com/matteo-pacini/nixos-configs/pull/524)
- girodav/nixos-config PR #10: builds the PR and base commits and posts an nvd package diff comment that is edited in place — [PR #10](https://github.com/girodav/nixos-config/pull/10)
- ncaq/dotfiles PR #1630 rewrote its "nvd diff to PR comment" tooling in Haskell — [PR #1630](https://github.com/ncaq/dotfiles/pull/1630)
- albi005/.config PR #3 adds nvd diff PR comments to a pull-based NixOS GitOps setup — [PR #3](https://github.com/albi005/.config/pull/3)
- Blog walk-through of previewing NixOS updates with `nvd diff /run/current-system ./result` — [tjll.net](https://blog.tjll.net/previewing-nixos-system-updates/)

### Inferences
- A closure diff needs both sides *built*, or at least substitutable. For aarch64 or darwin hosts without CI builders, dix in `.drv` mode (nix-diff-action can compare `.drv` instead of outputs) or a local pre-switch diff via `nh` is the practical option.
- Pre-switch: `nh os switch` / `nh home switch` / `nh darwin switch` show dix diffs automatically, so CI diffing mainly adds value for unattended flake.lock bumps.

### Gaps
- I did not verify nix-diff-action's exact option names for `.drv` mode. The README states "Compare derivation (.drv) or built output paths" but I did not read the options table.
- I found no example of `nix store diff-closures` in a dotfiles CI. matteo-pacini mentions moving away from it.

## Which helper frameworks auto-generate host checks?

### Takeaway
numtide/blueprint auto-generates `nixos-*`, `darwin-*` and `system-*` checks, plus `pkgs-*`, devshells, `passthru.tests` and nix-unit `lib-tests`. Its code does not appear to add standalone `homeConfigurations`. snowfall-lib has a `check.create-checks` step. srvos's dev flake builds its test configurations as checks (an internal pattern, not a user-facing helper). ez-configs' README does not mention checks.

### Cited Findings
- blueprint `checks` = `pkgs-*` (+ `passthru.tests`), `devshell-*`, `nixos-<host>` toplevels, `darwin-<host>` `.system`, `system-<host>` (system-manager), files in `checks/` (which take precedence), and `lib-tests` via nix-unit. All entries are filtered per system — [lib/default.nix](https://github.com/numtide/blueprint/blob/main/lib/default.nix). The docs list `checks.<system>.nixos-<hostname>`, `checks.<system>.darwin-<hostname>` and `checks.<system>.system-<hostname>` as outputs, and blueprint also supports `rpi-configuration.nix` (nixos-raspberrypi) hosts — [folder_structure.md](https://github.com/numtide/blueprint/blob/main/docs/content/getting-started/folder_structure.md)
- snowfall-lib (not archived, last push 2026-07-17): `snowfall-lib/flake/default.nix` calls `checks = snowfall-lib.check.create-checks { ... overrides = (full-flake-options.checks or {}) // (user-outputs.checks or {}); }`, so checks come from its directory convention — [snowfall-lib](https://github.com/snowfallorg/lib/blob/main/snowfall-lib/flake/default.nix)
- srvos `dev/checks.nix` maps test configurations to `toplevel` checks and adds a `makeTest` VM test — [srvos dev/checks.nix](https://github.com/nix-community/srvos/blob/main/dev/checks.nix)
- ez-configs (last push 2025-06-17) has no mention of `checks` in its README — [ez-configs](https://github.com/ehllie/ez-configs)

### Inferences
- For a repo with mobile-nixos, nix-on-droid and home-manager-on-darwin, none of these frameworks covers every output type. A hand-written flake-parts module like Mic92's `checks/flake-module.nix` (about 60 lines) is the lowest-friction option. It can add `nixOnDroidConfigurations.<n>.activationPackage` and the mobile-nixos phone toplevel/image under explicit names.

### Gaps
- I did not read snowfall-lib's `create-checks` body to see whether it adds system toplevels, nor flake-parts community modules (for example a "flake-parts checks for nixosConfigurations" module). Both are unverified.
- blueprint's handling of standalone `homeConfigurations` in checks was not confirmed beyond the code excerpt, which shows none.
