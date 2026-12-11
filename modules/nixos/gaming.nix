{ config, options, lib, myLib, pkgs, ... }:

# for running steam remote play together
# steam -pipewire

with lib;
with myLib;

let
  cfg = config.personal.gaming;
  # nginxCfg = config.personal.reverse-proxy;
in
{
  options.personal.gaming = {
    enable = mkEnableOption "gaming";

    qcow2Path = mkOption {
      type = types.str;
      default = "/var/lib/libvirt/images/games.qcow2";
      description = "Path to your QCOW2 image";
    };
  };

  config = mkIf cfg.enable {
    boot.kernelModules = [
      "nbd"
    ];

    environment.systemPackages = with pkgs; [
      (lutris.override {
        extraLibraries = pkgs: [
          libgudev
          speex
          libvdpau
          libusb1
          gst_all_1.gst-plugins-bad
        ];
        extraPkgs = pkgs: [
          wineWow64Packages.waylandFull
          pango
        ];
      })
      wineWow64Packages.waylandFull
      heroic
      yuzu
      protonup-qt
    ];
    programs.steam = {
      enable = true;
      package = (pkgs.steam.override {
        extraPkgs = pkgs: with pkgs; [
          freetype
          libGLU
          # libsForQt5.qt5.qtbase
          SDL2
          # SteamVR's bundled Qt xcb plugin links against these
          libsm
          libice
          # vrwebhelper (CEF) needs these
          nss
          nspr
          # ALVR's driver_alvr_server.so links against this
          libvdpau
        ];
        extraLibraries = pkgs: with pkgs; [
          freetype
          libGLU
          # libsForQt5.qt5.qtbase
          SDL2
          # SteamVR's bundled Qt xcb plugin links against these
          libsm
          libice
          # vrwebhelper (CEF) needs these
          nss
          nspr
          # ALVR's driver_alvr_server.so links against this
          libvdpau
        ];
      });
      gamescopeSession = {
        enable = true;
      };
    };
    programs.alvr.enable = true;

    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
# List by default
        zlib
          zstd
          stdenv.cc.cc
          curl
          openssl
          attr
          libssh
          bzip2
          libxml2
          acl
          libsodium
          util-linux
          xz
          systemd

# My own additions
          libxcomposite
          libxtst
          libxrandr
          libxext
          libx11
          libxfixes
          libGL
          libva
          pipewire
          libxcb
          libxdamage
          libxshmfence
          libxxf86vm
          libelf

# Required
          glib
          gtk2

# Inspired by steam
# https://github.com/NixOS/nixpkgs/blob/master/pkgs/by-name/st/steam/package.nix#L36-L85
          networkmanager
          vulkan-loader
          libgbm
          libdrm
          libxcrypt
          coreutils
          pciutils
          zenity
# glibc_multi.bin # Seems to cause issue in ARM

# # Without these it silently fails
          libxinerama
          libxcursor
          libxrender
          libxscrnsaver
          libxi
          libsm
          libice
          # gnome2.GConf
          nspr
          nss
          cups
          libcap
          SDL2
          libusb1
          dbus-glib
          ffmpeg
# Only libraries are needed from those two
          libudev0-shim

# needed to run unity
          gtk3
          icu
          libnotify
          gsettings-desktop-schemas
# https://github.com/NixOS/nixpkgs/issues/72282
# https://github.com/NixOS/nixpkgs/blob/2e87260fafdd3d18aa1719246fd704b35e55b0f2/pkgs/applications/misc/joplin-desktop/default.nix#L16
# log in /home/leo/.config/unity3d/Editor.log
# it will segfault when opening files if you don’t do:
# export XDG_DATA_DIRS=/nix/store/0nfsywbk0qml4faa7sk3sdfmbd85b7ra-gsettings-desktop-schemas-43.0/share/gsettings-schemas/gsettings-desktop-schemas-43.0:/nix/store/rkscn1raa3x850zq7jp9q3j5ghcf6zi2-gtk+3-3.24.35/share/gsettings-schemas/gtk+3-3.24.35/:$XDG_DATA_DIRS
# other issue: (Unity:377230): GLib-GIO-CRITICAL **: 21:09:04.706: g_dbus_proxy_call_sync_internal: assertion 'G_IS_DBUS_PROXY (proxy)' failed

# Verified games requirements
          libxt
          libxmu
          libogg
          libvorbis
          SDL
          SDL2_image
          glew_1_10
          libidn
          tbb

# Other things from runtime
          flac
          freeglut
          libjpeg
          libpng
          libpng12
          libsamplerate
          libmikmod
          libtheora
          libtiff
          pixman
          speex
          SDL_image
          SDL_ttf
          SDL_mixer
          SDL2_ttf
          SDL2_mixer
          libappindicator-gtk2
          libdbusmenu-gtk2
          libindicator-gtk2
          libcaca
          libcanberra
          libgcrypt
          libvpx
          librsvg
          libxft
          libvdpau
# ...
# Some more libraries that I needed to run programs
          pango
          cairo
          atk
          gdk-pixbuf
          fontconfig
          freetype
          dbus
          alsa-lib
          expat
# for blender
          libxkbcommon

          libxcrypt-legacy # For natron
          libGLU # For natron

# Appimages need fuse, e.g. https://musescore.org/fr/download/musescore-x86_64.AppImage
          fuse
          e2fsprogs
          ];
    };

    # programs.nix-ld = {
    #   enable = true;
    #   libraries = with pkgs; [
    #     openldap24
    #     libGLU
    #   ] ++ (pkgs.steam-run.fhsenv.args.multiPkgs pkgs);
    # };

    # needed for gamescope
    boot.kernelParams = [ "nvidia-drm.modeset=1" ];
    programs.gamescope = {
      enable = true;
      capSysNice = true;
    };

    systemd.services.qemu-nbd-connect = {
      description = "Connect QCOW2 file using qemu-nbd";
      unitConfig = {
        # Make sure this service is started before the mount
        # Before = [ "shared.mount" ];
        # After = [ "local-fs.target" ];
        DefaultDependencies = false;
      };
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.qemu-utils}/bin/qemu-nbd --connect=/dev/nbd0 ${cfg.qcow2Path}";
        ExecStop = "${pkgs.qemu-utils}/bin/qemu-nbd --disconnect /dev/nbd0";
        RemainAfterExit = true;
        DefaultDependencies = false;
      };

      bindsTo = [ "shared.mount" ];
      partOf = [ "shared.mount" ];
    };

    boot.supportedFilesystems = [ "ntfs" ];

    systemd.mounts = [
      {
        description = "Mount QCOW2 NTFS partition";
        requires = [ "qemu-nbd-connect.service" ];
        after = [ "qemu-nbd-connect.service" ];
        what = "/dev/nbd0p2";
        where = "/shared";
        type = "ntfs";
        options = "defaults,uid=1000,gid=100";
        wantedBy = [ "multi-user.target" ];
      }
    ];

    hardware.xpadneo.enable = true;

    hardware.bluetooth.settings = {
      General = {
        Privacy = "device";
        JustWorksRepairing = "always";
        Class = "0x000100";
        FastConnectable = true;
        ClassicBondedOnly = false;
        UserspaceHID = false;
        LEAutoSecurity = false;
      };
    };

    services.joycond.enable = true;

    boot = {
      extraModulePackages = with config.boot.kernelPackages; [ xpadneo ];
      extraModprobeConfig = ''
        options bluetooth disable_ertm=Y
      '';
    };

    # vr
    services.wivrn = {
      enable = false;
      openFirewall = true;

      highPriority = true;

      # Write information to /etc/xdg/openxr/1/active_runtime.json, VR applications
      # will automatically read this and work with WiVRn (Note: This does not currently
      # apply for games run in Valve's Proton)
      # defaultRuntime = true; removed recently

      # Run WiVRn as a systemd service on startup
      autoStart = true;

      # If you're running this with an nVidia GPU and want to use GPU Encoding (and don't otherwise have CUDA enabled system wide), you need to override the cudaSupport variable.
      package = (pkgs.wivrn.override { cudaSupport = true; });

      # You should use the default configuration (which is no configuration), as that works the best out of the box.
      # However, if you need to configure something see https://github.com/WiVRn/WiVRn/blob/master/docs/configuration.md for configuration options and https://mynixos.com/nixpkgs/option/services.wivrn.config.json for an example configuration.
      config.enable = false;
      config.json = {
        bitdepth = 8;
        scale = 0.5;
        bitrate = 80 * 1000000; # 80 Mbps
        encoders = [
          {
            encoder = "nvenc";
            codec = "hevc";
            width = 1.0;
            height = 1.0;
            offset_x = 0.0;
            offset_y = 0.0;
          }
        ];
        application = [ pkgs.wlx-overlay-s ];
      };
    };
  };
}
