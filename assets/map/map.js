"use strict";

const find = (id) => document.getElementById(id);
const stage = find("stage");
const board = find("board");
const lines = find("lines");
const cards = find("cards");
const canvas = find("files");
const pen = canvas.getContext("2d");
const panel = find("panel");
const tip = find("tip");
const notice = find("notice");
const loading = find("loading");
const search = find("search");
const results = find("results");
const root = document.documentElement;
const calm = matchMedia("(prefers-reduced-motion: reduce)");
const { cardWidth, cardHeight, columnGap, rowGap } = Layout;
const columnLimit = 11;

let key = null;
let data = null;
let uses = [];
let usedBy = [];
let view = { kind: "areas", path: "" };
let past = [];
let camera = { x: 0, y: 0, scale: 1 };
let scene = null;
let field = null;
let chosen = null;
let hovered = null;
let drawn = 0;
let answers = new Map();
let fields = new Map();
let motion = "full";

const still = () => motion === "off" || calm.matches;
const plural = (count, word) => `${count.toLocaleString()} ${word}${count === 1 ? "" : "s"}`;
const nameOf = (path) => path.split("/").pop();
const folderOf = (path) => path.split("/").slice(0, -1).join("/") || "project folder";
const within = (path, folder) => folder === "" || path.startsWith(`${folder}/`);
const clamp = (value, low, high) => Math.min(high, Math.max(low, value));

const make = (tag, options = {}, ...children) => {
  const element = document.createElement(tag);
  for (const [name, value] of Object.entries(options)) {
    if (name === "click") element.addEventListener("click", value);
    else if (name === "class") element.className = value;
    else element.setAttribute(name, value);
  }
  element.append(...children);
  return element;
};

const draw = (tag, attributes) => {
  const element = document.createElementNS("http://www.w3.org/2000/svg", tag);
  for (const [name, value] of Object.entries(attributes)) element.setAttribute(name, value);
  return element;
};

const say = (text, stay = false) => {
  notice.textContent = text;
  notice.hidden = false;
  clearTimeout(say.timer);
  if (stay) loading.hidden = true;
  if (!stay) say.timer = setTimeout(() => (notice.hidden = true), 2600);
};

const ask = async (path, query = {}) => {
  const response = await fetch(`${path}?${new URLSearchParams(query)}`, { method: "POST", headers: { "X-Key": key } });
  if (response.status === 409) {
    await load();
    throw new Error("changed");
  }
  if (!response.ok) throw new Error(String(response.status));
  return response.json();
};

const remembered = (path, query) => {
  const name = `${data.version} ${path} ${JSON.stringify(query)}`;
  if (!answers.has(name)) {
    const answer = ask(path, { ...query, version: data.version });
    answers.set(name, answer);
    answer.catch(() => answers.delete(name));
  }
  return answers.get(name);
};

