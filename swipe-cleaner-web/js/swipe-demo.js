const photos = [
  "1501785888041-af3ef285b470",
  "1470770841072-f978cf4d019e",
  "1470071459604-3b5ec3a7fe05",
  "1500530855697-b586d89ba3ee",
];
const deck = document.querySelector("#deck");
const image = deck.querySelector("img");
const badge = deck.querySelector("strong");
const modes = [...document.querySelectorAll(".modes button")];
const actions = document.querySelector("#actions");
const statusLine = document.querySelector("output");
const arrows = { Left: "←", Right: "→", Up: "↑", Down: "↓" };
const buttons = {};
let choices, start, animation;
let historyStack = [];

function resetDrag() {
  start = null;
  image.style.transform = "";
  badge.textContent = "";
}
function render(message = "") {
  const count = historyStack.length;
  const done = count === photos.length;
  image.hidden = done;
  if (!done) image.src = "assets/" + photos[count] + ".jpg";
  badge.textContent = done ? "All reviewed" : "";
  for (const key in choices) buttons[key].disabled = done;
  buttons.Undo.disabled = !count;
  buttons.Reset.disabled = !count;
  statusLine.textContent =
    message + count + " of " + photos.length + " reviewed";
}
function decide(key) {
  const action = choices[key];
  if (!action || historyStack.length === photos.length || animation) return;
  resetDrag();
  historyStack.push(action);
  const finish = () => {
    animation = null;
    render(
      {
        Delete: "Marked for deletion",
        Move: "Marked for Trips",
        Keep: "Kept",
        Skip: "Skipped",
      }[action] + " · ",
    );
  };
  if (matchMedia("(prefers-reduced-motion: reduce)").matches) return finish();
  const end = {
    Left: "-110%,0",
    Right: "110%,0",
    Up: "0,-110%",
    Down: "0,110%",
  };
  animation = image.animate(
    [{ transform: "translate(" + end[key] + ")", opacity: 0 }],
    180,
  );
  animation.onfinish = finish;
}
function cancelMotion() {
  animation?.cancel();
  animation = null;
  resetDrag();
}
function mode(index) {
  cancelMotion();
  historyStack = [];
  modes.forEach((button, i) =>
    button.setAttribute("aria-pressed", i === index),
  );
  choices = index
    ? { Left: "Delete", Right: "Move", Up: "Keep", Down: "Skip" }
    : { Left: "Delete", Right: "Keep" };
  document.querySelector("#hint").textContent = index
    ? "Left marks for deletion. Right queues a move to Trips. Swipe up to keep or down to skip."
    : "Swipe left to mark for deletion. Swipe right to keep.";
  actions.replaceChildren();
  for (const key of [...Object.keys(choices), "Undo", "Reset"]) {
    const button = (buttons[key] = document.createElement("button"));
    button.textContent = choices[key] ? arrows[key] + " " + choices[key] : key;
    button.className = choices[key] || "";
    button.onclick = () => {
      if (choices[key]) return decide(key);
      cancelMotion();
      if (key === "Undo") historyStack.pop();
      else historyStack = [];
      render();
    };
    actions.append(button);
  }
  render();
}
modes.forEach((button, i) => (button.onclick = () => mode(i)));
mode(0);
deck.onkeydown = (e) => {
  if (e.key.startsWith("Arrow") && choices[e.key.slice(5)]) {
    e.preventDefault();
    if (!e.repeat) decide(e.key.slice(5));
  }
};
deck.onpointerdown = (e) => {
  if (!e.isPrimary || e.button || image.hidden || animation) return;
  deck.setPointerCapture(e.pointerId);
  start = e;
};
function drag(e) {
  const x = e.clientX - start.clientX,
    y = e.clientY - start.clientY;
  const key =
    Math.abs(x) > Math.abs(y)
      ? x < 0
        ? "Left"
        : "Right"
      : y < 0
        ? "Up"
        : "Down";
  image.style.transform =
    "translate(" + x + "px," + y + "px) rotate(" + x / 15 + "deg)";
  return Math.max(Math.abs(x), Math.abs(y)) >= 48 ? key : "";
}
deck.onpointermove = (e) => {
  if (start?.pointerId === e.pointerId)
    badge.textContent = choices[drag(e)] || "";
};
deck.onpointerup = (e) => {
  if (start?.pointerId !== e.pointerId) return;
  const key = drag(e);
  resetDrag();
  decide(key);
};
deck.onlostpointercapture = (e) => {
  if (start?.pointerId === e.pointerId) resetDrag();
};
