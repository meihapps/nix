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
    umu-launcher
    ungoogled-chromium
    wowup-cf
  ];
}
