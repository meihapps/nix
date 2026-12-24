{ pkgs, ... }:
{
  xdg.configFile."catnap/distros.cat".source = "${pkgs.callPackage ./catnap.nix {}}/share/catnap/distros.cat";

  xdg.configFile."catnap/config.cat".text = ''
    import "distros.cat"

    $layout           = "inline"
    $border_style     = "single"
    $distroid         = ""
    $stats_margin_top = 1

    $stats = [
        @{id="username"  icon=' '  name="user"      color=$magenta}
        @{id="hostname"  icon=' '  name="hostname"  color=$magenta}
        @{id="separator"}
        @{id="desktop"   icon=' '  name="desktop"   color=$red}
        @{id="shell"     icon=' '  name="shell"     color=$blue}
        @{id="kernel"    icon=' '  name="kernel"    color=$blue}
        @{id="separator"}
        @{id="colors"    icon=' '  name="colors"    color=$reset  symbol='●'}
    ]
  '';
}
