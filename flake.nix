{
  description = "Tailscale IoT - ESP32-C3 Tailscale/Headscale client using ESPHome";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/c217913993d6c6f6805c3b1a3bda5e639adfde6d";

    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };

        # Python environment with ESPHome and all required packages
        pythonEnv = pkgs.python313.withPackages (ps: with ps; [
            requests
            requests-file
            requests-toolbelt
            ruamel-yaml
            typing-extensions
            typing-inspection
            urllib3
        ]);
      in
      {
        devShells.default = pkgs.mkShell {
          name = "tailscale-iot";

          buildInputs = with pkgs; [

            pythonEnv

            # Build essentials
            gnumake
            cmake
            ninja
            bash
            gcc
            glibc.dev
            nim
            c2nim
     
          ];
                shellHook = ''
          if [[ $- == *i* ]]; then
            export PS1="[nim-dev:\w] "
          fi
        '';
        };
      }
    );
}