// Shared by index.html and the game page. Three jobs:
// 1. draw the game with fewer pixels when the computer is slow   2. answer the phone mod and the speed mod   3. serve the unpacked game files
"use strict";
const Boost = {
  async epk() { const r = await this.net(this.base + "boost/assets.epk"); if (!r.ok) throw new Error("no game files"); return new Uint8Array(await r.arrayBuffer()); },
  net: window.fetch.bind(window), // the browser's own, from before the game puts its version in front
  base: new URL("./", document.currentScript.src).href,
  get(k, d) { try { const v = localStorage.getItem("potato." + k); return v === null ? d : v; } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem("potato." + k, String(v)); } catch (e) {} },

  // ---- fewer pixels ----
  scale: 1, least: 0, // least: the phone is open, so its text has to be readable
  pixels(win) {
    const was = Object.getOwnPropertyDescriptor(win, "devicePixelRatio"), get = was && was.get, first = win.devicePixelRatio || 1;
    this.scale = this.get("mode", "max") === "off" ? 1 : Math.min(1, Math.max(.3, Number(this.get("scale", 1)) || 1));
    Object.defineProperty(win, "devicePixelRatio", { configurable: true, get: () => {
      const real = get ? get.call(win) : first;
      const k = Math.max(this.scale, this.least); if (k >= 1) return real;
      return Math.min(real, Math.sqrt(1366 * 768 / Math.max(1, win.innerWidth * win.innerHeight))) * k;
    } });
    this.resize = v => { this.scale = Math.min(1, Math.max(.3, v)); this.set("scale", this.scale); win.dispatchEvent(new win.Event("resize")); };
    this.sharp = v => { const was = Math.max(this.scale, this.least); this.least = Math.min(1, Math.max(0, v)); if (Math.max(this.scale, this.least) !== was) win.dispatchEvent(new win.Event("resize")); };
  },

  // ---- what the mods can ask for. Nothing here leaves this page except opening Google or a video in the phone. ----
  talk(win) {
    const doc = win.document, web = doc.createElement("div"); let shown = "", tex;
    web.style.cssText = "position:fixed;display:none;overflow:hidden;background:#fff;z-index:2147483000";
    doc.body.appendChild(web);
    // The switch on the title screen. It goes away once you are in a world or on a server.
    const sw = doc.createElement("button"), off = this.get("mods", "on") === "off"; sw.textContent = off ? "Mods: Off" : "Mods: On";
    sw.style.cssText = "position:fixed;display:none;top:10px;right:10px;z-index:2147482000;padding:9px 16px;border:2px solid #000;background:" + (off ? "#6b6b6b" : "#3e8e4f") + ";color:#fff;font:600 15px system-ui,sans-serif;cursor:pointer";
    sw.onclick = () => { sw.textContent = "Restarting"; this.set("mods", off ? "on" : "off");
      if (this.away) { sw.textContent = "Press Play again"; return setTimeout(() => location.protocol === "about:" ? win.close() : location.reload(), 900); }
      location.replace(this.base + location.search); };
    doc.body.appendChild(sw);
    const look = setInterval(() => { if (win.__eaglerMenuReady) sw.style.display = "block"; if (doc.pointerLockElement) { sw.remove(); clearInterval(look); } }, 400);
    const pageFor = (kind, value) => {
      if (kind === "short" && /^[\w-]{11}$/.test(value)) return "https://www.youtube-nocookie.com/embed/" + value + "?autoplay=1&loop=1&playlist=" + value + "&playsinline=1&rel=0";
      if (kind !== "google") return null;
      const yt = value.match(/(?:youtu\.be\/|youtube\.com\/(?:watch\?v=|shorts\/|embed\/))([\w-]{11})/);
      if (yt) return "https://www.youtube-nocookie.com/embed/" + yt[1] + "?autoplay=1&playsinline=1";
      return value ? "https://www.google.com/search?igu=1&q=" + encodeURIComponent(value) : "https://www.google.com/webhp?igu=1"; // Google's own version for showing inside another page: signed out
    };
    // Real block pictures for video calls, read from the copy of the game already on this computer.
    const LEAF = { spruce: [97, 153, 97], birch: [128, 167, 85] };
    const tint = n => n === "grass_block_top" ? [145, 189, 89] : n.startsWith("water") ? [63, 118, 228] : n === "vine" ? [119, 171, 47]
      : n.endsWith("_leaves") && !/cherry|azalea|pale/.test(n) ? LEAF[n.slice(0, -7)] || [119, 171, 47] : null;
    const draw = async name => {
      const b = Uint8Array.from(atob(tex[name]), c => c.charCodeAt(0)), img = await win.createImageBitmap(new win.Blob([b], { type: "image/png" }));
      const c = doc.createElement("canvas"); c.width = c.height = 16; const g = c.getContext("2d", { willReadFrequently: true }); g.imageSmoothingEnabled = false;
      const t = tint(name), side = Math.min(img.width, img.height); g.fillStyle = "#404040"; if (!/leaves/.test(name)) g.fillStyle = "#808080"; g.fillRect(0, 0, 16, 16); g.drawImage(img, 0, 0, side, side, 0, 0, 16, 16);
      const d = g.getImageData(0, 0, 16, 16).data; let out = "";
      for (let i = 0; i < 1024; i += 4) for (let k = 0; k < 3; k++) out += (t ? d[i + k] * t[k] / 255 | 0 : d[i + k]).toString(16).padStart(2, "0");
      return out;
    };
    const faces = async id => {
      let n = id.replace(/^minecraft:/, "").replace(/^(waxed|infested)_/, ""); const has = x => x in tex && x;
      const cut = n.replace(/_(stairs|slab|wall|fence_gate|fence|pressure_plate|carpet)$/, "");
      if (cut !== n && !has(n)) n = has(cut) || has(cut + "s") || has(cut + "_planks") || has(cut + "_wool") || has(cut + "_block") || has(cut + "_side") || has(cut + "_block_side") || cut;
      n = ({ snow_block: "snow", magma_block: "magma", chest: "oak_planks", trapped_chest: "oak_planks", ender_chest: "obsidian", dried_kelp_block: "dried_kelp_side", petrified_oak: "oak_planks", smooth_quartz: "quartz_block_bottom", smooth_sandstone: "sandstone_top" })[n] || n;
      if (/_bed$/.test(n)) n = n.replace("_bed", "_wool"); if (/_wood$/.test(n)) n = n.replace("_wood", "_log"); if (/_hyphae$/.test(n)) n = n.replace("_hyphae", "_stem");
      const side = has(n + "_side") || has(n) || has(n + "_still") || has(n + "_front") || has(n + "_side0"); if (!side) return "-";
      return await draw(has(n + "_top") || has(n) || side) + ":" + await draw(side);
    };
    // Real skins, armour and villagers, read from the same copy of the game.
    const hex = b => { let s = ""; for (const v of b) s += v.toString(16).padStart(2, "0"); return s; };
    const art = async want => {
      if (!this.art) { const t = new TextDecoder("latin1"), e = await this.epk(), out = {};
        const at = /assets\/(?:eagler\/skins\/(\d\d)\.\w+|minecraft\/textures\/entity\/(equipment\/humanoid(?:_leggings)?\/\w+|villager\/villager|villager\/type\/plains|villager\/profession\/\w+))\.png/g;
        const text = t.decode(e);
        for (let m; (m = at.exec(text));) {
          let a = at.lastIndex; const top = a + 24; while (a < top && !(e[a] === 137 && e[a + 1] === 80 && e[a + 2] === 78)) a++; if (a >= top) continue;
          let b = a + 8; while (b < e.length) { const n = (e[b] << 24 | e[b + 1] << 16 | e[b + 2] << 8 | e[b + 3]) >>> 0, end = e[b + 4] === 73 && e[b + 5] === 69; b += 12 + n; if (end) break; }
          if (b - a < 40000) out[m[1] ? "skin/" + Number(m[1]) : m[2].replace("equipment/", "")] = e.slice(a, b);
        }
        this.art = out; }
      return this.art[want];
    };
    /** The skin picked on the game's own profile screen: "slim" or "wide", then the picture. */
    const mySkin = async () => {
      const raw = localStorage.getItem("_eaglercraftX.p"); if (!raw) return "no";
      const b = Uint8Array.from(atob(raw), c => c.charCodeAt(0)), v = new DataView(b.buffer); let at = 0;
      const str = () => { const n = v.getUint16(at); at += 2 + n; return new TextDecoder().decode(b.subarray(at - n, at)); };
      const read = type => { let n, o;
        switch (type) {
          case 1: return v.getInt8(at++); case 2: at += 2; return v.getInt16(at - 2); case 3: at += 4; return v.getInt32(at - 4); case 4: at += 8; return 0; case 5: at += 4; return 0; case 6: at += 8; return 0;
          case 7: n = v.getInt32(at); at += 4 + n; return b.subarray(at - n, at); case 8: return str();
          case 9: { const k = v.getInt8(at++); n = v.getInt32(at); at += 4; o = []; for (let i = 0; i < n; i++) o.push(read(k)); return o; }
          case 10: o = {}; for (let k; (k = v.getInt8(at++));) { const name = str(); o[name] = read(k); } return o;
          case 11: n = v.getInt32(at); at += 4 + n * 4; return null; case 12: n = v.getInt32(at); at += 4 + n * 8; return null; }
        throw new Error("unknown kind of data"); };
      at = 1; str(); const p = read(10), own = p.skins && p.skins[p.customSkin];
      if (!own || !own.data || own.data.length !== 16384) { const n = (p.presetSkin >= 0 ? p.presetSkin : 0) + 1, png = await art("skin/" + n); return png ? (n % 2 || n > 18 ? "wide " : "slim ") + hex(png) : "no"; }
      const c = doc.createElement("canvas"); c.width = c.height = 64; const g = c.getContext("2d"), d = g.createImageData(64, 64), o = own.data;
      for (let i = 0; i < 16384; i += 4) { d.data[i] = o[i + 1]; d.data[i + 1] = o[i + 2]; d.data[i + 2] = o[i + 3]; d.data[i + 3] = o[i]; }
      g.putImageData(d, 0, 0); return (own.model === 1 ? "slim " : "wide ") + await png(c);
    };
    const png = c => new Promise((ok, no) => c.toBlob(async b => b ? ok(hex(new Uint8Array(await b.arrayBuffer()))) : no(new Error("no picture")), "image/png"));
    // Your own camera, for the window that shows you on a call. Only after you press the button and the browser asks. The picture stays on this computer.
    let cam, lens;
    const camOff = () => { if (cam) { if (cam.stream) cam.stream.getTracks().forEach(t => t.stop()); cam = null; } };
    win.addEventListener("pagehide", camOff);
    const camOn = () => {
      if (cam) return; const me = cam = { state: "wait" }, dev = win.navigator.mediaDevices; if (!dev || !dev.getUserMedia) { cam.state = "no"; return; }
      dev.getUserMedia({ audio: false, video: { width: 320, height: 240, frameRate: 12, facingMode: "user" } }).then(async s => {
        if (cam !== me) return s.getTracks().forEach(t => t.stop());
        const v = doc.createElement("video"); v.muted = true; v.playsInline = true; v.srcObject = s; me.stream = s; await v.play(); me.video = v; me.state = "on";
      }).catch(() => { if (cam === me) me.state = "no"; });
    };
    const camFrame = async () => {
      if (!cam) return "off"; cam.seen = Date.now(); if (cam.state !== "on") return cam.state;
      const v = cam.video, h = v.videoHeight, w = Math.min(v.videoWidth, h / 2); if (!h) return "wait";
      if (!lens) { lens = doc.createElement("canvas"); lens.width = 72; lens.height = 144; } const g = lens.getContext("2d");
      g.setTransform(-1, 0, 0, 1, 72, 0); g.drawImage(v, (v.videoWidth - w) / 2, 0, w, h, 0, 0, 72, 144); return png(lens);
    };
    win.setInterval(() => { if (cam && cam.seen && Date.now() - cam.seen > 4000) camOff(); }, 1000); // the call is over or the phone is away
    const answer = async url => {
      const u = new URL(url), q = u.searchParams;
      switch (u.pathname) {
        case "/hello": return "phone";
        case "/hide": web.style.display = "none"; web.replaceChildren(); if (shown) win.focus(); shown = ""; return "ok";
        case "/show": {
          const src = pageFor(q.get("kind"), q.get("value") || ""); if (!src) return "no";
          const n = k => Number(q.get(k)) || 0, W = win.innerWidth, H = win.innerHeight, w = n("w") * W, h = n("h") * H;
          Object.assign(web.style, { display: "block", left: n("x") * W + "px", top: n("y") * H + "px", width: w + "px", height: h + "px" });
          if (shown !== src) { shown = src; const f = doc.createElement("iframe"); f.allow = "autoplay; encrypted-media; picture-in-picture"; f.title = "Phone screen"; f.style.cssText = "border:0;position:absolute;left:0;top:0;transform-origin:0 0"; f.src = src; web.replaceChildren(f); }
          const wide = q.get("kind") === "google" ? 390 : w; // pages get the width of a real phone, then shrink to fit
          Object.assign(web.firstChild.style, { width: wide + "px", height: h * wide / w + "px", transform: "scale(" + w / wide + ")" });
          return "ok";
        }
        case "/me": return await mySkin();
        case "/art": { const a = await art(q.get("n") || ""); return a ? hex(a) : "no"; }
        case "/cam": if (q.get("on") === "1") { camOn(); if (cam) cam.seen = Date.now(); return cam.state; } if (q.get("on") === "0") { camOff(); return "off"; } return await camFrame();
        case "/tex": {
          if (!tex && this.pictures) tex = await this.pictures();
          if (!tex) { const r = await this.net(this.base + "boost/blocks.json"); if (!r.ok) return "no"; tex = await r.json(); }
          return (await Promise.all((q.get("ids") || "").split(",").slice(0, 80).map(async id => id + "=" + await faces(id).catch(() => "-")))).join("\n");
        }
        case "/sharp": if (this.sharp) this.sharp(Number(q.get("v")) || 0); return "ok";
        case "/boost/hello": return [this.get("mode", "max"), this.scale, this.fast ? 1 : 0].join(" ");
        case "/boost/scale": this.resize(Number(q.get("v")) || 1); return "ok";
        case "/boost/mode": this.set("mode", q.get("v")); if (q.get("v") === "off") this.resize(1); return "ok";
      }
      return "no";
    };
    const real = win.fetch;
    win.fetch = function (input, init) {
      const url = String(input && input.url || input);
      return url.startsWith("https://blockphone.invalid/") ? answer(url).then(t => new win.Response(t, { headers: { "content-type": "text/plain" } })) : real.call(win, input, init);
    };
  },

  // ---- the unpacked files ----
  files() {
    this.fast = true;
    const real = window.fetch, map = { "assets.epk": 1, "sounds.epk": 1, "classes.wasm": 1, "mesh-worker.wasm": 1, "terrain.wasm": 1, "server-worker.wasm": 1 };
    window.fetch = (input, init) => {
      const url = String(input && input.url || input), name = url.split(/[?#]/)[0].split("/").pop();
      return map[name] && !/^https?:/.test(url) ? this.net(this.base + "boost/" + name) : real.call(window, input, init);
    };
  }
};
