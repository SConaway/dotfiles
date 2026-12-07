# Minimal Wayland desktop: sway + KDE apps (no Plasma/KWin).
{
  pkgs,
  lib,
  inputs,
  ...
}:

let
  # swaybar status line: SoC temperature, load averages, clock.
  statusLine = pkgs.writeShellScript "sway-status" ''
    while true; do
      read -r milli < /sys/class/thermal/thermal_zone0/temp
      read -r one five fifteen _ < /proc/loadavg
      echo "$((milli / 1000))°C | load $one $five $fifteen | $(${pkgs.coreutils}/bin/date '+%a %b %-d %H:%M')"
      ${pkgs.coreutils}/bin/sleep 20
    done
  '';
in
{
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    extraPackages = with pkgs; [
      swaylock
      swayidle
      fuzzel
      alacritty
      foot
      mako
      grim
      slurp
      wl-clipboard
    ];
  };

  # Included by the stock sway config; only override what differs from it.
  environment.etc."sway/config.d/50-local.conf".text = ''
    bindsym --no-warn Mod4+Return exec alacritty
    bindsym --no-warn Mod4+d exec fuzzel
    bindsym Mod4+Escape exec swaylock -f -c 000000
    exec mako
    exec swayidle -w timeout 240 'swaylock -f -c 000000' timeout 300 'swaymsg "output * power off"' resume 'swaymsg "output * power on"' before-sleep 'swaylock -f -c 000000'
    exec ${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1
    bar bar-0 {
      status_command ${statusLine}
    }
  '';

  # Terminal apps (Terminal=true, e.g. btop) need to know what to open in.
  environment.etc."xdg/fuzzel/fuzzel.ini".text = ''
    [main]
    terminal=alacritty -e
  '';

  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd sway";
      user = "greeter";
    };
  };
  security.pam.services.swaylock = { };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;
  services.blueman.enable = true;

  services.gnome.gnome-keyring.enable = true;
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
    config.sway."org.freedesktop.impl.portal.FileChooser" = "kde";
  };

  qt = {
    enable = true;
    platformTheme = "kde";
    style = "breeze";
  };
  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.meslo-lg # used by alacritty.toml
    noto-fonts
    noto-fonts-color-emoji
  ];

  programs.firefox.enable = true;
  environment.systemPackages =
    # KDE System Settings comes in with the Qt theme but is blank without
    # Plasma, so hide its launcher entries.
    map
      (
        name:
        lib.hiPrio (
          pkgs.writeTextDir "share/applications/${name}.desktop" ''
            [Desktop Entry]
            Type=Application
            Name=System Settings
            NoDisplay=true
          ''
        )
      )
      [
        "systemsettings"
        "kdesystemsettings"
      ]
    ++ (with pkgs; [
      bitwarden-desktop
      pavucontrol
      gh
    ])
    ++ (with pkgs.kdePackages; [
      dolphin
      kate
      okular
      gwenview
      ark
      breeze-icons
      qtwayland
    ]);
}
