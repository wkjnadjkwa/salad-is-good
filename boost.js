// Shared by index.html and the game page. Three jobs:
// 1. draw the game with fewer pixels when the computer is slow   2. answer the phone mod and the speed mod   3. serve the unpacked game files
"use strict";
const Boost = {
  async epk() { const r = await this.net(this.base + "boost/assets.epk"); if (!r.ok) throw new Error("no game files"); return new Uint8Array(await r.arrayBuffer()); },
  net: window.fetch.bind(window), // the browser's own, from before the game puts its version in front
  base: new URL("./", document.currentScript.src).href,
  get(k, d) { try { const v = localStorage.getItem("potato." + k); return v === null ? d : v; } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem("potato." + k, String(v)); } catch (e) {} },

  // ---- who you are ----
  /** Without a saved profile the game picks another skin and name at every start, and nobody can know which. So pick once and keep it. A saved profile is never touched. */
  self() {
    const KEY = "_eaglercraftX.p"; if (this.get("mods", "on") === "off") return;
    try {
      if (localStorage.getItem(KEY)) return; let name = ""; try { name = atob(localStorage.getItem("_eaglercraftX.username") || ""); } catch (e) {}
      if (!/^\w{3,16}$/.test(name)) name = "Guest_" + (1000000 + Math.floor(Math.random() * 9000000));
      const text = t => String.fromCharCode(t.length >> 8, t.length & 255) + t, int = n => String.fromCharCode(n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255), none = "\0" + int(0);
      localStorage.setItem(KEY, btoa("\n\0\0" + "\t" + text("capes") + none + "\x03" + text("presetCape") + int(0) + "\x03" + text("customCape") + int(-1) + "\t" + text("skins") + none
        + "\b" + text("username") + text(name) + "\x01" + text("hideDefaultUsernameWarning26") + "\0" + "\x03" + text("presetSkin") + int(Math.floor(Math.random() * 18)) + "\x03" + text("customSkin") + int(-1) + "\0"));
    } catch (e) { console.warn("No profile kept", e); }
  },

  // ---- friends without mods ----
  /** A friend who joins over LAN says "I already have the 26.2 files". Then the world sends only the names of its new land, which a game without mods does not know, and the friend is thrown out.
   *  So that one answer is changed as it comes in. Then the world sends all of its land, and everyone can join. */
  guests(win) {
    const P = win.RTCPeerConnection; if (!P) return; const SAID = [4, 99, 111, 114, 101, 4, 50, 54, 46, 50], seen = new WeakSet(); // core 26.2
    const watch = ch => { if (!ch || seen.has(ch)) return; seen.add(ch); let n = 0; const look = e => { if (++n > 40) return ch.removeEventListener("message", look); if (!(e.data instanceof win.ArrayBuffer)) return;
      const b = new Uint8Array(e.data); if (b.length > 4000) return; for (let i = 0; i + 10 <= b.length; i++) if (SAID.every((v, k) => b[i + k] === v)) b[i + 9] = 84; }; ch.addEventListener("message", look); };
    const make = P.prototype.createDataChannel; P.prototype.createDataChannel = function () { const ch = make.apply(this, arguments); watch(ch); return ch; };
    win.RTCPeerConnection = new Proxy(P, { construct(T, a, N) { const pc = Reflect.construct(T, a, N); pc.addEventListener("datachannel", e => watch(e.channel)); return pc; } });
  },

  // ---- fewer pixels ----
  scale: 1, least: 0, // least: the phone is open, so its text has to be readable
  pixels(win) {
    this.self(); this.guests(win);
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

  // ---- what the mods can ask for. What leaves this page: opening Google or a video in the phone, and calls and pictures, which go straight to that one friend. ----
  talk(win) {
    const doc = win.document, web = doc.createElement("div"); let shown = "", tex;
    web.style.cssText = "position:fixed;display:none;overflow:hidden;background:#fff;z-index:2147483000";
    doc.body.appendChild(web);
    // The switch on the title screen. It goes away once you are in a world or on a server.
    const sw = doc.createElement("button"), off = this.get("mods", "on") === "off"; sw.textContent = off ? "Mods: Off" : "Mods: On";
    sw.style.cssText = "position:fixed;display:none;top:10px;right:10px;z-index:2147482000;padding:9px 16px;border:1px solid rgba(255,255,255,.16);background:rgba(17,18,20,.84);color:" + (off ? "#a3a5a8" : "#f1f0ec") + ";font:500 14px system-ui,sans-serif;cursor:pointer";
    sw.onclick = () => { sw.textContent = "Restarting"; this.set("mods", off ? "on" : "off");
      if (this.away) { sw.textContent = "Press Play again"; return setTimeout(() => location.protocol === "about:" ? win.close() : location.reload(), 900); }
      location.replace(this.base + location.search); };
    doc.body.appendChild(sw);
    // Adds building mods from the player's own computer. See packs.js.
    const plus = doc.createElement("button"), pick = doc.createElement("input"); plus.textContent = "Add mods"; plus.style.cssText = sw.style.cssText.replace(/top: ?10px/, "top:54px"); pick.type = "file"; pick.multiple = true; pick.accept = ".jar,.zip"; if (!off) doc.body.appendChild(plus);
    const again = () => this.away ? setTimeout(() => location.protocol === "about:" ? win.close() : location.reload(), 1500) : location.replace(this.base + location.search);
    plus.onclick = () => pick.click();
    pick.onchange = async () => { if (!pick.files.length) return; plus.disabled = true; plus.textContent = "Adding"; const good = [], bad = [];
      try { if (!win.Packs) await new Promise((ok, no) => { const t = doc.createElement("script"); t.src = this.base + "packs.js"; t.onload = ok; t.onerror = no; doc.head.append(t); }); const P = win.eval("Packs"), { world } = await (await this.net(this.base + "mods/packs.json")).json();
        for (const f of pick.files) try { good.push(await P.add(f, world)); } catch (e) { console.warn(f.name, e); bad.push(f.name); } } catch (e) { console.error(e); bad.push("Check your internet"); }
      plus.textContent = (good.length ? "Added " + good.join(", ") : "None of these work here") + (good.length && bad.length ? ". " + bad.length + " cannot work here" : "") + (good.length && this.away ? ". Press Play again" : ""); pick.value = ""; if (good.length) setTimeout(again, 2500); else setTimeout(() => { plus.disabled = false; plus.textContent = "Add mods"; }, 3000); };
    const look = setInterval(() => { if (win.__eaglerMenuReady) sw.style.display = plus.style.display = "block"; if (doc.pointerLockElement) { sw.remove(); plus.remove(); clearInterval(look); } }, 400);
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
    /** The colours of both arms from a skin, outer layer included: "slim" or "wide", then 32x16 pixels. */
    const arms = async body => {
      const own = body ? "wide " + body : await mySkin(); const [kind, h] = own.split(" "); if (!h) return "no";
      const img = await win.createImageBitmap(new win.Blob([Uint8Array.from(h.match(/../g), x => parseInt(x, 16))], { type: "image/png" })); if (img.width !== 64 || img.height !== 64) return "no";
      const c = doc.createElement("canvas"); c.width = 32; c.height = 16; const g = c.getContext("2d", { willReadFrequently: true });
      [[40, 16, 0], [40, 32, 0], [32, 48, 16], [48, 48, 16]].forEach(([x, y, to]) => g.drawImage(img, x, y, 16, 16, to, 0, 16, 16)); return kind + " " + hex(g.getImageData(0, 0, 32, 16).data);
    };
    /** Just the face, 8x8 in at most 16 colours: 86 letters, short enough to send along when you ring someone. */
    const mug = async body => {
      const own = body ? "wide " + body : await mySkin(), h = own.split(" ")[1]; if (!h) return "no";
      const img = await win.createImageBitmap(new win.Blob([Uint8Array.from(h.match(/../g), x => parseInt(x, 16))], { type: "image/png" })); if (img.width !== 64) return "no";
      const c = doc.createElement("canvas"); c.width = c.height = 8; const g = c.getContext("2d", { willReadFrequently: true }); g.drawImage(img, 8, 8, 8, 8, 0, 0, 8, 8); g.drawImage(img, 40, 8, 8, 8, 0, 0, 8, 8);
      const d = g.getImageData(0, 0, 8, 8).data, px = [], n = new Map(); for (let i = 0; i < 256; i += 4) { const v = (d[i] >> 3) << 11 | (d[i + 1] >> 2) << 5 | d[i + 2] >> 3; px.push(v); n.set(v, (n.get(v) || 0) + 1); }
      const top = [...n].sort((a, b) => b[1] - a[1]).slice(0, 16).map(x => x[0]), far = (a, b) => Math.abs((a >> 11) - (b >> 11)) * 2 + Math.abs((a >> 5 & 63) - (b >> 5 & 63)) + Math.abs((a & 31) - (b & 31)) * 2;
      const o = new Uint8Array(64); top.forEach((v, i) => { o[i * 2] = v >> 8; o[i * 2 + 1] = v & 255; }); px.forEach((v, i) => { let k = 0; top.forEach((t, j) => { if (far(t, v) < far(top[k], v)) k = j; }); o[32 + (i >> 1)] |= i & 1 ? k : k << 4; });
      return btoa(String.fromCharCode(...o)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=/g, "");
    };
    const friends = this.friends(win, png);
    const answer = async (url, body) => {
      const u = new URL(url), q = u.searchParams; if (u.pathname.startsWith("/link/")) return await friends.ask(u.pathname.slice(6), q, body);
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
        case "/arms": return await arms(body);
        case "/mug": return await mug(body);
        case "/art": { const a = await art(q.get("n") || ""); return a ? hex(a) : "no"; }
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
      return url.startsWith("https://blockphone.invalid/") ? (init && init.body ? new win.Response(init.body).text() : Promise.resolve("")).then(b => answer(url, b)).then(t => new win.Response(t, { headers: { "content-type": "text/plain" } })) : real.call(win, input, init);
    };
  },

  // ---- calls and pictures: one browser straight to the other ----
  // The two sides find each other through private messages in the game, so what has to be sent is kept as short as it can be.
  friends(win, png) {
    const all = new Map(), inbox = [], doc = win.document; let mic = null, muted = false, loud = false, seen = Date.now();
    const b64 = b => btoa(String.fromCharCode(...b)).replace(/\+/g, "-").replace(/\//g, "_").replace(/=/g, ""), un = s => Uint8Array.from(atob(s.replace(/-/g, "+").replace(/_/g, "/")), c => c.charCodeAt(0));
    const fromHex = s => Uint8Array.from(s.match(/../g), x => parseInt(x, 16)), toHex = b => [...b].map(x => x.toString(16).padStart(2, "0")).join("");
    const short = sdp => {
      const one = r => (sdp.match(r) || [, ""])[1], seenAt = new Set(), at = [];
      for (const m of sdp.matchAll(/a=candidate:\S+ 1 udp \d+ (\S+) (\d+) typ (\w+)/gi)) {
        const k = m[1] + m[2]; if (seenAt.has(k)) continue; seenAt.add(k); const id = m[1].match(/^([0-9a-f-]{36})\.local$/i);
        at.push([m[3] === "host" ? (id ? "m" : "h") : "s", (id ? b64(fromHex(id[1].replace(/-/g, ""))) : m[1]) + "," + m[2]]);
      }
      const out = [one(/a=ice-ufrag:(\S+)/), one(/a=ice-pwd:(\S+)/), b64(fromHex(one(/a=fingerprint:sha-256 (\S+)/i).replace(/:/g, ""))), one(/a=rtpmap:(\d+) opus/i) || "111"];
      at.sort((a, b) => "smh".indexOf(a[0]) - "smh".indexOf(b[0])); let s = out.join("~"); for (const [k, v] of at) if (s.length + v.length < 205) s += "~" + k + v; return s;
    };
    const long = (s, offer) => {
      const [u, p, f, pt, ...at] = s.split("~"); if (!/^[\w+/-]{3,64}$/.test(u) || !/^[\w+/-]{20,80}$/.test(p) || !/^\d{1,3}$/.test(pt)) throw new Error("not a friend's message");
      const lines = at.map((c, i) => { let [ip, port] = c.slice(1).split(","); if (c[0] === "m") { const h = toHex(un(ip)); ip = h.replace(/^(.{8})(.{4})(.{4})(.{4})(.{12})$/, "$1-$2-$3-$4-$5") + ".local"; } if (!/^[\w.:-]+$/.test(ip) || !/^\d+$/.test(port)) throw new Error("not an address");
        return "a=candidate:" + (i + 1) + " 1 udp " + (c[0] === "s" ? 1677729535 : 2122260223) + " " + ip + " " + port + " typ " + (c[0] === "s" ? "srflx raddr 0.0.0.0 rport 0" : "host"); });
      const safe = ["a=ice-ufrag:" + u, "a=ice-pwd:" + p, "a=fingerprint:sha-256 " + toHex(un(f)).toUpperCase().match(/../g).join(":"), "a=setup:" + (offer ? "actpass" : "active")];
      return ["v=0", "o=- 1 1 IN IP4 127.0.0.1", "s=-", "t=0 0", "a=group:BUNDLE 0 1", "m=audio 9 UDP/TLS/RTP/SAVPF " + pt, "c=IN IP4 0.0.0.0", ...lines, ...safe, "a=mid:0", "a=sendrecv", "a=rtcp-mux", "a=rtpmap:" + pt + " opus/48000/2", "a=fmtp:" + pt + " minptime=10;useinbandfec=1",
        "m=application 9 UDP/DTLS/SCTP webrtc-datachannel", "c=IN IP4 0.0.0.0", ...safe, "a=mid:1", "a=sctp-port:5000", "a=max-message-size:262144", ""].join("\r\n");
    };
    const end = id => { const f = all.get(id); if (!f) return; all.delete(id); if (f.sound) { f.sound.pause(); f.sound.srcObject = null; } try { f.pc.close(); } catch (e) {} };
    const track = () => mic && mic.stream ? mic.stream.getAudioTracks()[0] : null;
    const give = () => { for (const f of all.values()) { const t = f.pc.getTransceivers()[0]; if (t) t.sender.replaceTrack(track()).catch(() => {}); } };
    const make = id => {
      end(id); const pc = new win.RTCPeerConnection({ iceServers: [{ urls: "stun:stun.l.google.com:19302" }] }), f = { pc, state: "wait" }; all.set(id, f);
      const wire = ch => { f.ch = ch; ch.binaryType = "arraybuffer"; ch.onopen = () => { f.state = "on"; }; ch.onclose = () => { f.state = "off"; };
        ch.onmessage = e => { const d = e.data;
          if (typeof d !== "string") { if (!(d.byteLength > 1 && d.byteLength < 60000)) return; if (new Uint8Array(d)[0] === 1) { f.place = d.slice(1); f.places = (f.places || 0) + 1; } }
          else if (/^pose [\w.,-]{1,120}$/.test(d)) f.pose = d.slice(5); // how they stand and what they wear
          else if (/^look (?:\d{1,2}|(?:slim|wide) [0-9a-f]{100,90000})$/.test(d)) { f.look = d.slice(5); f.looks = (f.looks || 0) + 1; } // their skin
          else if (d.length < 120000 && inbox.length < 20) inbox.push(id + " " + d); }; };
      f.wire = wire; pc.ondatachannel = e => wire(e.channel); pc.onconnectionstatechange = () => { if (/failed|closed/.test(pc.connectionState)) f.state = "off"; };
      pc.ontrack = e => { const a = f.sound = f.sound || doc.createElement("audio"); a.srcObject = e.streams[0] || new win.MediaStream([e.track]); a.volume = loud ? 1 : .75; const go = () => a.play().catch(() => setTimeout(() => { if (all.get(id) === f) go(); }, 1000)); go(); };
      return f;
    };
    const found = pc => new Promise(ok => { const t = setTimeout(ok, 2500); pc.addEventListener("icegatheringstatechange", () => { if (pc.iceGatheringState === "complete") { clearTimeout(t); ok(); } }); });
    const micOff = () => { if (mic) { if (mic.stream) mic.stream.getTracks().forEach(t => t.stop()); if (mic.pc) mic.pc.close(); if (mic.win) try { mic.win.postMessage({ mic: "stop" }, new URL(this.base).origin); } catch (e) {} mic = null; give(); } };
    const hear = (me, s) => { me.stream = s; me.state = "on"; track().enabled = !muted; give(); };
    const listen = () => { const me = mic = { state: "wait" }, dev = win.navigator.mediaDevices; if (!dev || !dev.getUserMedia) me.state = "blocked";
      else dev.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true } }).then(s => { if (mic !== me) return s.getTracks().forEach(t => t.stop()); hear(me, s); }).catch(e => { console.warn("No microphone:", e.name, e.message); if (mic === me) me.state = e.name === "NotAllowedError" || e.name === "SecurityError" ? "blocked" : "no"; }); };
    /** The page the game runs in may not use the microphone. mic.html, a small window on the mods' own address, may ask for it and passes the sound on. */
    const helper = () => {
      if (mic && mic.win && !mic.win.closed) { mic.win.focus(); return true; }
      const w = win.open(this.base + "mic.html", "phonemic", "popup,width=440,height=300"); if (!w) return false; micOff(); const me = mic = { state: "wait", win: w }, home = new URL(this.base).origin;
      const got = async e => { if (e.source !== w || e.origin !== home || mic !== me || !e.data) return;
        if (e.data.mic === "ready") w.postMessage({ mic: "hello" }, home);
        if (e.data.mic === "offer") { if (me.pc) me.pc.close(); const pc = me.pc = new win.RTCPeerConnection(); pc.ontrack = t => { if (mic === me) hear(me, new win.MediaStream([t.track])); };
          await pc.setRemoteDescription({ type: "offer", sdp: String(e.data.sdp) }); const at = found(pc); await pc.setLocalDescription(await pc.createAnswer()); await at; w.postMessage({ mic: "answer", sdp: pc.localDescription.sdp }, home); } };
      win.addEventListener("message", got);
      const look = win.setInterval(() => { if (mic === me && !w.closed) return; win.clearInterval(look); win.removeEventListener("message", got); if (me.pc) me.pc.close(); if (mic === me) { mic = { state: "blocked" }; give(); } }, 500);
      return true; };
    const stop = () => { micOff(); for (const id of [...all.keys()]) end(id); };
    win.addEventListener("pagehide", stop); win.setInterval(() => { if ((mic || all.size) && Date.now() - seen > 90000) stop(); }, 5000); // the world was left
    return {
      async ask(what, q, body) {
        const id = q.get("id") || "", f = all.get(id); seen = Date.now();
        switch (what) {
          case "offer": { const n = make(id), t = n.pc.addTransceiver("audio", { direction: "sendrecv" }); t.sender.replaceTrack(track()); n.wire(n.pc.createDataChannel("phone")); const w = found(n.pc); await n.pc.setLocalDescription(await n.pc.createOffer()); await w; return short(n.pc.localDescription.sdp); }
          case "answer": { const n = make(id); await n.pc.setRemoteDescription({ type: "offer", sdp: long(q.get("s"), true) }); const t = n.pc.getTransceivers()[0]; t.direction = "sendrecv"; t.sender.replaceTrack(track()); const w = found(n.pc); await n.pc.setLocalDescription(await n.pc.createAnswer()); await w; return short(n.pc.localDescription.sdp); }
          case "done": if (!f || f.pc.signalingState !== "have-local-offer") return "no"; await f.pc.setRemoteDescription({ type: "answer", sdp: long(q.get("s"), false) }); return "ok";
          case "end": end(id); return "ok";
          case "send": if (!f || f.state !== "on") return "no"; f.ch.send(body); return "ok";
          case "news": { // who is connected and how loud they are, then one thing that came in
            const l = []; for (const [k, v] of all) { let n = 0; if (v.state === "on") for (const s of (await v.pc.getStats()).values()) if (s.type === "inbound-rtp" && s.kind === "audio") n = s.audioLevel || 0; l.push(k + "=" + v.state + "=" + n.toFixed(3) + "=" + 0 + "=" + (v.places || 0) + "=" + (v.looks || 0) + "=" + (v.pose || "")); }
            return l.join(";") + "\n" + (mic ? mic.state : "off") + "\n" + (inbox.shift() || ""); }
          
          case "look": { if (!f || !f.look) return "no"; const [kind, h] = f.look.split(" "); if (!h) return kind; // drawn again here, so only a real 64x64 picture gets into the game
            const img = await win.createImageBitmap(new win.Blob([fromHex(h)], { type: "image/png" })); if (img.width !== 64 || img.height !== 64) return "no"; const c = doc.createElement("canvas"); c.width = c.height = 64; c.getContext("2d").drawImage(img, 0, 0); return kind + " " + await png(c); }
          case "place": { // what is around you, small enough to send while you walk
            const img = await win.createImageBitmap(new win.Blob([fromHex(body)], { type: "image/png" })), c = doc.createElement("canvas"); c.width = 80; c.height = 160; const g = c.getContext("2d"); g.imageSmoothingEnabled = false; g.drawImage(img, 0, 0, 80, 160);
            const b = new Uint8Array(await (await new Promise(ok => c.toBlob(ok, "image/jpeg", .75))).arrayBuffer()), m = new Uint8Array(b.length + 1); m[0] = 1; m.set(b, 1);
            for (const n of (q.get("ids") || "").split(",")) { const o = all.get(n); if (o && o.state === "on" && o.ch.bufferedAmount < 60000) o.ch.send(m.buffer); } return "ok"; }
          case "there": { if (!f || !f.place) return "no"; const img = await win.createImageBitmap(new win.Blob([f.place], { type: "image/jpeg" })), c = doc.createElement("canvas"); c.width = 80; c.height = 160; c.getContext("2d").drawImage(img, 0, 0, 80, 160); return await png(c); }
          case "mic": if (q.get("on") === "0") { micOff(); return "off"; } if (!mic) listen(); return mic.state;
          case "micfix": { // someone pressed the button on the phone: try again, and if this page may not use the microphone, use the small window
            if (mic && mic.state === "on") return "on"; const may = await win.navigator.permissions.query({ name: "microphone" }).then(p => p.state, () => "prompt");
            if (may === "denied" || mic && mic.state === "blocked") return helper() ? "wait" : "blocked"; micOff(); listen(); return mic.state; }
          case "mute": muted = q.get("v") === "1"; if (track()) track().enabled = !muted; return "ok";
          case "loud": loud = q.get("v") === "1"; for (const v of all.values()) if (v.sound) v.sound.volume = loud ? 1 : .75; return "ok";
        }
        return "no";
      }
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

// A button on another site can hold an old copy of index.html, with an old list of mods. This file always comes from here, so it puts today's page in the old one's place.
{ const me = document.currentScript, go = me.onload;
  if (go && !window.__fresh && document.getElementById("say") && new URL(Boost.base).origin !== location.origin) { me.onload = null; // the old page waits for this, so it stops here
    fetch(Boost.base + "index.html", { cache: "no-cache" }).then(r => { if (!r.ok) throw new Error("no page (" + r.status + ")"); return r.text(); })
      .then(t => { if (!t.includes("boost.js")) throw new Error("not the page"); window.__fresh = true; document.open(); document.write(t); document.close(); }).catch(e => { console.error("Using the copied page", e); go.call(me); }); } }
