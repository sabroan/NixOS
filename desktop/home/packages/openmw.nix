{ inputs, pkgs, ... }:
let
  openmw = pkgs.symlinkJoin {
    name = "openmw";
    paths = [ inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.openmw ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for exe in $out/bin/*; do
        if [ -f "$exe" ] && [ -x "$exe" ]; then
          wrapProgram "$exe" \
            --prefix XDG_DATA_DIRS : "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
        fi
      done
    '';
  };
in
{
  home = {
    packages = [ openmw ];
    persistence = {
      "/nix/state" = {
        directories = [
          {
            directory = ".local/share/openmw";
            mode = "0700";
          }
        ];
        files = [
            ".config/global_storage.bin"
            ".config/input_v3.xml"
            ".config/launcher-wd.dat"
            ".config/launcher.cfg"
            ".config/openmw.cfg"
            ".config/player_storage.bin"
            ".config/settings.cfg"
            ".config/shaders.yaml"
        ];
      };
    };
  };
}
