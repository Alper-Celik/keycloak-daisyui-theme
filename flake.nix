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
        let
          version = (builtins.fromJSON (builtins.readFile ./package.json)).version;

          pnpmDeps = pkgs.fetchPnpmDeps {
            pname = "keycloak-daisyui-theme";
            inherit version;
            src = ./.;
            pnpm = pkgs.pnpm_12;
            fetcherVersion = 5;
            hash = "sha256-JvHMZULZXvfKUMOdNmiord/rfOiTJyWyoYYmj5wf4Sg=";
          };

          mavenPrefetchSrc = pkgs.stdenv.mkDerivation {
            pname = "keycloakify-maven-prefetch-src";
            inherit version;
            src = ./.;

            nativeBuildInputs = with pkgs; [
              bun
              nodejs_26
              pnpm_12
              pnpmConfigHook
            ];

            inherit pnpmDeps;

            buildPhase = ''
              runHook preBuild
              mkdir -p prefetch
              bun nix/generate-maven-prefetch.ts "$PWD/prefetch"
              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              cp -r prefetch "$out"
              runHook postInstall
            '';

            dontFixup = true;
          };

          mavenDeps =
            (pkgs.maven.buildMavenPackage {
              pname = "keycloakify-maven-deps";
              inherit version;
              src = mavenPrefetchSrc;
              mvnHash = "sha256-8i/1gKtLiCSmQPSOQmf/vtnBrhkIcpG4N1kG5AbX4po=";
              buildOffline = true;
              doCheck = false;
            }).fetchedMavenDeps;
        in
        {
          devShells.default = pkgs.mkShell {
            packages = with pkgs; [
              maven
              pnpm_12
              nodejs_26
            ];
          };

          packages = rec {
            default = keycloak-daisyui-theme;

            keycloak-daisyui-theme = pkgs.stdenv.mkDerivation {
              pname = "keycloak-daisyui-theme";
              inherit version;
              src = ./.;

              meta = {
                description = "Keycloak login theme built with Keycloakify, Tailwind CSS and daisyUI";
                homepage = "https://github.com/Alper-Celik/keycloak-daisyui-theme";
                license = pkgs.lib.licenses.mit;
                platforms = pkgs.lib.platforms.linux;
              };

              nativeBuildInputs = with pkgs; [
                maven
                nodejs_26
                pnpm_12
                pnpmConfigHook
              ];

              inherit pnpmDeps;

              buildPhase = ''
                runHook preBuild

                export HOME=$TMPDIR
                export XDG_CACHE_HOME=$TMPDIR/.cache
                mkdir -p "$XDG_CACHE_HOME/keycloakify" "$HOME/.m2"
                cp -r ${mavenDeps}/.m2 "$XDG_CACHE_HOME/keycloakify/.m2"
                chmod -R u+w "$XDG_CACHE_HOME/keycloakify/.m2"

                cat > "$HOME/.m2/settings.xml" <<'EOF'
                <settings>
                  <offline>true</offline>
                </settings>
                EOF

                pnpm build-keycloak-theme

                runHook postBuild
              '';

              installPhase = ''
                runHook preInstall
                mkdir -p $out
                cp dist_keycloak/keycloak-theme-*.jar $out/
                runHook postInstall
              '';
            };
          };
        };
    };
}
