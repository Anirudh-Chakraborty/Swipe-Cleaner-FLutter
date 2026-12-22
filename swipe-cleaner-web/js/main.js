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

function deviceAdvice(minimum) {
  const ua = navigator.userAgent;
  const android = ua.match(/Android(?: ([\d.]+))?/i);
  if (android) {
    if (minimum && android[1]) {
      const parts = android[1].split(".").map(Number);
      for (const [i, required] of minimum.split(".").map(Number).entries()) {
        const current = parts[i] ?? 0;
        if (current < required)
          return (
            "This device may be too old. Requires Android " +
            minimum +
            " or later."
          );
        if (current > required) break;
      }
    }
    return "On Android, open the APK from Downloads.";
  }
  if (
    /iPhone|iPad|iPod/.test(ua) ||
    (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1)
  )
    return "Swipe Cleaner is Android-only. You can save the APK here, but iOS cannot install it.";
  return "On a computer, transfer the APK to your Android device’s Downloads folder via USB before installing.";
}

function validRelease(config) {
  const { base, version, date, android, notes, files } = config;
  return (
    /^https:\/\/github\.com\/[\w-]+\/[\w-][\w.-]*\/releases\/download\/$/.test(
      base,
    ) &&
    /^v?\d+(?:\.\d+)*(?:[-+][\w.-]+)?$/.test(version) &&
    !/debug|profile/i.test(version) &&
    /^\d{4}-\d\d-\d\d$/.test(date) &&
    Number.isFinite(Date.parse(date)) &&
    new Date(date).toISOString().startsWith(date) &&
    /^[1-9]\d*(?:\.\d+)*$/.test(android) &&
    typeof notes === "string" &&
    notes.trim() &&
    Array.isArray(files) &&
    ["Universal", "ARM64", "ARMv7", "x86_64"].every((arch) =>
      files.some((f) => f?.arch === arch),
    ) &&
    files.every(
      (f) =>
        f &&
        /^(Universal|ARM64|ARMv7|x86_64)$/.test(f.arch) &&
        /^[\w-][\w.-]*\.apk$/.test(f.name) &&
        !/debug|profile/i.test(f.name) &&
        Number.isSafeInteger(f.bytes) &&
        f.bytes > 0 &&
        /^[a-f0-9]{64}$/i.test(f.sha256),
    ) &&
    new Set(files.map((f) => f.arch)).size === files.length &&
    new Set(files.map((f) => f.name)).size === files.length
  );
}

function showRelease() {
  const get = (id) => document.getElementById(id);
  if (!get("files")) return;
  get("device").textContent = deviceAdvice();
  if (typeof release === "undefined" || release?.verified !== true) return;
  if (!validRelease(release)) {
    get("version").textContent = get("release").textContent =
      "Download unavailable · Release details could not be verified.";
    return;
  }

  const { version, date, android, files, base, notes } = release;
  const requirement = "Android " + android + " or later";
  get("compat").textContent =
    requirement + ". Folder moves require Android 11 or later.";
  get("version").textContent = version + " · ARM64 recommended · " + requirement;
  get("release").textContent = [version, date, requirement].join(" · ");
  const advice = deviceAdvice(android);
  get("device").textContent =
    advice + " Choose Universal if unsure of your architecture.";
  get("notes").hidden = false;
  get("notes").querySelector("p").textContent = notes;

  const dialog = get("request");
  const retry = get("retry");
  const steps = get("install").cloneNode(true);
  steps.removeAttribute("id");
  get("steps").append(steps);
  get("close-request").onclick = () => dialog.close();
  get("guide").onclick = () => dialog.close();

  // Keep the page in place even if GitHub returns an HTML error.
  const target = document.createElement("iframe");
  target.hidden = true;
  target.title = "APK download";
  document.body.append(target);
  function unavailable(message, title = "Download unavailable") {
    get("result").textContent = title;
    get("instructions").hidden = true;
    get("reason").textContent = message;
    retry.textContent = "Retry download";
  }
  document.addEventListener("securitypolicyviolation", (e) => {
    if (e.effectiveDirective === "frame-src" && dialog.open)
      unavailable("The browser blocked this request. Check installation help.");
  });
  function request(file) {
    retry.onclick = () => request(file);
    get("result").textContent = "Preparing download…";
    if (!dialog.open) dialog.showModal();
    if (!navigator.onLine) {
      unavailable("Reconnect and try again.", "Network unavailable");
      return;
    }
    try {
      target.src = base + version + "/" + file.name;
      // Dispatch immediately while the click is active. Let the status paint before updating it.
      requestAnimationFrame(() =>
        requestAnimationFrame(() => {
          if (get("result").textContent === "Preparing download…")
            get("result").textContent = "Your download has been requested.";
        }),
      );
      get("instructions").hidden = false;
      get("reason").textContent = file.arch + " APK · " + advice;
      retry.textContent = "Download again";
    } catch {
      unavailable("Could not request the APK. Please try again.");
    }
  }
  for (const file of files) {
    const info =
      (file.arch === "ARM64" ? "ARM64 (recommended)" : file.arch) +
      " · " +
      file.bytes.toLocaleString() +
      " bytes · SHA-256 " +
      file.sha256;
    if (file.arch === "ARM64") {
      get("checksum").textContent = info;
      document.querySelectorAll("[data-apk]").forEach((button) => {
        button.disabled = false;
        button.onclick = () => request(file);
      });
    } else {
      const advanced = get("advanced");
      advanced.hidden = false;
      const button = document.createElement("button");
      button.textContent = "Download " + file.arch + " APK";
      button.onclick = () => request(file);
      const checksum = document.createElement("p");
      checksum.textContent = info;
      advanced.append(button, checksum);
    }
  }
}
showRelease();
