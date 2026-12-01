# Per-game Steam sandbox (bubblewrap). Use as a Steam launch option:
#
#   STEAM_SANDBOX_APPID=1313140 \
#   STEAM_SANDBOX_LIBRARY=/games/SteamLibrary \
#   STEAM_SANDBOX_GAME_DIR="/games/SteamLibrary/steamapps/common/Cult of the Lamb" \
#   STEAM_SANDBOX_PROTON_DIR="/games/SteamLibrary/steamapps/common/Proton - Experimental" \
#   steam-game-sandbox %command%
#
# Optional:
#   STEAM_SANDBOX_NET=1        share the host network (default: offline, loopback only)
#   STEAM_SANDBOX_GAME_RW=1    mount the game directory read-write (default: read-only)
#   STEAM_SANDBOX_EXTRA_RO=a:b extra read-only paths (colon separated)
#   STEAM_SANDBOX_EXTRA_RW=a:b extra read-write paths (colon separated)
#   STEAM_SANDBOX_DEBUG=1      print the bwrap command line before running

: "${STEAM_SANDBOX_APPID:?Set STEAM_SANDBOX_APPID}"
: "${STEAM_SANDBOX_GAME_DIR:?Set STEAM_SANDBOX_GAME_DIR}"
: "${STEAM_SANDBOX_PROTON_DIR:?Set STEAM_SANDBOX_PROTON_DIR}"
: "${STEAM_SANDBOX_LIBRARY:?Set STEAM_SANDBOX_LIBRARY}"

shopt -s nullglob

APPID="$STEAM_SANDBOX_APPID"
HOME_DIR="$HOME"
LIBRARY="$STEAM_SANDBOX_LIBRARY"
GAME="$(realpath -e "$STEAM_SANDBOX_GAME_DIR")"
PROTON="$(realpath -e "$STEAM_SANDBOX_PROTON_DIR")"
STEAM_ROOT="${STEAM_COMPAT_CLIENT_INSTALL_PATH:-$HOME/.local/share/Steam}"

COMPAT="$LIBRARY/steamapps/compatdata/$APPID"
SHADER="$LIBRARY/steamapps/shadercache/$APPID"
mkdir -p "$COMPAT" "$SHADER"

# bwrap starts from an empty tmpfs root; only the paths bound below exist.
BWRAP=(
  --die-with-parent
  --new-session
  --unshare-user
  --unshare-pid
  --unshare-uts
  --hostname game-sandbox
  --cap-drop ALL

  --proc /proc
  --dev /dev

  # Scratch storage; the real home directory is never exposed.
  --tmpfs "$HOME_DIR"
  --tmpfs /tmp
)

if [[ "${STEAM_SANDBOX_NET:-0}" != 1 ]]; then
  BWRAP+=(--unshare-net)
fi

# Create every component of a destination path inside the sandbox.
ensure_dir() {
  local current="" part
  local -a parts
  IFS='/' read -ra parts <<< "$1"
  for part in "${parts[@]}"; do
    [[ -z "$part" ]] && continue
    current="$current/$part"
    BWRAP+=(--dir "$current")
  done
}

bind_ro() {
  local src
  src="$(realpath -e "$1")"
  ensure_dir "$2"
  BWRAP+=(--ro-bind "$src" "$2")
}

bind_rw() {
  local src
  src="$(realpath -e "$1")"
  ensure_dir "$2"
  BWRAP+=(--bind "$src" "$2")
}

# Minimal read-only system root: code and config only, no /home, /var, /mnt...
# Symlinks (e.g. /bin, /run/current-system) are recreated rather than followed.
for path in \
  /nix /usr /bin /sbin /lib /lib32 /lib64 /opt /etc /sys \
  /run/current-system /run/opengl-driver /run/opengl-driver-32 /run/udev
do
  if [[ -L "$path" ]]; then
    ensure_dir "$(dirname "$path")"
    BWRAP+=(--symlink "$(readlink "$path")" "$path")
  elif [[ -e "$path" ]]; then
    bind_ro "$path" "$path"
  fi
done

# Only this game's data.
if [[ "${STEAM_SANDBOX_GAME_RW:-0}" == 1 ]]; then
  bind_rw "$GAME" "$GAME"
else
  bind_ro "$GAME" "$GAME"
fi
bind_rw "$COMPAT" "$COMPAT"
bind_rw "$SHADER" "$SHADER"

# Proton must be executable but not writable.
bind_ro "$PROTON" "$PROTON"

# Steam Linux Runtime containers.
for runtime in \
  "$LIBRARY/steamapps/common/SteamLinuxRuntime_sniper" \
  "$LIBRARY/steamapps/common/SteamLinuxRuntime_soldier" \
  "$LIBRARY/steamapps/common/SteamLinuxRuntime"
do
  if [[ -d "$runtime" ]]; then
    bind_ro "$runtime" "$runtime"
  fi
done

# Steam client runtime libraries.
if STEAM_ROOT="$(realpath -e "$STEAM_ROOT" 2>/dev/null)"; then
  for runtime in ubuntu12_32 ubuntu12_64; do
    if [[ -d "$STEAM_ROOT/$runtime" ]]; then
      bind_ro "$STEAM_ROOT/$runtime" "$STEAM_ROOT/$runtime"
    fi
  done
fi

# GPU and controller devices.
for device in /dev/dri /dev/nvidia* /dev/input /dev/hidraw* /dev/uinput; do
  if [[ -e "$device" ]]; then
    ensure_dir "$(dirname "$device")"
    BWRAP+=(--dev-bind "$device" "$device")
  fi
done

# Selected desktop session sockets.
if [[ -n "${XDG_RUNTIME_DIR:-}" ]]; then
  RUNTIME="$XDG_RUNTIME_DIR"
  BWRAP+=(--tmpfs "$RUNTIME")

  for socket in \
    "$RUNTIME/${WAYLAND_DISPLAY:-wayland-0}" \
    "$RUNTIME/pipewire-0" \
    "$RUNTIME/pulse/native" \
    "$RUNTIME/bus"
  do
    if [[ -S "$socket" ]]; then
      ensure_dir "$(dirname "$socket")"
      BWRAP+=(--bind "$socket" "$socket")
    fi
  done
fi

# X11 (XWayland) support. The auth cookie lives in $HOME, which is hidden.
if [[ -d /tmp/.X11-unix ]]; then
  bind_ro /tmp/.X11-unix /tmp/.X11-unix
fi
if [[ -n "${XAUTHORITY:-}" && -f "$XAUTHORITY" ]]; then
  bind_ro "$XAUTHORITY" "$XAUTHORITY"
fi

# User-specified extras.
IFS=: read -ra extra_ro <<< "${STEAM_SANDBOX_EXTRA_RO:-}"
for path in "${extra_ro[@]}"; do
  [[ -n "$path" ]] && bind_ro "$path" "$path"
done
IFS=: read -ra extra_rw <<< "${STEAM_SANDBOX_EXTRA_RW:-}"
for path in "${extra_rw[@]}"; do
  [[ -n "$path" ]] && bind_rw "$path" "$path"
done

if [[ "${STEAM_SANDBOX_DEBUG:-0}" == 1 ]]; then
  printf 'Game directory: %s\nProton directory: %s\nCompat prefix: %s\n' "$GAME" "$PROTON" "$COMPAT" >&2
  printf 'bwrap'; printf ' %q' "${BWRAP[@]}" -- "$@"; printf '\n'
fi >&2

exec bwrap "${BWRAP[@]}" -- "$@"
