# Pi 5 workarounds and monitor settings on top of modules/desktop-sway.nix.
{ pkgs, ... }:

let
  # Waking the Pi 5's HDMI output: a single `power on` sent right as input
  # arrives is often ignored (output reports power=false), leaving a black
  # screen. Retrying a second later reliably takes.
  wakeDisplay = pkgs.writeShellScript "sway-wake-display" ''
    for delay in 0 1 2 3; do
      ${pkgs.coreutils}/bin/sleep $delay
      swaymsg 'output * power on' > /dev/null
    done
  '';

  # Replaces the stock swaynag exit prompt, which is full width and so comes out
  # blank here (see below). "No" is first so a stray Enter stays logged in.
  exitMenu = pkgs.writeShellScript "sway-exit-menu" ''
    choice=$(printf 'No\nYes, exit sway\n' | ${pkgs.fuzzel}/bin/fuzzel --dmenu --lines 2 --prompt 'Exit sway? ')
    [ "$choice" = 'Yes, exit sway' ] && swaymsg exit
  '';

  # Switches between 100% and the configured 150%.
  toggleScale = pkgs.writeShellScript "sway-toggle-scale" ''
    if swaymsg -t get_outputs -r | ${pkgs.gnugrep}/bin/grep -q '"scale": 1\.0'; then
      swaymsg output HDMI-A-1 scale 1.5
    else
      swaymsg output HDMI-A-1 scale 1
    fi
    # Redraw the bar's scale indicator now.
    ${pkgs.procps}/bin/pkill -USR1 -f -- '-sway-status$'
  '';

  # At 1.5x the 4K panel is 2560 wide and swaybar renders at 2x, but images over
  # 4096px come out black on this GPU. So the bar is capped at 2048 and centered,
  # and the wallpaper gets a bar-colored top strip (24 * 1.5 = 36px) to fill the
  # margins on either side.
  barColor = "#323232";
  wallpaper = pkgs.runCommand "sway-wallpaper.png" { } ''
    ${pkgs.imagemagick}/bin/magick \
      ${pkgs.sway-unwrapped}/share/backgrounds/sway/Sway_Wallpaper_Blue_1920x1080.png \
      -resize '3840x2160!' -fill '${barColor}' -draw 'rectangle 0,0 3839,35' png:$out
  '';
in
{
  desktop.sway.wakeCommand = "${wakeDisplay}";

  environment.etc."sway/config.d/60-nixpi5.conf".text = ''
    # Run this 4K panel (matched by make/model/serial, not by port) at its native
    # resolution. Note the Pi 5 GPU struggles here (WebRender drops frames).
    output "Acer Technologies VG270K V4 660900E7E8106" mode 3840x2160@60Hz scale 1.5
    output "Acer Technologies VG270K V4 660900E7E8106" bg ${wallpaper} fill
    bindsym --no-warn Mod4+Shift+e exec ${exitMenu}
    bindsym Mod4+z exec ${toggleScale}
    bar bar-0 {
      height 24
      gaps 0 256 0 256
      colors {
        background ${barColor}
        inactive_workspace ${barColor} ${barColor} #5c5c5c
      }
    }
  '';
}
