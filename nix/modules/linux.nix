{ config, pkgs, ... }:

{
  imports = [ ./shared.nix ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/Los_Angeles";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  programs.zsh.enable = true;

  # Run generic Linux binaries, such as the tools Mason installs for nvim.
  programs.nix-ld.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.steven = {
    isNormalUser = true;
    description = "steven";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    # Packages moved to shared.nix
    openssh.authorizedKeys.keys = [
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAxX0uqO5Oec1ibVrS89ZfkD4xWP9mLaPkcSTUyhtNDoOOf0p9HaR8Dhu6/SiO+LCfvnMn/8FfAEOkjfkxQYstDsGi6qXVarE4sX7R+Z0p0RbvCdmBNaQwdEtHhNFCpV7wT1lK9pWm5SufuLiCE3zGdgHhpjvIAX8wD3TDU6KT8Dtc2HBBNR2BzrCRsWgGvFD3YAj2agQKnR3cpZdtPsionCn57gVXQ1arj2DV+3ocr5jK1NcnTunoeb+DWMT6sB/QN2AdsAI76sefiAEjf0Ww7jpyM0MFE81QZtM3ZFxYlrsftwBA8rtgurqSZD8e/8An6LvxctPouEz3o8JY6YCVNRAXZAh6ibk4OmpWr61ce6PN4kRDYwH7VjVadiGU9VhlBGEpncEOHc6vumMo7ZUqzX2o+QJ+oaLPwp7cHVjHGKIrbcQq2kW7Gnv7mphqYnKCwPGsVN+MX/cYND/kQ2GBXIk4YhoD7lIWGKLefPmrbMdLzyIWmXwPr7oFthc/6Rpr2FlgntVHLLiL8UkUTE0me9d8UbYhl6sHFTgj2xu5nM4HOUbAx9/sniLJtk7TbKH96v0kCHtoYG5fmZD7FEJUJN/ECzEmYEqQV1V72m18o2z47OPJfNxZ61Obwk/j8jwxUAUZwSA1dAaVcWYPR1D2JbxdKfptTCpy1kyCw9PCSnkgpW1WVW/4BEsOWVZribDXKz8CYLfltQvSLbDizFeyjOYJEZ4TQyX/3iT+jnnOCFcHG/etoRzfAX7spuGQReG82d2ezVBuUHHboO/8gKq/W83rYcXu3WXfe89Lx7soQEbLdDPifax+4WdNCAFeLH/wJ3eHzeEORKCpYkVGHj5Bamb/9NW17s0HKV851o59qqGIwbrveEq8wG3yrAt1aTI8idbAwdvEVLAPGWivEdb8LAlxt6B4KAL/NWCruwe4j34mkgOvLcwrDzjEx6t4MpjsrwvNn4Z2wzsdb+ZJoBabcYP3TYzeVo1kM5//PxdX8OX1paOnz4PuCNROsEOk90FY4M4ROEO3CFDJGxgzjY4o2d1j5EhFz3vAH2dsGvHq4fAbAxTX49pHpUWVe2qwpVhsjuA8rV/0PfjIE5An4+zcEmei1Zghlo+EzydL68f/dWuWjtwauO8ucDi3PcWusRvD3hz6cTyNMZIaaZApgN1G/IMvIO1eIOHC96mXHV1f2XoBan9jUG0LXr6zSk84F8o9By/nxhB8E/RHAEloviFRTEt3yyRcCjdWolfNYZqS7/ra10+ZECzEpd0iP2JDRMRyM/GFvDiJxOcUULQQIoYPh1MGPcH/gCPb84VKvZt6zu3Kn3M9CWu03SRti7VaPCMrZZxI8aQY3+DAlFRgz/SD846pKXwG1xREJHydAYQB1d4YsQWJ2e+UM9HokxTRuwUy9wMTTO/Kec3bR2USD9CogopvZMtp8I/Rqev03U7JGT2gza2NXVNY49XQcU67qVB0QSKSbzbZsGG9cHumOcYrHUvz2bPhw09byqJYYI7j2MILLT2jX3sE7d3PPbGuDqzBn91JnrGMYU/imsBKj3UF21RZgMcqB6MEqi8UwPgA5a2nZl3a+bfm0ftBkJR/lXg3zSDlbeieY95hEIwf5SgCSgTpPp0hO9fgVhxlRIE9Jb8r3xlUBwpCboew+ytFL9s8hH79nexJgGTkbTBxPowqT5n60K3YBBV+5OUnEu3V9Q3efZvIo5WxNt0JbBYg8k/f0LmmnXVk9YuQU1D/LdRvcrZEC5LJ0dy6fXmBhAujG+oeyz8QXuArF1jZGrhu9jlY"
    ];
    shell = pkgs.zsh;
  };

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = false;
  # NixOS defaults this to true, which still exposes PAM password prompts.
  services.openssh.settings.KbdInteractiveAuthentication = false;

  # Enable AppImage support
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # Allow passwordless sudo for wheel group (fixes deployment automation)
  security.sudo.wheelNeedsPassword = false;

  # Allow wheel users to manage nix (fixes 'untrusted user' warnings)
  nix.settings.trusted-users = [
    "root"
    "@wheel"
    "steven"
  ];

  # Updates are deployed with colmena; the channel-based autoUpgrade (no flake set) drifted from it.
  system.autoUpgrade.enable = false;

  # Nix Garbage Collection
  nix.gc = {
    automatic = true;
    options = "--delete-older-than 7d";
    dates = "daily";
  };

  documentation.nixos.enable = true;
  documentation.man.cache.enable = true;

  system.stateVersion = "25.05";
}
