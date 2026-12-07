# Minimal Wayland desktop: sway + KDE apps (no Plasma/KWin).
{
  pkgs,
  lib,
  inputs,
  config,
  ...
}:

let
  # swaybar status line: display mode/refresh, SoC temperature, load averages, clock.
  statusLine = pkgs.writeShellScript "sway-status" ''
    while true; do
      mode=$(${pkgs.sway}/bin/swaymsg -t get_outputs -r | ${pkgs.jq}/bin/jq -r '.[0].current_mode | "\(.width)x\(.height)@\(.refresh / 1000 | round)Hz"')
      read -r milli < /sys/class/thermal/thermal_zone0/temp
      read -r one five fifteen _ < /proc/loadavg
      echo "$mode | $((milli / 1000))°C | load $one $five $fifteen | $(${pkgs.coreutils}/bin/date '+%a %b %-d %H:%M')"
      ${pkgs.coreutils}/bin/sleep 20
    done
  '';

  # hyprlock (works on sway): a clock and password box, so it is obvious the
  # session is locked rather than the display being off.
  lockConf = pkgs.writeText "hyprlock.conf" ''
    background {
      monitor =
      color = rgb(32, 32, 32)
    }
    label {
      monitor =
      text = $TIME
      font_size = 90
      position = 0, 120
      halign = center
      valign = center
    }
    input-field {
      monitor =
      size = 320, 52
      position = 0, -40
      halign = center
      valign = center
      fade_on_empty = false
      placeholder_text = Password
      fail_text = $PAMFAIL
    }
  '';
  # hyprlock stays in the foreground, so detach it: `swayidle -w` would
  # otherwise wait for the unlock and never power the display off.
  lockCmd = pkgs.writeShellScript "sway-lock" ''
    ${pkgs.hyprlock}/bin/hyprlock -c ${lockConf} --no-fade-in > /dev/null 2>&1 &
    ${pkgs.coreutils}/bin/sleep 1
  '';
in
{
  # Hosts can replace what runs to turn the displays back on after idle.
  imports = [
    {
      options.desktop.sway.wakeCommand = lib.mkOption {
        type = lib.types.str;
        default = ''swaymsg "output * power on"'';
        description = "swayidle resume command.";
      };
    }
  ];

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
    bindsym Mod4+Escape exec ${lockCmd}
    exec mako
    exec swayidle -w timeout 240 '${lockCmd}' timeout 300 'swaymsg "output * power off"' resume '${config.desktop.sway.wakeCommand}' before-sleep '${lockCmd}'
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
  security.pam.services.hyprlock = { };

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
