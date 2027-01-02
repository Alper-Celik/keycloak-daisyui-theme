import fs from "node:fs";
import path from "node:path";
import { generatePom } from "../node_modules/keycloakify/src/bin/keycloakify/buildJars/generatePom.ts";
import {
    keycloakAccountV1Versions,
    keycloakThemeAdditionalInfoExtensionVersions
} from "../node_modules/keycloakify/src/bin/keycloakify/buildJars/extensionVersions.ts";
import { getKeycloakVersionRangeForJar } from "../node_modules/keycloakify/src/bin/keycloakify/buildJars/getKeycloakVersionRangeForJar.ts";

const outDir = process.argv[2];

if (!outDir) {
    throw new Error("Usage: bun nix/generate-maven-prefetch.ts <out-dir>");
}

const match = [];

for (const keycloakAccountV1Version of keycloakAccountV1Versions) {
    for (const keycloakThemeAdditionalInfoExtensionVersion of keycloakThemeAdditionalInfoExtensionVersions) {
        if (
            getKeycloakVersionRangeForJar({
                doesImplementAccountV1Theme: false,
                keycloakAccountV1Version,
                keycloakThemeAdditionalInfoExtensionVersion
            }) === "22-to-25"
        ) {
            match.push({
                keycloakAccountV1Version,
                keycloakThemeAdditionalInfoExtensionVersion
            });
        }
    }
}

if (match.length === 0) {
    throw new Error("No Keycloakify extension combination targets Keycloak 22-to-25");
}

const { pomFileCode } = generatePom({
    ...match[0],
    buildContext: {
        groupId: "keycloakify-maven-prefetch",
        artifactId: "keycloakify-maven-prefetch",
        themeVersion: "0.0.0"
    }
});

fs.mkdirSync(path.join(outDir, "src/main/resources/META-INF"), { recursive: true });
fs.writeFileSync(path.join(outDir, "pom.xml"), pomFileCode);
fs.writeFileSync(
    path.join(outDir, "src/main/resources/META-INF/keycloak-themes.json"),
    "{}\n"
);
