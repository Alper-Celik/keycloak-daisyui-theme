{
  description = "Keycloakify daisyUI theme";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      perSystem =
        { pkgs, ... }:
        {
          devShells.default = pkgs.mkShell {
            packages = with pkgs; [
              maven
              pnpm_12
              nodejs_26
            ];
          };

          packages.default = pkgs.stdenv.mkDerivation (finalAttrs: {
            pname = "keycloak-daisyui-theme";
            version = "0.0.0";

            src = ./.;

            nativeBuildInputs = with pkgs; [
              nodejs_26
              pnpm_12
              pnpmConfigHook
            ];

            pnpmDeps = pkgs.fetchPnpmDeps {
              inherit (finalAttrs) pname version src;
              pnpm = pkgs.pnpm_12;
              fetcherVersion = 5;
              hash = "sha256-hVu29LH5Tpw+HzkYd7E6QKrVEv9NptJX3PVcelRT/24=";
            };

            buildPhase = ''
              runHook preBuild
              pnpm build
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              mkdir -p $out
              cp -r dist/. $out/
              runHook postInstall
            '';
          });
        };
    };
}
