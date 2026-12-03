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
    ../../modules/desktop-sway.nix
    inputs.agenix.nixosModules.default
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

  # Gentler Pi 5 fan curve (stock: 50/60/67.5/75 C). Temps in millidegrees,
  # speeds are PWM 0-255. The SoC starts throttling at 80 C.
  hardware.raspberry-pi.config.all.base-dt-params =
    lib.mapAttrs
      (_: value: {
        enable = true;
        inherit value;
      })
      {
        fan_temp0 = 60000;
        fan_temp0_hyst = 5000;
        fan_temp0_speed = 60;
        fan_temp1 = 67500;
        fan_temp1_hyst = 5000;
        fan_temp1_speed = 100;
        fan_temp2 = 72500;
        fan_temp2_hyst = 5000;
        fan_temp2_speed = 160;
        fan_temp3 = 77500;
        fan_temp3_hyst = 5000;
        fan_temp3_speed = 250;
      };

  zramSwap.enable = true;
  services.tailscale.enable = true;

  environment.systemPackages = with pkgs; [
    bluez
    raspberrypi-eeprom
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
  ];

  # system.stateVersion = "23.11";
}
