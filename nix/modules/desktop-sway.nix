# Minimal Wayland desktop: sway + KDE apps (no Plasma/KWin).
{
  pkgs,
  lib,
  inputs,
  config,
  ...
}:

let
  # swaybar status line: display mode/refresh and scale, SoC temperature, load
  # averages, clock. Send it USR1 to redraw immediately.
  statusLine = pkgs.writeShellScript "sway-status" ''
    trap : USR1
    while true; do
      display=$(${pkgs.sway}/bin/swaymsg -t get_outputs -r | ${pkgs.jq}/bin/jq -r '.[0] | "\(.current_mode.width)x\(.current_mode.height)@\(.current_mode.refresh / 1000 | round)Hz \(.scale * 100 | round)%"')
      read -r milli < /sys/class/thermal/thermal_zone0/temp
      read -r one five fifteen _ < /proc/loadavg
      echo "$display | $((milli / 1000))°C | load $one $five $fifteen | $(${pkgs.coreutils}/bin/date '+%a %b %-d %H:%M')"
      # In the background so that the signal interrupts the wait.
      ${pkgs.coreutils}/bin/sleep 20 > /dev/null &
      wait $!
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

  # slurp draws its full-screen overlay at the output's integer scale, which at
  # 1.5x (so 2x) is over the Pi 5 GPU's 4096px limit. Patched to draw at 1x.
  slurp1x = pkgs.slurp.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace main.c \
        --replace-fail 'output->scale = scale;' '(void)output; (void)scale;'
    '';
  });

  # Screenshot to ~/Pictures/Screenshots and the clipboard: a selected `region`,
  # or else everything.
  # wl-copy needs --type, or from a pipe it advertises the PNG as text.
  screenshot = pkgs.writeShellScript "sway-screenshot" ''
    dir=$HOME/Pictures/Screenshots
    ${pkgs.coreutils}/bin/mkdir -p "$dir"
    file=$dir/$(${pkgs.coreutils}/bin/date +%Y-%m-%d_%H-%M-%S).png
    copy="${pkgs.wl-clipboard}/bin/wl-copy --type image/png"
    if [ "$1" = region ]; then
      area=$(${slurp1x}/bin/slurp) || exit 0 # Escape cancels
      ${pkgs.grim}/bin/grim -g "$area" - | ${pkgs.coreutils}/bin/tee "$file" | $copy
    else
      ${pkgs.grim}/bin/grim - | ${pkgs.coreutils}/bin/tee "$file" | $copy
    fi
    ${pkgs.libnotify}/bin/notify-send -t 3000 "Screenshot saved" "$file"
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
    # Mod4+s replaces the stock "layout stacking" binding.
    bindsym --no-warn Mod4+s exec ${screenshot} region
    bindsym Mod4+Shift+s exec ${screenshot} full
    exec mako
    exec swayidle -w timeout 240 '${lockCmd}' timeout 300 'swaymsg "output * power off"' resume '${config.desktop.sway.wakeCommand}' before-sleep '${lockCmd}'
    exec ${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1
    bar bar-0 {
      status_command ${statusLine}
    }
  '';

  # KDE apps build their app list (Dolphin's "Open With" and file associations)
  # from this menu, which normally comes with Plasma.
  environment.etc."xdg/menus/applications.menu".text = ''
    <!DOCTYPE Menu PUBLIC "-//freedesktop//DTD Menu 1.0//EN"
      "http://www.freedesktop.org/standards/menu-spec/menu-1.0.dtd">
    <Menu>
      <Name>Applications</Name>
      <DefaultAppDirs/>
      <DefaultDirectoryDirs/>
      <Include><All/></Include>
    </Menu>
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

  # Dolphin's Places > Devices panel uses Solid, which talks to udisks2
  services.udisks2.enable = true;

  services.gnome.gnome-keyring.enable = true;
  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
    config.sway."org.freedesktop.impl.portal.FileChooser" = "kde";
  };

  # Without Plasma there is no mimeapps.list, so say what opens what.
  xdg.mime.defaultApplications = {
    "inode/directory" = "org.kde.dolphin.desktop";
    "application/pdf" = "org.kde.okular.desktop";
    "image/png" = "org.kde.gwenview.desktop";
    "image/jpeg" = "org.kde.gwenview.desktop";
    "text/plain" = "org.kde.kate.desktop";
    "application/zip" = "org.kde.ark.desktop";
    "text/html" = "firefox.desktop";
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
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
      kio-extras # smb://, mtp://, thumbnail infrastructure, trash/archive views
      kio-admin # "Open as Administrator" (uses the polkit agent)
      kdegraphics-thumbnailers # PDF, RAW previews
      ffmpegthumbs # video previews
      kate
      okular
      gwenview
      ark
      breeze-icons
      qtwayland
    ]);
}
