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

  # Firefox and Alacritty segfaulted when the display scale changed. A window
  # larger than the GPU's 4096px texture limit fails to allocate, and Mesa's
  # Wayland EGL code then keeps an empty back buffer and dereferences it. The
  # patch clears it so the failure is a plain EGL_BAD_ALLOC. Still present in
  # Mesa 26.3.1, so drop this once an upstream fix lands.
  #
  # Mesa is compiled here, so build only what a Pi 5 uses: v3d (3D) and vc4
  # (display), llvmpipe as the software fallback, and v3dv for Vulkan. The stock
  # package builds about twenty other GPU drivers.
  hardware.graphics.package =
    (pkgs.mesa.override {
      galliumDrivers = [
        "v3d"
        "vc4"
        "llvmpipe"
      ];
      vulkanDrivers = [ "broadcom" ];
    }).overrideAttrs
      (old: {
        patches = (old.patches or [ ]) ++ [ ./patches/mesa-wayland-failed-back-buffer.patch ];
        # The package moves files from drivers we no longer build into their own
        # outputs. Nix fails the build if an output ends up missing, and an empty
        # directory is pruned before the build ends, so leave a file in any that
        # came out empty. This package uses structured attributes, so `outputs`
        # is an associative array of name -> path, not a word list.
        postFixup = (old.postFixup or "") + ''
          for o in "''${!outputs[@]}"; do
            [ "$o" = debug ] && continue
            path="''${outputs[$o]}"
            mkdir -p "$path"
            [ -n "$(ls -A "$path")" ] || echo "empty: nothing for this output is built on this host" > "$path/README"
          done
        '';
        # Features that need a driver we no longer build fail meson's configure
        # step. A later -D wins over the package's own.
        mesonFlags = (old.mesonFlags or [ ]) ++ [
          "-Dgallium-va=disabled"
          "-Dteflon=false"
          "-Dintel-rt=disabled"
          "-Dtools="
        ];
      });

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
