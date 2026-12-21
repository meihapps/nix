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
in
{
  environment.systemPackages = with pkgs; [
    inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.autoclicke-rs.packages.${pkgs.stdenv.hostPlatform.system}.default
    # the dkb recomp's setup.sh builds the game from the dump inside the launcher's
    # fhs env, so its whole toolchain has to be in there (it checks /usr/include
    # directly for the headers, hence the .dev outputs)
    (inputs.recomplauncher.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
      # the dkb installer sets DOTNET_ROOT to the dir it finds `dotnet` in; in the
      # fhs env that's /usr/bin (a bare symlink), so msbuild's task host can't find
      # the runtime. put the real dotnet root first on PATH so it finds that instead
      steam = pkgs.steam // {
        buildRuntimeEnv =
          args:
          pkgs.steam.buildRuntimeEnv (
            args
            // {
              # also: uv's standalone python looks for /etc/ssl/cert.pem, which nixos
              # lacks, so its https downloads (vma, fsr4, dlss) fail without this
              extraProfile = (args.extraProfile or "") + ''
                export PATH="/usr/share/dotnet:$PATH"
                export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
              '';
            }
          );
      };
      extraPkgs =
        p: with p; [
          clang
          lld
          ninja
          gnumake
          sdl3
          sdl3.dev
          libopus
          libopus.dev
          libvpx
          libvpx.dev
          zstd
          zstd.dev
          vulkan-headers
          vulkan-loader
          vulkan-loader.dev
          shaderc
          spirv-tools
          dotnet-sdk_10
          uv
          git
          # recompia's bundled libkrb5/libgssapi_krb5 need libcom_err, which the
          # appimage leaves out and the steam runtime doesn't ship
          e2fsprogs
        ];
    })
    glfw3-minecraft
    librepods
    jdk21
    obsidian
    prismlauncher
    selevet-eglantine
    umu-launcher
    ungoogled-chromium
    wowup-cf
  ];
}
