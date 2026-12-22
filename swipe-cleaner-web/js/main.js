const theme = document.querySelector("#theme");
const system = matchMedia("(prefers-color-scheme: dark)");
let preference;
try {
  preference = localStorage.theme;
} catch {}
function paint() {
  const dark = preference ? preference === "dark" : system.matches;
  document.documentElement.dataset.theme = dark ? "dark" : "light";
  theme.setAttribute("aria-pressed", dark);
  document.querySelector('[name="theme-color"]').content = dark
    ? "#151716"
    : "#f7f7f5";
}
paint();
system.addEventListener("change", paint);
theme.onclick = () => {
  preference =
    document.documentElement.dataset.theme === "dark" ? "light" : "dark";
  paint();
  try {
    localStorage.theme = preference;
  } catch {}
};

function showRelease() {
  const notes = document.querySelector("#notes");
  if (!notes) return;
  const base = notes.href + "/";
  const { version, date, android, files } = release;
  const valid = files.filter(
    (f) =>
      f.arch &&
      f.url.startsWith(base + "download/") &&
      f.url.endsWith(".apk") &&
      Number.isSafeInteger(f.bytes) &&
      f.bytes > 0 &&
      /^[a-f0-9]{64}$/i.test(f.sha256),
  );
  if (
    !version ||
    !android ||
    !release.notes.startsWith(base + "tag/") ||
    !/^\d{4}-\d\d-\d\d$/.test(date) ||
    !valid.length
  )
    return;
  document.querySelector("#version").textContent =
    version + " · " + android + " · Free";
  document.querySelector("#release").textContent =
    "Latest stable · " + version + " · " + date + " · " + android;
  document.querySelector("#compat").textContent = android;
  notes.href = release.notes;
  notes.textContent = "GitHub release notes ↗";
  for (const file of valid) {
    const link = document.createElement("a");
    link.className = "btn";
    link.href = file.url;
    link.textContent =
      file.arch + " APK" + (file.arch === "ARM64" ? " · Recommended" : "");
    const size = document.createElement("p");
    size.textContent =
      file.bytes.toLocaleString() + " bytes · SHA-256 " + file.sha256;
    document.querySelector("#files").append(link, size);
  }
}
showRelease();
