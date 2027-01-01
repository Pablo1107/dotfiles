{ modulesPath, config, lib, pkgs, pkgs-unstable, packages, ... }:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    (modulesPath + "/profiles/qemu-guest.nix")
    ./disk-config.nix
  ];

  personal.syncthing.enable = true;
  personal.immich.enable = true;
  personal.homepage-dashboard.enable = false;
  personal.ddns.enable = true;
  personal.nix.enable = true;
  personal.reverse-proxy.enable = true;
  # personal.clone-dotfiles.enable = true;
  personal.vm.enable = true;
  personal.cockpit.enable = false;
  personal.transmission.enable = true;
  personal.audio.enable = true;
  personal.users.enable = true;
  personal.console.enable = true;
  personal.avahi.enable = true;
  personal.localization.enable = true;
  personal.copySystemConfiguration.enable = true;
  # personal.git-server.enable = true;
  personal.grocy.enable = true;
  personal.wireguard.enable = true;
  personal.ilv-map.enable = true;
  personal.vaultwarden.enable = true;
  personal.attic.enable = false;
  personal.classquiz.enable = false;
  personal.ai.enable = true;
  personal.hoarder.enable = true;
  personal.gaming.enable = true;
  personal.game-sandbox.enable = true;
  personal.dawarich.enable = false;
  personal.adventurelog.enable = false;
  personal.paisa.enable = false;
  personal.samba.enable = true;
  personal.nvidia.enable = true;
  personal.steam-headless.enable = false;
  personal.openiscsi.enable = true;
  personal.free-games-claimers.enable = false;
  personal.super-productivity.enable = true;
  personal.minecraft-servers.enable = false;
  personal.nh.enable = true;
  personal.gatus.enable = true;
  personal.ups.enable = false;
  personal.radicle.enable = true;

  # CachyOS's signed systemd-boot, needed to boot the signed EAC kernel
  boot.loader.systemd-boot.enable = true;
  cachyos-eac.enableBootloader = true;

  nix.settings = {
    substituters = [ "https://cache.lantian.pub/lantian" ];
    trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };

  # unstable's latest kernel with PengVIn's patched Nouveau, for NVK on the
  # 3090 (no NVIDIA driver, so no CUDA): see modules/nixos/nvidia.nix
  specialisation.nouveau.configuration = {
    personal.nvidia.nouveau = true;
    # xone doesn't build against 7.4
    hardware.xone.enable = lib.mkForce false;
    # vbox modules from our nixpkgs, to match its virtualbox module and package
    boot.kernelPackages = pkgs-unstable.linuxPackages_latest.extend (kself: _: {
      virtualbox = kself.callPackage "${pkgs.path}/pkgs/os-specific/linux/virtualbox" {
        virtualbox = pkgs.virtualboxHardened;
      };
    });
    boot.loader.systemd-boot.sortKey = "nixos-nouveau";
  };

  # Boot "eac-gaming" from the boot menu only when playing EAC games
  specialisation.eac-gaming.configuration = { config, ... }: {
    cachyos-eac.enable = true;
    # list these entries after all the plain generations instead of mixed in
    # with them (the EAC kernel's higher version sorts it above its parent)
    boot.loader.systemd-boot.sortKey = "nixos-eac-gaming";
    services.easyanticheat-eos = {
      enable = true;
      authorizedUsers = [ "pablo" ];
    };
    environment.systemPackages = [ packages.epic-games-launcher ];

    # the signed kernel only accepts the official nvidia/r8125/zfs modules
    hardware.nvidia.package = lib.mkForce config.boot.kernelPackages.nvidiaPackages.legacy_580;
    hardware.nvidia.open = lib.mkForce false;
    virtualisation.virtualbox.host.enable = lib.mkForce false;
    programs.droidcam.enable = lib.mkForce false;
    hardware.xpadneo.enable = lib.mkForce false;
    hardware.xone.enable = lib.mkForce false;

    # cpupower builds from the kernel src, which is a prebuilt .pkg.tar.zst here
    powerManagement.cpuFreqGovernor = lib.mkForce null;
    boot.kernelParams = [ "cpufreq.default_governor=performance" ];
  };

  # boot.kernelPatches = [
  #   {
  #     name = "rdtsc";
  #     patch = ../../patches/rdtsc.patch;
  #   }
  # ];

  boot.extraModprobeConfig = ''
    # fix the F* keys on the Air75
    options hid_apple fnmode=0
  '';

  services.beesd.filesystems = {
    data = {
      spec = "/data";
      hashTableSizeMB = 2048;
      verbosity = "crit";
      extraOptions = [ "--loadavg-target" "5.0" ];
    };
  };

  programs.droidcam.enable = true;

  # Xbox controllers over USB and the Xbox Wireless Adapter
  hardware.xone.enable = true;

  services.davfs2.enable = true;

  programs.java.enable = true;

  # personal.jovian.enable = true;
  # personal.access-point = {
  #   enable = false;
  # };

  programs.niri.enable = true;

  hardware.graphics.enable = true;

  services.flatpak.enable = true;

  virtualisation.docker.package = pkgs.docker_29;
  virtualisation.docker.rootless = {
    enable = true;
    package = pkgs.docker_29;
    setSocketVariable = true;
  };

  virtualisation.virtualbox.host.enable = true;
  virtualisation.virtualbox.host.enableExtensionPack = true;
  users.extraGroups.vboxusers.members = [ "pablo" ];
  services.guacamole-server = {
    enable = true;
    host = "0.0.0.0";
    port = 4822;
  };

  services.fwupd.enable = true;

  services.gvfs.enable = true;

  hardware.bluetooth.enable = true; # enables support for Bluetooth
  hardware.bluetooth.powerOnBoot = true; # powers up the default Bluetooth controller on boot

  boot.loader.grub = {
    # no need to set devices, disko will add all devices that have a EF02 partition to the list already
    # devices = [ ];
    efiSupport = true;
    efiInstallAsRemovable = true;
  };

  # builds enchilada (aarch64): its camera module swaps libcamera with replaceDependencies,
  # which builds aarch64 derivations at evaluation time
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  networking.wireless.iwd.enable = true;
  networking.firewall.enable = false;
  services.openssh = {
    enable = true;
    ports = [ 22 2205 ];
    settings = {
      PasswordAuthentication = false;
    };
  };
  services.fail2ban = {
    enable = false;
    maxretry = 1;
    ignoreIP = [
      "192.168.0.0/16"
      "192.168.1.0/16"
    ];
    bantime = "1w";
  };

  environment.systemPackages = with pkgs; map lib.lowPrio [
    curl
    gitMinimal
    killall
    man-pages
    man-pages-posix
    gnome-software
    (wrapWine {
      name = "wrapWine";
      is64bits = true;
      tricks = [
        "dxvk"
        "xact"
        "xinput"
        "vcrun2022"
        "vkd3d"
        "corefonts"
        "win10"
        "mfc42"
        "vcrun6sp6"
        "corefonts"
      ];
    })
    packages.somewm
    packages.more-of-dots
    packages.lichii
    shortix
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-ugly
    gst_all_1.gst-libav
    pkgs-unstable.discord
  ];

  services.xserver.desktopManager.xterm.enable = true;

  programs.appimage = {
    enable = true;
    binfmt = true;
    package = pkgs.appimage-run.override {
      extraPkgs = pkgs: with pkgs; [
        # libsForQt5.full
        # wine's schannel (EAC bootstrapper under proton) dlopens libgnutls
        gnutls
      ];
    };
  };

  programs.sway = {
    enable = true;
  };
  programs.dconf.enable = true;
  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
  };
  users.users.pablo.extraGroups = [ "wireshark" ];

  security.polkit.enable = true;
  systemd = {
    user.services.polkit-gnome-authentication-agent-1 = {
      description = "polkit-gnome-authentication-agent-1";
      wantedBy = [ "graphical-session.target" ];
      wants = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
          Type = "simple";
          ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
          Restart = "on-failure";
          RestartSec = 1;
          TimeoutStopSec = 10;
        };
    };
  };

  programs.zsh.enable = true;


  system.stateVersion = "24.05";
}
