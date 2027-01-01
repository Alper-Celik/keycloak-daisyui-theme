import { createRoot } from "react-dom/client";
import { StrictMode } from "react";
import { KcPage } from "./kc.gen";

// The following block can be uncommented to test a specific page with `yarn dev`
// Don't forget to comment back or your bundle size will increase
/*
import { getKcContextMock } from "./login/KcPageStory";

if (import.meta.env.DEV) {
    window.kcContext = getKcContextMock({
        pageId: "register.ftl",
        overrides: {}
    });
}
*/

const kcContext = window.kcContext;
const additionalCss = kcContext?.properties.ADDITIONAL_CSS;
const additionalCssUrl = kcContext?.properties.ADDITIONAL_CSS_URL;

if (additionalCssUrl) {
    const link = document.createElement("link");
    link.rel = "stylesheet";
    link.href = additionalCssUrl;
    document.head.appendChild(link);
}

if (additionalCss) {
    const style = document.createElement("style");
    style.id = "kc-additional-css";
    style.textContent = additionalCss;
    document.head.appendChild(style);
}

createRoot(document.getElementById("root")!).render(
    <StrictMode>
        {!kcContext ? <h1>No Keycloak Context</h1> : <KcPage kcContext={kcContext} />}
    </StrictMode>
);
