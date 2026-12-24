#!/usr/bin/env bash
# Linux port of 4PlayersCoop's scripts/launch-coop.ps1. Reads VODKA's
# launcher-config.json for the game path and launch settings, takes the
# optional runtimes from the VODKA install and runs vodka-coop.exe through
# linux/run.sh. Component hashes aren't rechecked, the tree comes from the
# Nix store.
set -euo pipefail

die() { printf '4PlayersCoop: %s\n' "$*" >&2; exit 1; }

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
runtime=$root/runtime
shvi=$runtime/shvi

check=0 intro=0 demo=0 console='' game_dir=''
while (($#)); do
    case $1 in
        --check) check=1 ;;
        --intro) intro=1 ;;
        --demo) demo=1 ;;
        --series-s) console=series-s ;;
        --series-x) console=series-x ;;
        --game-dir) shift; game_dir=${1:?--game-dir needs a folder} ;;
        -h|--help)
            echo 'Usage: vodka-coop [--check] [--intro] [--demo] [--series-s|--series-x] [--game-dir DIR]'
            exit 0 ;;
        *) die "Unknown option $1" ;;
    esac
    shift
done

data_home=${XDG_DATA_HOME:-$HOME/.local/share}
vodka=${VODKA_APP_DIR:-$data_home/vodka/app}
config=${VODKA_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/vodka/launcher-config.json}
# Prints a config value, nothing when it's missing, null or empty.
cfg() {
    [[ -f $config ]] || return 0
    @jq@ -r "$1 | select(. != null and . != \"\")" "$config"
}

game_dir=${game_dir:-$(cfg .paths.gameDir)}
[[ -n $game_dir ]] || die 'Could not find your game folder. Open VODKA Launcher once to configure your game path (or pass --game-dir).'
title=$game_dir/game_scarlett_master.exe
[[ -f $title ]] || die "Game executable not found at $title. Check your game path in VODKA Launcher."
pe=$(od -An -tu4 -j60 -N4 -- "$title" | tr -d '[:space:]')
[[ $(od -An -tu4 -j"$((pe + 8))" -N4 -- "$title" | tr -d '[:space:]') == 1794606036 ]] ||
    die 'Unsupported game executable timestamp. Expected GTA VI Xbox Series build 1.0.2.1 (1794606036).'

console=${console:-$(cfg .launch.console)}
console=${console:-series-s}
skip_intro=$(cfg .launch.skipIntro)
if ((intro)); then skip_intro=false; fi

# Microsoft's shader compiler, installed beside vodka.exe by VODKA's setup.
if [[ ! -f $root/d3dcompiler_47.dll && -f $vodka/d3dcompiler_47.dll ]]; then
    cp -- "$vodka/d3dcompiler_47.dll" "$root/"
fi

# An explicit Streamline folder (the jail pins one) survives the cleanup below.
streamline=${LARP_STREAMLINE_DIR:-$vodka/streamline}

while read -r name; do unset "$name"; done < <(compgen -e | grep -E '^(LARP_|VICTORY_SCRIPTHOOK)' || true)

# Saves are shared with VODKA. The pipeline cache isn't: it's built by a
# different host version.
data=$(cfg .paths.dataDir)
data=${data:-$data_home/vodka/data}
export LARP_DATA_DIR=$data
export LARP_LINUX_CACHE=${VODKA_COOP_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/vodka-coop}
bindings=$(cfg .paths.bindings)
bindings=${bindings:-$data/bindings.ini}
if [[ -f $bindings ]]; then export LARP_MNK_BINDINGS=$bindings; fi

