// Tiny scripts inlined in <head> (app/layout.tsx) so they run before first
// paint. They live in a plain module: a "use client" file would hand the
// server layout a client reference instead of the string.

export const THEME_KEY = "sg.theme";
export const SPLASH_KEY = "sg.splash";

/** Applies the saved theme, or the dark default ("system" follows the OS). */
export const themeInitScript = `try{var t=localStorage.getItem("${THEME_KEY}");if(t!=="system")document.documentElement.dataset.theme=t==="light"?"light":"dark"}catch(e){document.documentElement.dataset.theme="dark"}`;

/** Hides the splash before paint if it was already shown this browser session. */
export const splashInitScript = `try{if(sessionStorage.getItem("${SPLASH_KEY}"))document.documentElement.dataset.splashSeen=""}catch(e){}`;
