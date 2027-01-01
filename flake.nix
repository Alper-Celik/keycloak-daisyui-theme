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
          mavenRepo = pkgs.stdenv.mkDerivation {
            pname = "keycloakify-maven-repo";
            version = "0.0.0";

            dontUnpack = true;

            nativeBuildInputs = [ pkgs.maven ];

            outputHashMode = "recursive";
            outputHashAlgo = "sha256";
            outputHash = "sha256-EBydC5VRJg3iiW9/wJRI6WzJaunHqEED+nWpDgcXjKw=";

            buildPhase = ''
              runHook preBuild

              export HOME=$TMPDIR
              mkdir -p repo src/main/resources/META-INF

              cat > pom.xml <<'EOF'
              <?xml version="1.0"?>
              <project xmlns="http://maven.apache.org/POM/4.0.0"
                       xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
                       xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/maven-v4_0_0.xsd">
                <modelVersion>4.0.0</modelVersion>
                <groupId>keycloakify-starter.keycloak.keycloak</groupId>
                <artifactId>keycloakify-starter-keycloak-theme</artifactId>
                <version>0.0.0</version>
                <name>keycloakify-starter-keycloak-theme</name>
                <packaging>jar</packaging>
                <properties>
                  <project.build.sourceEncoding>UTF-8</project.build.sourceEncoding>
                </properties>
                <build>
                  <plugins>
                    <plugin>
                      <groupId>org.apache.maven.plugins</groupId>
                      <artifactId>maven-shade-plugin</artifactId>
                      <version>3.5.1</version>
                      <executions>
                        <execution>
                          <phase>package</phase>
                          <goals>
                            <goal>shade</goal>
                          </goals>
                        </execution>
                      </executions>
                    </plugin>
                  </plugins>
                </build>
                <dependencies>
                  <dependency>
                    <groupId>dev.jcputney</groupId>
                    <artifactId>keycloak-theme-additional-info-extension</artifactId>
                    <version>1.1.5</version>
                  </dependency>
                </dependencies>
              </project>
              EOF

              echo '{}' > src/main/resources/META-INF/keycloak-themes.json

              mvn -B -ntp -Dmaven.repo.local="$PWD/repo" clean install

              rm -rf repo/.locks repo/.meta repo/keycloakify-starter

              runHook postBuild
            '';

            installPhase = ''
              runHook preInstall
              cp -r repo $out
              runHook postInstall
            '';
          };
        in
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
            version = (builtins.fromJSON (builtins.readFile ./package.json)).version;

            src = ./.;

            nativeBuildInputs = with pkgs; [
              maven
              nodejs_26
              pnpm_12
              pnpmConfigHook
            ];

            pnpmDeps = pkgs.fetchPnpmDeps {
              inherit (finalAttrs) pname version src;
              pnpm = pkgs.pnpm_12;
              fetcherVersion = 5;
              hash = "sha256-JvHMZULZXvfKUMOdNmiord/rfOiTJyWyoYYmj5wf4Sg=";
            };

            buildPhase = ''
              runHook preBuild

              export HOME=$TMPDIR
              export XDG_CACHE_HOME=$TMPDIR/.cache
              mkdir -p "$XDG_CACHE_HOME/keycloakify" "$HOME/.m2"
              cp -r ${mavenRepo} "$XDG_CACHE_HOME/keycloakify/.m2"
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
          });
        };
    };
}