for pair in LARP_DLSS_PATH=dlss LARP_FSR_PATH=fsr LARP_XESS_PATH=xess; do
    if [[ -d $vodka/${pair#*=} ]]; then export "${pair%%=*}=$vodka/${pair#*=}"; fi
done
if [[ -f $streamline/sl.interposer.dll ]]; then export LARP_STREAMLINE_DIR=$streamline; fi
resolution=$(cfg .launch.resolution)
if [[ -n $resolution && $resolution != default ]]; then export LARP_RESOLUTION=$resolution; fi
preset=$(cfg .launch.dlssPreset)
if [[ -n $preset ]]; then export LARP_DLSS_PRESET=$preset; fi
case $(cfg .launch.ultrawide) in
    true) export LARP_ULTRAWIDE=1 ;;
    false) export LARP_ULTRAWIDE=0 ;;
esac
rt=$(cfg .launch.rt)
if [[ -n $rt ]]; then export LARP_RT=$rt; fi
case $(cfg .launch.lazyPipelines) in
    true) export LARP_LAZY_PIPELINES=1 ;;
    false) export LARP_LAZY_PIPELINES=0 ;;
esac
prepare_mode=$(cfg .launch.prepareMode)
if [[ -n $prepare_mode ]]; then export LARP_PREPARE_MODE=$prepare_mode; fi
if [[ $(cfg .launch.useMfgUnlocker) == true && -n ${LARP_STREAMLINE_DIR:-} ]]; then
    mfg=$(cfg .launch.mfgUnlocker)
    for candidate in ${mfg:+"$mfg"} "$vodka/mfg/MFGUnlocker.dll" "$game_dir/bin/mfg/MFGUnlocker.dll"; do
        if [[ -f $candidate ]]; then export LARP_MFG_UNLOCKER=$candidate; break; fi
        if [[ -n $mfg ]]; then break; fi
    done
fi

export LARP_NO_MODS=1
# Keep VODKA's native PlayStation HID reader active alongside XInput for multi-controller co-op.
export LARP_DUALSENSE=auto LARP_DS_TRIGGERS=0 LARP_DS_HAPTICS=0
export LARP_LOG=info NO_COLOR=1
if ((demo)); then export LARP_COOP_DEMO=1 LARP_COOP_DEMO_REDIRECT=0; fi
# run.sh only translates its own path variables.
export VICTORY_SCRIPTHOOK=1 VICTORY_SCRIPTHOOK_DIR="Z:${runtime//\//\\}"

if ((check)); then
    export LARP_GAME_DIR="Z:${game_dir//\//\\}"
    # run.sh only exposes the game to the Steam runtime container when playing.
    export PRESSURE_VESSEL_FILESYSTEMS_RO="${PRESSURE_VESSEL_FILESYSTEMS_RO:+$PRESSURE_VESSEL_FILESYSTEMS_RO:}$game_dir"
    report=$(bash "$root/linux/run.sh" --config)
    printf '%s\n' "$report"
    [[ $report != *'POLICY VIOLATION'* ]] || die 'Host configuration check failed'
    printf 'Config: %s\nGame:   %s (%s)\nSHVI:   %s\n' "$config" "$title" "$console" "$runtime"
    exit 0
fi

rm -f -- "$shvi/probe_status.txt"
logs=$runtime/logs
mkdir -p -- "$data" "$LARP_LINUX_CACHE" "$logs"
log=$logs/play-coop-$(date +%Y%m%d-%H%M%S)

args=(--console "$console")
stream_budget=$(cfg .launch.streamBudget)
if [[ -n $stream_budget ]]; then args+=(--stream-budget "$stream_budget"); fi
args+=(--)
if [[ $skip_intro != false ]]; then args+=(-skipToIIS); fi

echo "4PlayersCoop $(@jq@ -r .version "$root/PROVENANCE.json") for VODKA v@vodkaVersion@ (by @vyksav)"
echo 'Open Co-op Menu in-game with F8 or LB/L1 + D-pad Left (default controller shortcut)'
printf 'Game:   %s (%s)\nData:   %s\nLogs:   %s.out.log / %s.err.log\n' "$title" "$console" "$data" "$log" "$log"

started=$(date +%s)
status=0
bash "$root/linux/run.sh" "$title" -- "${args[@]}" \
    > >(tee -- "$log.out.log") 2> >(tee -- "$log.err.log" >&2) || status=$?
if [[ -f $shvi/shvi.log ]] && (($(stat -c %Y -- "$shvi/shvi.log") >= started)); then
    cp -- "$shvi/shvi.log" "$log.shvi.log"
fi
echo "Exited with code $status"
exit "$status"
