// Theme button of the header.  The page follows the color scheme of the
// browser until the visitor presses the button, which switches to the
// other theme and remembers the choice.  A choice that the browser would
// make anyway is forgotten, so that the page follows the browser again.
const root = document.documentElement;
const dark = window.matchMedia("(prefers-color-scheme: dark)");
const browserTheme = () => (dark.matches ? "dark" : "light");
const currentTheme = () => root.dataset.theme || browserTheme();

if (localStorage.getItem("theme")) {
  root.dataset.theme = localStorage.getItem("theme");
}

window.addEventListener("DOMContentLoaded", () => {
  const button = document.getElementById("theme");
  const label = () => {
    button.textContent = currentTheme() === "dark" ? "Light theme" : "Dark theme";
  };
  button.addEventListener("click", () => {
    const next = currentTheme() === "dark" ? "light" : "dark";
    if (next === browserTheme()) {
      delete root.dataset.theme;
      localStorage.removeItem("theme");
    } else {
      root.dataset.theme = next;
      localStorage.setItem("theme", next);
    }
    label();
  });
  dark.addEventListener("change", label);
  label();
  button.hidden = false;
});