const wear = (theme) => {
  for (const name of ["page", "ink", "quiet", "accent"]) {
    if (/^#[0-9a-f]{6}$/.test(theme[name])) root.style.setProperty(`--${name}`, theme[name]);
  }
  root.toggleAttribute("data-light", !theme.dark);
  root.style.colorScheme = theme.dark ? "dark" : "light";
  motion = ["full", "subtle", "off"].includes(theme.motion) ? theme.motion : "full";
  root.dataset.motion = still() ? "off" : motion;
  colors = null;
  paint();
};

let colors = null;
const palette = () => {
  if (!colors) {
    const style = getComputedStyle(root);
    const read = (name) => style.getPropertyValue(name).trim();
    colors = { page: read("--page"), ink: read("--ink"), quiet: read("--quiet"), accent: read("--accent") };
    colors.areas = [1, 2, 3].map((number) => read(`--area-${number}`));
  }
  return colors;
};
const areaColor = (area) => palette().areas[area - 1] ?? palette().quiet;
const areaVariable = (area) => (area <= 3 ? `var(--area-${area})` : "var(--quiet)");

const openFile = async (file) => {
  try {
    await ask("/open", { file, version: data.version });
    say(`${data.labels[file]} is open in Darkmatter`);
  } catch {
    say("That file could not be opened");
  }
};

const go = (next, remember = true) => {
  if (remember) past.push(view);
  view = next;
  chosen = view.kind === "file" ? view.file : null;
  hovered = null;
  tip.hidden = true;
  return show();
};

const back = () => {
  if (past.length) go(past.pop(), false);
};

const showFile = (file) => go({ kind: "file", file });

const trail = () => {
  const parts = [make("button", { click: () => go({ kind: "areas", path: "" }) }, data.name)];
  const path = view.kind === "file" ? data.files[view.file] : view.path;
  const steps = path ? path.split("/") : [];
  steps.forEach((step, index) => {
    const here = steps.slice(0, index + 1).join("/");
    const last = view.kind === "file" && index === steps.length - 1;
    parts.push(make("span", {}, "/"));
    parts.push(make("button", { click: () => (last ? null : go({ kind: "areas", path: here })) }, step));
  });
  find("trail").replaceChildren(...parts);
  find("back").disabled = past.length === 0;
  find("view-areas").setAttribute("aria-pressed", view.kind !== "all");
  find("view-files").setAttribute("aria-pressed", view.kind === "all");
};

const row = (label, detail, action, title) => {
  const button = make("button", { class: "row", title: title ?? label }, make("span", {}, label), make("small", {}, detail));
  button.addEventListener("click", action);
  return button;
};

const list = (heading, items) => (items.length ? [make("h2", {}, heading), ...items] : []);
const fileRow = (file, detail) => row(data.labels[file], detail, () => showFile(file), data.files[file]);
const byUse = (files) => [...files].sort((a, b) => usedBy[b].size - usedBy[a].size || data.files[a].localeCompare(data.files[b]));

const areaPanel = (answer, path) => {
  const count = answer.areas.reduce((sum, area) => sum + area.files.length, 0);
  panel.replaceChildren(
    make("h1", {}, path || data.name),
    make("p", { class: "muted" }, plural(count, "file")),
    ...list("Most used", answer.most_used.map((item) => fileRow(item.file, `used by ${item.count}`))),
    ...list("Good places to start", answer.starts.map((item) => fileRow(item.file, `leads to ${item.count}`))),
    ...list(
      "Going round in circles",
      answer.circles.slice(0, 8).map((circle) =>
        row(circle.slice(0, 3).map((file) => data.labels[file]).join(" ↔ "), plural(circle.length, "file"), () => showFile(circle[0])),
      ),
    ),
  );
  panel.scrollTop = 0;
};

const filePanel = async (file) => {
  const shown = data.version;
  const links = (map) => byUse(map.keys()).map((other) => fileRow(other, map.get(other).slice(0, 2).join(", ")));
  const parts = (related) => [
    make("h1", {}, data.labels[file]),
    make("p", { class: "muted" }, folderOf(data.files[file])),
    make("button", { class: "main", click: () => openFile(file) }, "Open in Darkmatter"),
    ...(view.kind === "all" ? [row("See its links as a chart", "", () => showFile(file))] : []),
    ...list("Goes together with", related.map((item) => fileRow(item.file, item.why))),
    ...list(`Used by ${plural(usedBy[file].size, "file")}`, links(usedBy[file])),
    ...list(`Uses ${plural(uses[file].size, "file")}`, links(uses[file])),
  ];
  panel.replaceChildren(...parts([]));
  panel.scrollTop = 0;
  const answer = await remembered("/file", { file }).catch(() => null);
  if (answer && chosen === file && shown === data.version) panel.replaceChildren(...parts(answer.related));
};

const linkPanel = (link) => {
  const from = scene.nodes.get(link.from);
  const to = scene.nodes.get(link.to);
  const inside = new Set(to.files);
  const pairs = from.files.flatMap((file) => [...uses[file].keys()].filter((other) => inside.has(other)).map((other) => [file, other]));
  panel.replaceChildren(
    make("h1", {}, `${from.title} → ${to.title}`),
    make("p", { class: "muted" }, plural(pairs.length, "link")),
    ...pairs.slice(0, 200).map(([file, other]) => row(data.labels[file], data.labels[other], () => showFile(file), data.files[file])),
  );
  panel.scrollTop = 0;
};

const place = (settle = false) => {
  if (scene) {
    board.classList.toggle("settling", settle && !still());
    board.style.transform = `translate(${camera.x}px, ${camera.y}px) scale(${camera.scale})`;
  }
  paint();
};

const bounds = () => {
  const spots = scene
    ? [...scene.nodes.values()].flatMap((node) => [node, { x: node.x + cardWidth, y: node.y + cardHeight }])
    : (field?.points ?? []);
  if (!spots.length) return { left: 0, top: 0, right: 1, bottom: 1 };
  return spots.reduce(
    (box, spot) => ({
      left: Math.min(box.left, spot.x),
      top: Math.min(box.top, spot.y),
      right: Math.max(box.right, spot.x),
      bottom: Math.max(box.bottom, spot.y),
    }),
    { left: Infinity, top: Infinity, right: -Infinity, bottom: -Infinity },
  );
};

const fit = (settle = true) => {
  const box = bounds();
  const width = stage.clientWidth;
  const height = stage.clientHeight;
  const scale = clamp(Math.min((width - 90) / (box.right - box.left), (height - 120) / (box.bottom - box.top)), 0.08, scene ? 1.15 : 2);
  camera = { scale, x: width / 2 - ((box.left + box.right) / 2) * scale, y: height / 2 - ((box.top + box.bottom) / 2) * scale };
  place(settle);
};

const zoom = (factor, x = stage.clientWidth / 2, y = stage.clientHeight / 2, settle = false) => {
  const scale = clamp(camera.scale * factor, 0.08, 5);
  const change = scale / camera.scale;
  camera = { scale, x: x - (x - camera.x) * change, y: y - (y - camera.y) * change };
  if (field) field.moved = true;
  place(settle);
};

const curve = (link) => {
  const from = scene.nodes.get(link.back ? link.to : link.from);
  const to = scene.nodes.get(link.back ? link.from : link.to);
  const middle = cardHeight / 2 + (link.back ? 14 : 0);
  const points = [{ x: from.x + cardWidth, y: from.y + middle }];
  for (const slot of link.route.slice(1, -1)) {
    points.push({ x: slot.x, y: slot.y + middle }, { x: slot.x + cardWidth, y: slot.y + middle });
  }
  points.push({ x: to.x, y: to.y + middle });
  let path = `M${points[0].x} ${points[0].y}`;
  for (let step = 1; step < points.length; step++) {
    const before = points[step - 1];
    const after = points[step];
    const bend = Math.max(Math.abs(after.x - before.x) / 2, 30);
    path += step % 2 ? `C${before.x + bend} ${before.y},${after.x - bend} ${after.y},${after.x} ${after.y}` : `L${after.x} ${after.y}`;
  }
  return path;
};

const redraw = (moved) => {
  for (const link of scene.links) {
    if (moved && link.from !== moved && link.to !== moved) continue;
    const path = curve(link);
    link.line.setAttribute("d", path);
    link.target.setAttribute("d", path);
  }
};

const light = (id) => {
  if (!scene) return;
  board.classList.toggle("focused", id != null);
  const lit = new Set([id]);
  for (const link of scene.links) {
    const on = id === link || link.from === id || link.to === id;
    link.line.classList.toggle("lit", on);
    if (on) lit.add(link.from).add(link.to);
  }
  for (const [name, node] of scene.nodes) node.element.classList.toggle("lit", lit.has(name));
};

const point = (event) => {
  const box = stage.getBoundingClientRect();
  return { x: event.clientX - box.left, y: event.clientY - box.top };
};

const explain = (text, event) => {
  tip.textContent = text;
  tip.hidden = false;
  const { x, y } = point(event);
  tip.style.left = `${clamp(x + 14, 8, stage.clientWidth - tip.offsetWidth - 8)}px`;
  tip.style.top = `${clamp(y + 18, 8, stage.clientHeight - tip.offsetHeight - 8)}px`;
};

const track = (event, moving, done) => {
  const start = { x: event.clientX, y: event.clientY };
  let last = start;
  let far = false;
  const move = (now) => {
    if (now.pointerId !== event.pointerId) return;
    far ||= Math.hypot(now.clientX - start.x, now.clientY - start.y) > 4;
    if (far) moving(now.clientX - last.x, now.clientY - last.y);
    last = { x: now.clientX, y: now.clientY };
  };
  const stop = (now) => {
    if (now.pointerId !== event.pointerId) return;
    removeEventListener("pointermove", move);
    removeEventListener("pointerup", stop);
    removeEventListener("pointercancel", stop);
    done(far || now.type === "pointercancel");
  };
  addEventListener("pointermove", move);
  addEventListener("pointerup", stop);
  addEventListener("pointercancel", stop);
};

const hold = (id, node) => (event) => {
  if (event.button !== 0) return;
  event.stopPropagation();
  node.element.classList.add("held");
  track(
    event,
    (dx, dy) => {
      node.x += dx / camera.scale;
      node.y += dy / camera.scale;
      node.element.style.translate = `${node.x}px ${node.y}px`;
      redraw(id);
    },
    (dragged) => {
      node.element.classList.remove("held");
      node.dragged = dragged;
    },
  );
};

const stageCards = (nodes, links) => {
  field = null;
  canvas.hidden = true;
  board.hidden = false;
  const before = scene?.nodes;
  scene = { nodes, links };
  for (const [id, node] of nodes) {
    const element = make(
      "button",
      { class: `card ${node.style ?? ""}`, "aria-label": `${node.title}, ${node.detail}` },
      make("b", {}, node.title),
      make("small", {}, node.detail),
    );
    element.style.setProperty("--mark", node.mark ?? "var(--quiet)");
    element.style.translate = `${node.x}px ${node.y}px`;
    element.addEventListener("pointerdown", hold(id, node));
    element.addEventListener("pointerenter", () => light(id));
    element.addEventListener("pointerleave", () => light(null));
    element.addEventListener("focus", () => element.matches(":focus-visible") && light(id));
    element.addEventListener("blur", () => light(null));
    element.addEventListener("click", () => {
      if (!node.dragged) node.action();
      node.dragged = false;
    });
    node.element = element;
  }
  const parts = links.flatMap((link) => {
    link.line = draw("path", { class: link.back ? "link return" : "link", "stroke-width": clamp(1 + Math.sqrt(link.count) * 0.7, 1.5, 7) });
    link.target = draw("path", { class: "grab" });
    link.target.addEventListener("pointermove", (event) => {
      light(link);
      explain(link.about, event);
    });
    link.target.addEventListener("pointerleave", () => {
      light(null);
      tip.hidden = true;
    });
    link.target.addEventListener("pointerdown", (event) => event.stopPropagation());
    if (link.action) link.target.addEventListener("click", link.action);
    return [link.line, link.target];
  });
  lines.replaceChildren(...parts);
  cards.replaceChildren(...[...nodes.values()].map((node) => node.element));
  light(null);
  redraw();
  fit(false);
  if (still()) return;
  const time = motion === "subtle" ? 140 : 340;
  const ease = "cubic-bezier(0.2, 0.8, 0.2, 1)";
  for (const [id, node] of nodes) {
    const old = before?.get(id);
    const from = old ? { translate: `${old.x}px ${old.y}px` } : { opacity: 0, translate: `${node.x}px ${node.y + 10}px` };
    node.element.animate([from, {}], { duration: time, easing: ease });
  }
  for (const link of links) {
    link.line.animate([{ strokeOpacity: 0 }, {}], { duration: time, delay: time / 2, fill: "backwards", easing: ease });
  }
};

const showAreas = async () => {
  const wanted = view;
  const answer = await remembered("/area", { path: view.path });
  if (view !== wanted) return;
  if (answer.areas.length <= 1) {
    view = { kind: "all", path: view.path };
    return showAll();
  }
  const links = answer.areas.flatMap((area) => area.uses.map((use) => ({ from: area.path, to: use.to, count: use.count })));
  const { spots, routes } = Layout.layered(answer.areas.map((area) => area.path), links);
  const nodes = new Map(
    answer.areas.map((area) => {
      const short = view.path && within(area.path, view.path) ? area.path.slice(view.path.length + 1) : area.path;
      return [
        area.path,
        {
          ...spots.get(area.path),
          title: area.loose ? "Files here" : short,
          detail: plural(area.files.length, "file"),
          files: area.files,
          mark: areaVariable(data.area_of[area.files[0]]),
          action: () => (area.loose ? loosePanel(area) : go({ kind: "areas", path: area.path })),
        },
      ];
    }),
  );
  for (const link of routes) {
    link.about = `${nodes.get(link.from).title} uses ${nodes.get(link.to).title}: ${plural(link.count, "link")}`;
    link.action = () => linkPanel(link);
  }
  find("hint").textContent = "Lines run left to right, from an area to what it uses. Dotted lines run back. Click an area to look inside, or a line for its files.";
  areaPanel(answer, view.path);
  stageCards(nodes, routes);
};

const loosePanel = (area) =>
  panel.replaceChildren(make("h1", {}, "Files here"), ...byUse(area.files).map((file) => fileRow(file, `used by ${usedBy[file].size}`)));

const showLinks = () => {
  const file = view.file;
  const nodes = new Map();
  const links = [];
  const column = (map, side) => {
    const sorted = byUse(map.keys());
    const kept = sorted.length > columnLimit ? sorted.slice(0, columnLimit - 1) : sorted;
    const rest = sorted.length - kept.length;
    const size = kept.length + (rest ? 1 : 0);
    const spot = (index) => ({ x: side * (cardWidth + columnGap), y: (index - (size - 1) / 2) * (cardHeight + rowGap) });
    const join = (id, about, count) => {
      const [from, to] = side < 0 ? [id, file] : [file, id];
      links.push({ from, to, count, about, route: [] });
    };
    kept.forEach((other, index) => {
      const id = map === uses && usedBy[file].has(other) ? `${other} again` : other;
      nodes.set(id, {
        ...spot(index),
        title: data.labels[other],
        detail: folderOf(data.files[other]),
        mark: areaVariable(data.area_of[other]),
        action: () => showFile(other),
      });
      const names = map.get(other);
      join(id, names.length ? `Shares ${names.join(", ")}` : "Uses the whole file", names.length || 1);
    });
    if (rest) {
      const id = `more ${side}`;
      nodes.set(id, { ...spot(kept.length), title: `${rest} more`, detail: "Listed on the right", style: "more", action: () => panel.querySelector("h2")?.scrollIntoView() });
      join(id, plural(rest, "more file"), 1);
    }
  };
  column(usedBy[file], -1);
  nodes.set(file, {
    x: 0,
    y: 0,
    title: data.labels[file],
    detail: "Click to open",
    style: "center",
    mark: areaVariable(data.area_of[file]),
    action: () => openFile(file),
  });
  column(uses[file], 1);
  find("hint").textContent = "Left: files that use it. Right: files it uses. Hold the mouse over a line to see what they share.";
  filePanel(file);
  stageCards(nodes, links);
};

const buildField = (path) => {
  const files = data.files.flatMap((name, file) => (name && within(name, path) ? [file] : []));
  const inside = new Set(files);
  const joined = files.filter((file) => [...uses[file].keys(), ...usedBy[file].keys()].some((other) => inside.has(other)));
  const areas = [...new Set(joined.map((file) => data.area_of[file]))].sort((a, b) => a - b);
  const spread = Math.sqrt(joined.length) * 24;
  const homes = Object.fromEntries(
    areas.map((area, index) => {
      const angle = (index / areas.length) * Math.PI * 2 - Math.PI / 2;
      const away = areas.length === 1 ? 0 : spread;
      return [area, { x: Math.cos(angle) * away * 1.5, y: Math.sin(angle) * away }];
    }),
  );
  const points = joined.map((file, index) => {
    const home = homes[data.area_of[file]];
    const angle = index * 2.39996;
    const away = Math.sqrt(index) * 9;
    const size = 3 + Math.min(Math.sqrt(usedBy[file].size) * 1.5, 13);
    return { file, area: data.area_of[file], size, degree: 0, x: home.x + Math.cos(angle) * away, y: home.y + Math.sin(angle) * away, vx: 0, vy: 0 };
  });
  const of = new Map(points.map((spot) => [spot.file, spot]));
  const links = points.flatMap((from) => [...uses[from.file].keys()].filter((to) => of.has(to)).map((to) => [from, of.get(to)]));
  for (const [from, to] of links) {
    from.degree++;
    to.degree++;
  }
  const important = [...points].sort((a, b) => b.size - a.size || b.degree - a.degree);
  return { points, links, of, areas, important, alone: files.length - joined.length, simulation: Layout.simulation(points, links, homes), moved: false };
};

const showAll = () => {
  scene = null;
  board.hidden = true;
  canvas.hidden = false;
  if (!fields.has(view.path)) fields.set(view.path, buildField(view.path));
  field = fields.get(view.path);
  const alone = field.alone ? ` ${plural(field.alone, "file")} without links ${field.alone === 1 ? "is" : "are"} left out.` : "";
  find("hint").textContent = field.points.length
    ? `Larger dots are used by more files. Click one to follow its links, double-click to open it.${alone}`
    : "No links between the files here.";
  if (chosen) filePanel(chosen);
  else
    remembered("/area", { path: view.path })
      .then((answer) => view.kind === "all" && !chosen && areaPanel(answer, view.path))
      .catch(() => {});
  trail();
  fit(false);
  run();
};

const run = () => {
  if (!field || run.busy) return;
  run.busy = true;
  const frame = () => {
    run.busy = false;
    if (!field) return;
    const until = performance.now() + (still() ? 400 : 10);
    do field.simulation.step();
    while (!field.simulation.resting() && performance.now() < until);
    if (field.moved) paint();
    else fit(false);
    if (!field.simulation.resting()) {
      run.busy = true;
      requestAnimationFrame(frame);
    }
  };
  requestAnimationFrame(frame);
};

const paint = () => {
  if (field && !drawn) drawn = requestAnimationFrame(paintField);
};

const paintField = () => {
  drawn = 0;
  if (!field) return;
  const ratio = devicePixelRatio || 1;
  const width = stage.clientWidth;
  const height = stage.clientHeight;
  if (canvas.width !== Math.round(width * ratio) || canvas.height !== Math.round(height * ratio)) {
    canvas.width = Math.round(width * ratio);
    canvas.height = Math.round(height * ratio);
  }
  const { page, ink, quiet, accent } = palette();
  const { scale } = camera;
  const at = (spot) => ({ x: spot.x * scale + camera.x, y: spot.y * scale + camera.y });
  pen.setTransform(ratio, 0, 0, ratio, 0, 0);
  pen.clearRect(0, 0, width, height);
  const focus = hovered ?? chosen;
  const near = focus && field.of.has(focus) ? new Set([focus, ...uses[focus].keys(), ...usedBy[focus].keys()]) : null;
  const strokes = (color, alpha, thickness, wanted) => {
    pen.beginPath();
    for (const [from, to] of field.links) {
      if (!wanted(from, to)) continue;
      const start = at(from);
      const end = at(to);
      pen.moveTo(start.x, start.y);
      pen.lineTo(end.x, end.y);
    }
    pen.globalAlpha = alpha;
    pen.strokeStyle = color;
    pen.lineWidth = thickness;
    pen.stroke();
  };
  strokes(quiet, near ? 0.07 : 0.2, 1, () => true);
  if (near) strokes(accent, 0.9, 1.5, (from, to) => from.file === focus || to.file === focus);
  const grow = clamp(Math.sqrt(scale), 0.45, 1.8);
  for (const spot of field.points) {
    const { x, y } = at(spot);
    pen.globalAlpha = !near || near.has(spot.file) ? 1 : 0.18;
    pen.beginPath();
    pen.arc(x, y, spot.size * grow, 0, Math.PI * 2);
    pen.fillStyle = areaColor(spot.area);
    pen.fill();
    pen.lineWidth = 1.5;
    pen.strokeStyle = page;
    pen.stroke();
    if (spot.file === data.here || spot.file === focus) {
      pen.beginPath();
      pen.arc(x, y, spot.size * grow + 4, 0, Math.PI * 2);
      pen.strokeStyle = accent;
      pen.lineWidth = 2;
      pen.stroke();
    }
  }
  const taken = [];
  pen.textBaseline = "middle";
  pen.lineJoin = "round";
  const write = (text, x, y, font, color, centered, force) => {
    pen.font = font;
    const long = pen.measureText(text).width;
    const left = centered ? x - long / 2 : x;
    const box = [left - 4, y - 10, left + long + 4, y + 10];
    if (box[2] < 0 || box[0] > width || box[3] < 0 || box[1] > height) return;
    if (!force && taken.some((other) => box[0] < other[2] && box[2] > other[0] && box[1] < other[3] && box[3] > other[1])) return;
    taken.push(box);
    pen.globalAlpha = 1;
    pen.lineWidth = 4;
    pen.strokeStyle = page;
    pen.strokeText(text, left, y);
    pen.fillStyle = color;
    pen.fillText(text, left, y);
  };
  const family = 'Inter, "Segoe UI", system-ui, sans-serif';
  if (near) {
    const names = field.important.filter((spot) => near.has(spot.file)).slice(0, 40);
    names.sort((a, b) => (b.file === focus) - (a.file === focus));
    for (const spot of names) {
      const { x, y } = at(spot);
      write(data.labels[spot.file], x + spot.size * grow + 6, y, `${spot.file === focus ? 600 : 400} 12.5px ${family}`, ink, false, spot.file === focus);
    }
    return;
  }
  for (const area of field.areas) {
    const members = field.points.filter((spot) => spot.area === area);
    if (members.length < field.points.length * 0.03 && scale < 1) continue;
    const top = at({
      x: members.reduce((sum, spot) => sum + spot.x, 0) / members.length,
      y: Math.min(...members.map((spot) => spot.y)),
    });
    write(data.legend[area - 1].path || "Files here", top.x, top.y - 18, `600 14px ${family}`, ink, true, false);
  }
  const shown = clamp(Math.round(scale * scale * 60), 8, 160);
  for (const spot of field.important.slice(0, shown)) {
    const { x, y } = at(spot);
    write(data.labels[spot.file], x + spot.size * grow + 6, y, `400 12px ${family}`, quiet, false, false);
  }
};

const under = (event) => {
  const { x, y } = point(event);
  const grow = clamp(Math.sqrt(camera.scale), 0.45, 1.8);
  let best = null;
  let closest = Infinity;
  for (const spot of field.points) {
    const away = Math.hypot(spot.x * camera.scale + camera.x - x, spot.y * camera.scale + camera.y - y);
    if (away < Math.max(spot.size * grow + 4, 11) && away < closest) {
      closest = away;
      best = spot;
    }
  }
  return best;
};

stage.addEventListener("pointerdown", (event) => {
  if (event.button !== 0 || event.target.closest("button")) return;
  const spot = field && under(event);
  stage.classList.add("moving");
  board.classList.remove("settling");
  if (field) field.moved = true;
  if (spot) spot.held = true;
  track(
    event,
    (dx, dy) => {
      if (spot) {
        spot.x += dx / camera.scale;
        spot.y += dy / camera.scale;
        field.simulation.warm();
        run();
        paint();
      } else {
        camera.x += dx;
        camera.y += dy;
        place();
      }
    },
    (dragged) => {
      stage.classList.remove("moving");
      if (spot) spot.held = false;
      if (dragged || !field) return;
      chosen = spot ? spot.file : null;
      if (chosen) filePanel(chosen);
      paint();
    },
  );
});

stage.addEventListener("pointermove", (event) => {
  if (!field || event.buttons) return;
  const spot = event.target === canvas ? under(event) : null;
  if (spot) explain(`${data.files[spot.file]} · used by ${usedBy[spot.file].size}, uses ${uses[spot.file].size}`, event);
  else tip.hidden = true;
  if (hovered !== (spot?.file ?? null)) {
    hovered = spot?.file ?? null;
    canvas.style.cursor = spot ? "pointer" : "";
    paint();
  }
});

stage.addEventListener("pointerleave", () => {
  hovered = null;
  tip.hidden = true;
  paint();
});

canvas.addEventListener("dblclick", (event) => {
  const spot = field && under(event);
  if (spot) openFile(spot.file);
});

stage.addEventListener(
  "wheel",
  (event) => {
    event.preventDefault();
    const { x, y } = point(event);
    const amount = event.deltaMode === 1 ? event.deltaY * 18 : event.deltaY;
    zoom(Math.exp(-clamp(amount, -160, 160) * (event.ctrlKey ? 0.008 : 0.0018)), x, y);
  },
  { passive: false },
);

new ResizeObserver(() => (field && !field.moved ? fit(false) : place())).observe(stage);

let matches = [];
let marked = 0;

const hideResults = () => {
  results.hidden = true;
  matches = [];
};

const score = (file, words) => {
  const path = data.files[file].toLowerCase();
  const name = nameOf(path);
  let total = 0;
  for (const word of words) {
    if (!path.includes(word)) return -1;
    total += name.startsWith(word) ? 4 : name.includes(word) ? 2 : 0;
  }
  return total + Math.min(usedBy[file].size, 50) / 100;
};

const lookUp = () => {
  const words = search.value.toLowerCase().split(/\s+/).filter(Boolean);
  if (!words.length) return hideResults();
  matches = data.files
    .flatMap((name, file) => (name ? [{ file, score: score(file, words) }] : []))
    .filter((match) => match.score >= 0)
    .sort((a, b) => b.score - a.score)
    .slice(0, 12);
  marked = 0;
  listResults();
};

const listResults = () => {
  results.hidden = false;
  if (!matches.length) return results.replaceChildren(make("li", { class: "muted" }, "No file has that name"));
  results.replaceChildren(
    ...matches.map(({ file }, index) => {
      const item = make("li", { role: "option", "aria-selected": index === marked }, data.labels[file], make("small", {}, `  ${folderOf(data.files[file])}`));
      item.addEventListener("pointerdown", (event) => {
        event.preventDefault();
        pickResult(index);
      });
      return item;
    }),
  );
};

const pickResult = (index) => {
  const match = matches[index];
  if (!match) return;
  search.value = "";
  hideResults();
  search.blur();
  showFile(match.file);
};

search.addEventListener("input", lookUp);
search.addEventListener("blur", hideResults);
search.addEventListener("keydown", (event) => {
  if (event.key === "ArrowDown" || event.key === "ArrowUp") {
    event.preventDefault();
    if (!matches.length) return;
    marked = (marked + (event.key === "ArrowDown" ? 1 : -1) + matches.length) % matches.length;
    listResults();
  } else if (event.key === "Enter") {
    pickResult(marked);
  } else if (event.key === "Escape") {
    search.value = "";
    search.blur();
  }
});

find("back").addEventListener("click", back);
find("closer").addEventListener("click", () => zoom(1.3, undefined, undefined, true));
find("further").addEventListener("click", () => zoom(1 / 1.3, undefined, undefined, true));
find("fit").addEventListener("click", () => fit());
const scope = () => (view.kind === "file" ? data.files[view.file].split("/").slice(0, -1).join("/") : view.path);
find("view-areas").addEventListener("click", () => view.kind !== "areas" && go({ kind: "areas", path: "" }));
find("view-files").addEventListener("click", () => view.kind !== "all" && go({ kind: "all", path: view.kind === "file" ? "" : scope() }));

addEventListener("keydown", (event) => {
  if (!data || event.target === search || event.ctrlKey || event.metaKey || event.altKey) return;
  const actions = {
    "/": () => search.focus(),
    Backspace: back,
    Escape: back,
    f: () => fit(),
    "+": () => zoom(1.3, undefined, undefined, true),
    "=": () => zoom(1.3, undefined, undefined, true),
    "-": () => zoom(1 / 1.3, undefined, undefined, true),
    o: () => chosen && openFile(chosen),
  };
  if (actions[event.key]) {
    event.preventDefault();
    actions[event.key]();
  }
});

const show = async () => {
  trail();
  try {
    if (view.kind === "file") showLinks();
    else if (view.kind === "all") showAll();
    else await showAreas();
  } catch (problem) {
    if (problem.message !== "changed") say("The map could not be drawn. Open it again from Darkmatter.", true);
  }
};

const load = async () => {
  const before = data;
  const fresh = await ask("/data");
  for (const name of ["files", "labels", "tests", "area_of"]) fresh[name].unshift(null);
  data = fresh;
  document.title = `${data.name} · Code Map`;
  answers = new Map();
  fields = new Map();
  uses = data.files.map(() => new Map());
  usedBy = data.files.map(() => new Map());
  for (const [from, to, names] of data.links) {
    uses[from].set(to, names);
    usedBy[to].set(from, names);
  }
  wear(data.theme);
  const carry = (old) => {
    if (old.kind !== "file") return old;
    const file = data.files.indexOf(before.files[old.file]);
    return file > 0 ? { kind: "file", file } : { kind: "areas", path: "" };
  };
  if (before) {
    past = past.map(carry);
    view = carry(view);
  } else if (data.start) view = { kind: "file", file: data.start };
  chosen = view.kind === "file" ? view.file : null;
  hovered = null;
  if (data.files.length === 1) return say("No code here that Darkmatter can map", true);
  await show();
  loading.hidden = true;
};

const listen = async () => {
  const response = await fetch("/events", { method: "POST", headers: { "X-Key": key } });
  const reader = response.body.pipeThrough(new TextDecoderStream()).getReader();
  let waiting = "";
  while (true) {
    const { done, value } = await reader.read();
    if (done) return;
    const parts = (waiting + value).split("\n");
    waiting = parts.pop();
    for (const part of parts) {
      const message = JSON.parse(part);
      if (message.kind === "data") await load();
      else if (message.kind === "theme") wear(message.theme);
      else if (message.kind === "here" && message.version === data.version) {
        data.here = message.file ?? null;
        paint();
      }
    }
  }
};

const begin = async () => {
  const ticket = location.hash.slice(1);
  history.replaceState(null, "", "/");
  if (ticket) {
    const response = await fetch("/session", { method: "POST", headers: { "X-Ticket": ticket } });
    if (response.ok) {
      key = (await response.json()).key;
      sessionStorage.setItem("key", key);
    }
  }
  key ??= sessionStorage.getItem("key");
  if (!key) return say("Open the Code Map from Darkmatter", true);
  try {
    wear(await ask("/theme"));
    await load();
    await listen();
  } catch {
    if (!data) return say("Open the Code Map from Darkmatter", true);
  }
  say("Darkmatter is closed. Open the map again from there.", true);
};

begin();
