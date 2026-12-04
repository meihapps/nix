{ pkgs, inputs, ... }:
let
  # upstream flake ships the desktop entry and icon in its source but doesn't install them
  librepods = pkgs.symlinkJoin {
    name = "librepods";
    paths = [ inputs.librepods.packages.${pkgs.stdenv.hostPlatform.system}.default ];
    postBuild = ''
      install -Dm644 ${inputs.librepods}/linux-rust/assets/me.kavishdevar.librepods.desktop \
        $out/share/applications/me.kavishdevar.librepods.desktop
      install -Dm644 ${inputs.librepods}/linux-rust/assets/icon.png \
        $out/share/icons/hicolor/256x256/apps/me.kavishdevar.librepods.png
    '';
  };

  # selevet fork of eglantine (switch 2 emulator); no flake or linux release
  # upstream, so build its source with eglantine's own nix packaging
  selevet-eglantine-unwrapped = pkgs.callPackage "${inputs.eglantine}/nix/package.nix" {
    # a path value, not a store-path string: package.nix appends to it to find the pgo profile
    src = /. + builtins.unsafeDiscardStringContext inputs.selevet-eglantine.outPath;
    version = "selevet-${inputs.selevet-eglantine.shortRev}";
    buildEdenEmulator = inputs.eglantine.lib.${pkgs.stdenv.hostPlatform.system}.buildEdenEmulator;
    # selevet ships a clang pgo profile (eglantine.profdata); also tune for the ryzen 9600
    pgo = true;
    march = "znver5";
  };

  # its desktop entry still points at "lichii" (the fork it's based on), but the
  # binary is "selevet", so launchers hide it; rewrite it without a rebuild
  selevet-eglantine = pkgs.symlinkJoin {
    name = "selevet-eglantine";
    paths = [ selevet-eglantine-unwrapped ];
    postBuild = ''
      desktop=share/applications/io.github.zortos293.lichii.desktop
      rm $out/$desktop
      sed -e 's/^Name=.*/Name=Selevet Eglantine/' \
          -e 's/^TryExec=.*/TryExec=selevet/' \
          -e 's/^Exec=lichii/Exec=selevet/' \
        ${selevet-eglantine-unwrapped}/$desktop > $out/$desktop
    '';
  };

  # donkey kong bananza static recomp. its setup appimage builds the game from the
  # dump into dkbDir (outside nix); the result is an fhs binary, so run it in the
  # same library environment appimage-run uses (vulkan, wayland, audio, sdl deps)
  dkbDir = "/mnt/happssd/Switch/DKB-Recomp/DKB-Bananza";
  dkb-bananza-fhs = pkgs.buildFHSEnv (
    pkgs.appimageTools.defaultFhsEnvArgs
    // {
      name = "dkb-bananza";
      # don't inherit the caller's cwd (bwrap can't enter e.g. /etc/nixos); runScript cds itself
      chdirToPwd = false;
      # sdl3 links libdecor directly and the default fhs libs lack it
      targetPkgs = p: pkgs.appimageTools.defaultFhsEnvArgs.targetPkgs p ++ [ p.libdecor ];
      runScript = pkgs.writeShellScript "dkb-bananza" ''
        cd ${dkbDir} && exec ./dkb "$@"
      '';
    }
  );
  dkb-bananza = pkgs.symlinkJoin {
    name = "dkb-bananza";
    paths = [
      dkb-bananza-fhs
      (pkgs.makeDesktopItem {
        name = "dkb-bananza";
        desktopName = "Donkey Kong Bananza";
        genericName = "DKB Recomp";
        exec = "dkb-bananza";
        icon = "applications-games";
        categories = [ "Game" ];
      })
    ];
  };
in
{
  environment.systemPackages = with pkgs; [
    inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.autoclicke-rs.packages.${pkgs.stdenv.hostPlatform.system}.default
    dkb-bananza
    glfw3-minecraft
    librepods
    jdk21
    obsidian
    prismlauncher
    selevet-eglantine
    ungoogled-chromium
    wowup-cf
  ];
}
