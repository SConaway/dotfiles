{
  config,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ../../modules/shared.nix
    ../../modules/nvim.nix
    ../../modules/attic-push-darwin.nix
    ../../modules/man-cache-darwin.nix
    inputs.agenix.darwinModules.default
  ];

  # Decrypt secrets with the personal post-quantum key, the "user" recipient in
  # secrets.nix.
  age.identityPaths = [ "/Users/steven/.config/age/pq.txt" ];

  # requires `inputs.determinate.darwinModules.default` in flake.nix
  determinateNix.customSettings = {
    eval-cores = 8;
    warn-dirty = false;
    accept-flake-config = true;

    # Allow steven to manage nix directly and have flake nixConfig overrides
    # (e.g. colmena.cachix.org below) honored (fixes 'untrusted user'
    # warnings), matching every other host in the fleet (modules/linux.nix).
    trusted-users = [
      "root"
      "steven"
    ];

    # Pull-through caches for source-built packages (zsh-patina, etc.)
    # served by id-attic over Tailscale, and colmena's own binary cache. Set
    # here (rather than in ~/.config/nix/nix.conf) so they're part of the
    # daemon's own trusted config regardless of the client-override trust
    # check above. extra- so it adds to (rather than replaces) the default
    # cache.nixos.org substituter.
    extra-substituters = [
      "http://id-attic:8080/homelab"
      "https://colmena.cachix.org"
    ];
    extra-trusted-public-keys = [
      "homelab:yCQlAzmcPZfjWhjm/W2jlZZCxhFZGVQjAELYLhPbNCk="
      "colmena.cachix.org-1:7BzpDnjjH8ki2CT3f6GdOk7QAzPOl+1t3LvTLXqYcSg="
    ];
  };

  # Auto upgrade nix package and the daemon service.
  # services.nix-daemon.enable = true;
  # disable nix-darwin upstream stuff:
  nix.enable = false;

  # nixpkgs.overlays = [
  #   (final: prev: {
  #     manifold = prev.manifold.overrideAttrs (old: {
  #       checkPhase = ''
  #         runHook preCheck
  #         test/manifold_test --gtest_filter=-Manifold.GetNormalLegacyContract:Boolean.Normals:BooleanComplex.InterpolatedNormals
  #         runHook postCheck
  #       '';
  #     });
  #   })
  # ];

  # nixpkgs.overlays = [
  #   # atuin's pty e2e test times out in the darwin sandbox (nixpkgs#573527)
  #   # and the Pi agent e2e_ai_sessions resume tests fail in the sandbox
  #   # ("Pi is running this session here").
  #   (final: prev: {
  #     atuin = prev.atuin.overrideAttrs (old: {
  #       # drop the unused AI feature: less to compile and test
  #       buildFeatures = final.lib.remove "ai" old.buildFeatures;
  #       checkFlags = (old.checkFlags or [ ]) ++ [
  #         "--skip=filtered_commands_leave_no_captured_output"
  #         "--skip=Agent__Pi"
  #       ];
  #     });
  #   })
  # ];

  # clang 23 rejects gitstatus's libgit2 fork, which breaks powerlevel10k.
  # Drop once https://github.com/NixOS/nixpkgs/pull/609150 is in nixpkgs.
  nixpkgs.overlays = [
    (final: prev: {
      gitstatus = prev.gitstatus.override {
        # the libgit2 fork is private to gitstatus, so patch it on the way in
        callPackage =
          path: args:
          (final.callPackage path args).overrideAttrs (old: {
            env = (old.env or { }) // {
              NIX_CFLAGS_COMPILE = toString [
                (old.env.NIX_CFLAGS_COMPILE or "")
                "-Wno-error=incompatible-pointer-types"
              ];
            };
          });
      };
    })
  ];

  # allow unfree packages
  # nixpkgs.config.allowUnfreePredicate =
  #   pkg:
  #   builtins.elem (builtins.baseNameOf (builtins.toString pkg)) [
  #     "github-copilot-cli"
  #     "jellyfin-desktop"
  #     "discord"
  #     "docker-desktop"
  #     "spotify"
  #   ];

  # allow chrome due to 'insecure' updater
  # nixpkgs.config.permittedInsecurePackages = [
  #   "google-chrome-144.0.7559.97"
  # ];

  # Create /etc/zshrc that loads the nix-darwin environment.
  programs.zsh.enable = true; # default shell on catalina

  # Set your time zone.
  # time.timeZone = "America/Los_Angeles";

  # User Configuration
  # Not in users.knownUsers: that's for accounts nix-darwin creates and deletes,
  # and its docs say not to add the admin user. macOS setup creates this one.
  users.users.steven = {
    name = "steven";
    home = "/Users/steven";
  };
  system.primaryUser = "steven";

  # A fresh macOS may already have dotfiles; rename them instead of failing.
  home-manager.backupFileExtension = "backup";

  # System Defaults
  system.defaults = {
    dock = {
      # autohide = true;
      mru-spaces = false; # AeroSpace: don't auto-rearrange Spaces
      # https://mynixos.com/nix-darwin/option/system.defaults.dock.wvous-tl-corner
      wvous-tl-corner = 1; # top left hot corner: nothing
      wvous-bl-corner = 1; # bottom left hot corner: nothing
      wvous-tr-corner = 10; # top right hot corner: sleep screen
      wvous-br-corner = 1; # bottom left hot corner: nothing
    };
    finder = {
      AppleShowAllExtensions = true;
      FXPreferredViewStyle = "Nlsv";
    };
    NSGlobalDomain = {
      # AppleInterfaceStyle = "Dark";
      # "com.apple.swipescrolldirection" = false;
    };
    loginwindow = {
      LoginwindowText = ":)";
    };
  };

  # TouchID for Sudo:
  security.pam.services.sudo_local.touchIdAuth = true;

  # Homebrew Integration (Optional, but recommended)
  homebrew.enable = true;
  homebrew.onActivation.cleanup = "zap";
  homebrew.onActivation.extraFlags = [
    "--force-cleanup"
  ];
  homebrew.onActivation.autoUpdate = true;
  homebrew.onActivation.upgrade = true;
  homebrew.enableZshIntegration = true;
  homebrew.enableBashIntegration = true;
  # Homebrew refuses to load from third-party taps unless they're trusted.
  homebrew.taps =
    map
      (name: {
        inherit name;
        trusted = true;
      })
      [
        "antoniorodr/memo"
        "espressif/eim"
        # "mediosz/tap" # swipeaerospace
        "steipete/tap"
        "stuible/tap"
      ];
  homebrew.brews = [
    "bear" # doesn't work from `nix`
    "mas" # here for homebrew.masApps
    "antoniorodr/memo/memo"
    "steipete/tap/imsg"
    "steipete/tap/mcporter"
    "steipete/tap/remindctl"
    "espressif/eim/eim"
  ];
  homebrew.casks = [
    "affinity" # Canva Affinity
    "anki"
    "antigravity-cli"
    "arduino-ide"
    "etcher" # balenaEtcher
    "bambu-studio"
    "betterdisplay"
    "calibre"
    "claude"
    "claude-code"
    "discord"
    "docker-desktop"
    "emojipedia"
    "firefox"
    "fuse-t"
    "handbrake-app"
    "imazing"
    "lm-studio"
    "logitech-g-hub"
    # "mediosz/tap/swipeaerospace"
    "minecraft"
    "musescore"
    "notion"
    "openmtp"
    "orcaslicer"
    "qlmarkdown"
    "quicklook-video"
    "raspberry-pi-imager"
    "raycast"
    "rocket"
    "setapp"
    "slack"
    "spotify"
    "steam"
    "stuible/tap/disbar" # hides the Protection Override menu bar indicator
    "surfshark"
    "syntax-highlight" # provides QuickLook extension for highlighting code files
    "tailscale-app"
    "telegram"
    "visual-studio-code"
    "vlc"
    "vorssaint"
    "whatsapp"
    "wireshark-chmodbpf"
    "zen"
  ];
  homebrew.masApps = {
    "Bitwarden" = 1352778147;
    "wBlock" = 6746388723;
    "Xcode" = 497799835;
    "Infuse" = 1136220934;
    "iMovie" = 408981434;
    "Keynote" = 361285480;
    "Numbers" = 361304891;
    "Pages" = 361309726;
  };

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;

  environment.systemPackages =
    (with pkgs; [
      aerospace
      # alacritty-graphics
      alacritty
      bootterm
      bun
      # elfutils (Linux-only) is only a test dependency of ccache
      (ccache.overrideAttrs { doCheck = false; })
      cmake
      ffmpeg
      ghostty-bin
      google-chrome
      iina
      iterm2
      jankyborders # `borders`, started by aerospace.toml
      keka
      leaf-markdown-viewer
      melonds
      moreutils
      mosquitto
      nix-output-monitor
      openscad-unstable
      # # qtbase 6.12 deprecates Q_OS_MAC and qbittorrent builds with -Werror
      # (qbittorrent.overrideAttrs (old: {
      #   env = (old.env or { }) // {
      #     NIX_CFLAGS_COMPILE = "-Wno-deprecated-pragma";
      #   };
      # }))
      qbittorrent
      rclone
      spotdl
      swipeaerospace
      utm
      uv
      wireshark
      # whatsapp-for-mac
    ])
    ++ (with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      # claude-code
      copilot-cli
      opencode
    ])
    ++ [
      inputs.colmena.packages.${pkgs.stdenv.hostPlatform.system}.colmena
    ];

  fonts.packages = [
    pkgs.nerd-fonts.meslo-lg
    pkgs.inter
  ];

  # set environment variables
  environment.variables = {
    LANG = "en_US.UTF-8";
    LC_ALL = "en_US.UTF-8";
  };

  programs.zsh.enableGlobalCompInit = false;
}
