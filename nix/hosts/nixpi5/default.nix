{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:

{
  imports = [
    ../../modules/linux.nix
    ../../modules/nvim.nix
    ../../modules/desktop-sway.nix
    ../../modules/bootvine.nix
    ./sway.nix
    inputs.agenix.nixosModules.default
    ../../modules/agenix-pq.nix
  ];

  networking.hostName = "nixpi5";

  networking.networkmanager.enable = lib.mkForce false;
  age.secrets.wifi-psk = {
    file = ../../secrets/nixpi5/wifi-psk.age;
    # wpa_supplicant runs unprivileged (hardening) and must be able to read it.
    owner = "wpa_supplicant";
    group = "wpa_supplicant";
  };

  networking.wireless = {
    enable = true;
    interfaces = [ "wld0" ];
    secretsFile = config.age.secrets.wifi-psk.path;
    # Prefer 5 GHz: the router's other radio has rejected association at boot
    # (status_code=16), after which wpa_supplicant sits silent until restarted.
    # The plain entry is the fallback for when 5 GHz is not there.
    networks."MyFi-5GHz" = {
      ssid = "MyFi";
      pskRaw = "ext:WIFI_PSK";
      priority = 10;
      extraConfig = "freq_list=5180 5200 5220 5240 5260 5280 5300 5320 5500 5520 5540 5560 5580 5600 5620 5640 5660 5680 5700 5720 5745 5765 5785 5805 5825";
    };
    networks."MyFi".pskRaw = "ext:WIFI_PSK";
  };

  # modules/linux.nix picks linuxPackages_latest; the Pi 5 needs the vendor kernel.
  boot.kernelPackages = lib.mkForce pkgs.linuxPackages_rpi5;

  # "kernelboot" (the default) is deprecated upstream.
  boot.loader.raspberry-pi.bootloader = "kernel";

  # modules/linux.nix enables systemd-boot; the Pi uses nixos-raspberrypi's loader.
  boot.loader = {
    systemd-boot.enable = lib.mkForce false;
    efi.canTouchEfiVariables = lib.mkForce false;
    grub.enable = lib.mkForce false;
  };

  # The SD card is small: keep fewer old generations than modules/linux.nix does.
  nix.gc.options = lib.mkForce "--delete-older-than 1d";

  fileSystems."/" = {
    device = "/dev/disk/by-label/NIXPI_ROOT";
    fsType = "ext4";
    options = [ "noatime" ];
  };

  # Where the Pi bootloader installs kernels/config.txt (on the SD card).
  fileSystems."/boot/firmware" = {
    device = "/dev/disk/by-label/NIXPI_FW";
    fsType = "vfat";
    options = [
      "noatime"
      "umask=0077"
    ];
  };

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 4096;
    }
  ];

  hardware.enableRedistributableFirmware = true;

  # Supply is capable but does not negotiate 5A: lift the USB current limit.
  # USB *boot* also needs PSU_MAX_CURRENT=5000 in the bootloader EEPROM
  # (set once with rpi-eeprom-config; not managed here).
  hardware.raspberry-pi.config.all.options.usb_max_current_enable = {
    enable = true;
    value = 1;
  };

  # Pi 5 fan curve, starting at 60 C since it rarely idles below that. Temps in millidegrees, speeds are
  # PWM 0-255; this fan needs at least 12 to start from stopped, 20 is about
  # 700 RPM and 80 about 3800. The SoC starts throttling at 80 C.
  # Keep the steps small: a big jump at the top makes the fan cycle under load.
  # Also the red power LED: the kernel leaves it off by default. A heartbeat
  # shows the kernel is alive (it stops if the kernel hangs) and speeds up with
  # load.
  hardware.raspberry-pi.config.all.base-dt-params =
    lib.mapAttrs
      (_: value: {
        enable = true;
        inherit value;
      })
      {
        fan_temp0 = 60000;
        fan_temp0_hyst = 5000;
        fan_temp0_speed = 75;
        fan_temp1 = 65000;
        fan_temp1_hyst = 5000;
        fan_temp1_speed = 100;
        fan_temp2 = 70000;
        fan_temp2_hyst = 5000;
        fan_temp2_speed = 130;
        fan_temp3 = 75000;
        fan_temp3_hyst = 5000;
        fan_temp3_speed = 175;
        # pwr_led_trigger = "heartbeat";
      };

  # The brcmfmac firmware can wedge after the router reboots or deauths us
  # (journal: "brcmf_set_channel ... fail, reason -52", then wpa_supplicant goes
  # silent and wld0 never comes back). Neither unit crashes, so Restart= cannot
  # help; instead poll for an IPv4 address and escalate:
  #   3 failed checks: restart wpa_supplicant + dhcpcd
  #   6 failed checks: also reload the brcmfmac driver, then repeat.
  systemd.services.wifi-watchdog = {
    description = "Recover wld0 when Wi-Fi stays down";
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "wifi-watchdog";
      RuntimeDirectoryPreserve = "yes";
    };
    path = with pkgs; [
      iproute2
      gnugrep
      kmod
      systemd
    ];
    script = ''
      state=/run/wifi-watchdog/fails
      n=$(cat "$state" 2>/dev/null || echo 0)
      if ip -4 addr show dev wld0 2>/dev/null | grep -q 'inet '; then
        echo 0 > "$state"
        exit 0
      fi
      n=$((n + 1))
      echo "$n" > "$state"
      echo "wld0 has no IPv4 address (check $n)"
      case $((n % 6)) in
        3)
          echo "restarting wpa_supplicant and dhcpcd"
          systemctl restart wpa_supplicant-wld0.service dhcpcd.service
          ;;
        0)
          echo "reloading brcmfmac"
          systemctl stop wpa_supplicant-wld0.service
          modprobe -r brcmfmac_cyw brcmfmac || true
          modprobe brcmfmac
          sleep 5
          systemctl restart wpa_supplicant-wld0.service dhcpcd.service
          ;;
      esac
    '';
  };
  systemd.timers.wifi-watchdog = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      # A normal boot has an address within ~25s, so this restarts at ~80s.
      OnBootSec = "40s";
      OnUnitActiveSec = "20s";
      AccuracySec = "1s"; # the 1min default would stretch these intervals
    };
  };

  # Rootless Docker: the daemon runs as a user service under steven, so
  # containers never get root on the host. setSocketVariable exports
  # DOCKER_HOST=unix://$XDG_RUNTIME_DIR/docker.sock for login sessions.
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  zramSwap.enable = true;
  services.tailscale.enable = true;

  environment.systemPackages = with pkgs; [
    bluez
    # From unstable: the pinned raspberrypi nixpkgs lags (2.3.2 vs 2.4.2).
    inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.orca-slicer
    raspberrypi-eeprom
    docker-compose
    uv
    bun
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop
  ];

  # system.stateVersion = "23.11";
}
