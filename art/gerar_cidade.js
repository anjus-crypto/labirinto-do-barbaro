// Gerador das texturas e objetos medievais da cidade (script do Besprited).
//
// Uso:
//   Besprited.exe -b --set out=C:/caminho/para/sprites/cidade --script gerar_cidade.js
//
// Texturas (32x32, ampliadas 2x = 64x64) se repetem sem emenda: chão, ruas,
// muros, telhados e fachadas. Objetos (portas, janelas, árvores...) saem
// também ampliados 2x, no mesmo tamanho de pixel dos personagens.

storage.load("out");
const OUT = String(storage.get("out") || ".").replace(/\\/g, "/");
const S = 2;

function hex(h) { return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)]; }
function clamp(v) { return Math.max(0, Math.min(255, Math.round(v))); }
function dk(c, k) { return c.map(function (v) { return clamp(v * (1 - k)); }); }
function lt(c, k) { return c.map(function (v) { return clamp(v + (255 - v) * k); }); }
function mixc(a, b, t) { return [0, 1, 2].map(function (i) { return clamp(a[i] + (b[i] - a[i]) * t); }); }
function hsh(x, y, s) {
    let h = (x * 374761393 + y * 668265263 + (s || 0) * 1442695041) | 0;
    h = Math.imul(h ^ (h >>> 13), 1274126177);
    return (h ^ (h >>> 16)) >>> 0;
}
function rnd(x, y, s) { return (hsh(x, y, s) % 10000) / 10000; }
function mulberry32(seed) {
    let a = seed >>> 0;
    return function () {
        a = (a + 0x6D2B79F5) | 0;
        let t = Math.imul(a ^ (a >>> 15), 1 | a);
        t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
        return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
}

// ------------------------------------------------------------------ imagem

function Img(w, h) { this.w = w; this.h = h; this.c = new Array(w * h).fill(null); }
Img.prototype.set = function (x, y, c) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || y < 0 || x >= this.w || y >= this.h || !c) return;
    this.c[y * this.w + x] = c;
};
Img.prototype.get = function (x, y) {
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return null;
    return this.c[y * this.w + x];
};
Img.prototype.rect = function (x, y, w, h, c) {
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) this.set(x + i, y + j, typeof c === "function" ? c(x + i, y + j) : c);
};
Img.prototype.ell = function (cx, cy, rx, ry, c) {
    for (let y = Math.floor(cy - ry) - 1; y <= Math.ceil(cy + ry) + 1; y++)
        for (let x = Math.floor(cx - rx) - 1; x <= Math.ceil(cx + rx) + 1; x++) {
            const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
            if (dx * dx + dy * dy <= 1.0) this.set(x, y, typeof c === "function" ? c(x, y) : c);
        }
};
// contorno escuro em volta do que foi desenhado (para objetos)
Img.prototype.outline = function (col) {
    const add = [];
    for (let y = 0; y < this.h; y++)
        for (let x = 0; x < this.w; x++) {
            if (this.get(x, y)) continue;
            if (this.get(x - 1, y) || this.get(x + 1, y) || this.get(x, y - 1) || this.get(x, y + 1)) add.push([x, y]);
        }
    for (const a of add) this.set(a[0], a[1], col || [20, 14, 18]);
};
Img.prototype.buf = function () {
    const W = this.w * S, H = this.h * S, out = new Uint8Array(W * H * 4);
    for (let y = 0; y < H; y++)
        for (let x = 0; x < W; x++) {
            const c = this.c[Math.floor(y / S) * this.w + Math.floor(x / S)];
            if (!c) continue;
            const i = (y * W + x) * 4;
            out[i] = c[0]; out[i + 1] = c[1]; out[i + 2] = c[2]; out[i + 3] = 255;
        }
    return out;
};

function save(name, img) {
    if (command.NewFile({width: img.w * S, height: img.h * S, "color-mode": "rgb", "background": "transparent"}) === 0) {
        console.log("erro: " + name);
        return;
    }
    app.activeImage.putImageData(img.buf());
    app.activeSprite.saveAs(OUT + "/" + name + ".png", true);
    console.log("cidade: " + name);
}

// ------------------------------------------------------------------ texturas que se repetem

const N = 32;

// pedras irregulares (Voronoi com borda dando a volta)
function stones(base, mortar, count, seed, vary, bevel) {
    // pontos numa grade com sorteio dentro de cada casa: pedras de tamanho parecido
    const r = mulberry32(seed), pts = [];
    const g = Math.max(2, Math.round(Math.sqrt(count))), cs = N / g;
    for (let gy = 0; gy < g; gy++)
        for (let gx = 0; gx < g; gx++)
            pts.push([(gx + 0.2 + r() * 0.6) * cs + (gy % 2) * cs * 0.5, (gy + 0.2 + r() * 0.6) * cs, r()]);
    for (const pt of pts) pt[0] = pt[0] % N;
    const img = new Img(N, N), b = hex(base), m = hex(mortar);
    for (let y = 0; y < N; y++)
        for (let x = 0; x < N; x++) {
            let d1 = 1e9, d2 = 1e9, best = 0, bdx = 0, bdy = 0;
            for (let i = 0; i < pts.length; i++) {
                let dx = x + 0.5 - pts[i][0], dy = y + 0.5 - pts[i][1];
                if (dx > N / 2) dx -= N; if (dx < -N / 2) dx += N;
                if (dy > N / 2) dy -= N; if (dy < -N / 2) dy += N;
                const d = Math.sqrt(dx * dx + dy * dy);
                if (d < d1) { d2 = d1; d1 = d; best = i; bdx = dx; bdy = dy; } else if (d < d2) d2 = d;
            }
            if (d2 - d1 < 1.0) { img.set(x, y, m); continue; }
            let c = mixc(dk(b, vary), lt(b, vary * 0.6), pts[best][2]);
            if (d2 - d1 < bevel) c = (bdx + bdy < 0) ? lt(c, 0.12) : dk(c, 0.22);
            if (hsh(x, y, seed) % 17 === 0) c = dk(c, 0.1);
            img.set(x, y, c);
        }
    return img;
}

function bricks(base, mortar, bw, bh, seed) {
    const img = new Img(N, N), b = hex(base), m = hex(mortar);
    for (let y = 0; y < N; y++) {
        const row = Math.floor(y / bh), ry = y % bh;
        for (let x = 0; x < N; x++) {
            const xx = (x + (row % 2) * Math.floor(bw / 2)) % N;
            const col = Math.floor(xx / bw), rx = xx % bw;
            if (ry === bh - 1 || rx === bw - 1) { img.set(x, y, m); continue; }
            let c = mixc(dk(b, 0.1), lt(b, 0.06), rnd(col, row, seed));
            if (ry === 0) c = lt(c, 0.1);
            if (ry === bh - 2) c = dk(c, 0.1);
            if (hsh(x, y, seed) % 13 === 0) c = dk(c, 0.12);
            img.set(x, y, c);
        }
    }
    return img;
}

function roofTiles(base, seed) {
    const img = new Img(N, N), b = hex(base);
    for (let y = 0; y < N; y++) {
        const row = Math.floor(y / 4), ry = y % 4;
        for (let x = 0; x < N; x++) {
            const xx = (x + (row % 2) * 4) % N;
            const t = Math.floor(xx / 8), rx = xx % 8;
            let c = mixc(dk(b, 0.12), lt(b, 0.05), rnd(t, row, seed));
            if (ry === 0) c = lt(c, 0.12);
            if (ry === 3) c = dk(c, 0.35);
            // telha curva: clara à esquerda, escura à direita
            if (rx === 0) c = dk(c, 0.3);
            else if (rx <= 2) c = lt(c, 0.08);
            else if (rx >= 6) c = dk(c, 0.15);
            img.set(x, y, c);
        }
    }
    return img;
}

function shingles(base, seed) {
    const img = new Img(N, N), b = hex(base);
    for (let y = 0; y < N; y++) {
        const row = Math.floor(y / 4), ry = y % 4;
        for (let x = 0; x < N; x++) {
            const xx = (x + (row % 2) * 3) % N;
            const t = Math.floor(xx / 6), rx = xx % 6;
            let c = mixc(dk(b, 0.15), lt(b, 0.04), rnd(t, row, seed));
            if (ry === 3 || rx === 5) c = dk(c, 0.32);
            if (ry === 0) c = lt(c, 0.08);
            if (hsh(x, y, seed) % 9 === 0) c = dk(c, 0.1);
            img.set(x, y, c);
        }
    }
    return img;
}

function thatch(base, seed) {
    const img = new Img(N, N), b = hex(base);
    for (let y = 0; y < N; y++) {
        const band = Math.floor(y / 8), ry = y % 8;
        for (let x = 0; x < N; x++) {
            const v = rnd(x, band, seed);
            let c = mixc(dk(b, 0.22), lt(b, 0.1), v);
            if (hsh(x, y, seed) % 5 === 0) c = dk(c, 0.15);
            if (ry === 7) c = dk(c, 0.3);
            if (ry === 6 && v < 0.5) c = dk(c, 0.15);
            img.set(x, y, c);
        }
    }
    return img;
}

function timber(plaster, beam, seed) {
    const img = new Img(N, N), p = hex(plaster), bm = hex(beam);
    for (let y = 0; y < N; y++)
        for (let x = 0; x < N; x++) {
            let c = (hsh(x, y, seed) % 7 === 0) ? dk(p, 0.07) : p;
            const px = x % 16, py = y % 16;
            const panel = Math.floor(x / 16) + Math.floor(y / 16);
            const isBeam = x % 16 < 2 || y % 16 < 2 ||
                (panel % 2 === 0 && Math.abs(px - py) < 1.2) || (panel % 2 === 1 && Math.abs(px - (15 - py)) < 1.2);
            if (isBeam) {
                c = (hsh(x, y, seed + 1) % 5 === 0) ? dk(bm, 0.2) : bm;
                if (x % 16 === 0 || y % 16 === 0) c = lt(c, 0.12);
            } else if (x % 16 === 2 || y % 16 === 2) c = dk(c, 0.12);
            img.set(x, y, c);
        }
    return img;
}

function planks(base, seed) {
    const img = new Img(N, N), b = hex(base);
    for (let x = 0; x < N; x++) {
        const pl = Math.floor(x / 5), px = x % 5;
        const tint = rnd(pl, 0, seed);
        for (let y = 0; y < N; y++) {
            let c = mixc(dk(b, 0.12), lt(b, 0.06), tint);
            if (px === 4) c = dk(c, 0.45);
            else if (px === 0) c = lt(c, 0.08);
            if (hsh(x, y >> 2, seed) % 6 === 0) c = dk(c, 0.14);
            if ((y + pl * 11) % 32 === 0) c = dk(c, 0.4);
            img.set(x, y, c);
        }
    }
    return img;
}

function ground(base, seed, kind) {
    const img = new Img(N, N), b = hex(base);
    for (let y = 0; y < N; y++)
        for (let x = 0; x < N; x++) {
            const v = rnd(x >> 1, y >> 1, seed);
            let c = mixc(dk(b, 0.08), lt(b, 0.04), v);
            const h = hsh(x, y, seed);
            if (kind === "grass") {
                if (h % 6 === 0) c = lt(c, 0.12);
                else if (h % 7 === 0) c = dk(c, 0.18);
                if (h % 97 === 0) c = hex("c8b860");
            } else {
                if (h % 29 === 0) { c = lt(c, 0.22); img.set(x, y + 1, dk(b, 0.3)); }
                else if (h % 9 === 0) c = dk(c, 0.12);
            }
            if (!img.get(x, y)) img.set(x, y, c);
        }
    return img;
}

const TEX = [
    ["rua", function () { return stones("6e6862", "2e2a28", 18, 11, 0.18, 2.0); }],
    ["lajota", function () { return stones("7a7670", "3a3634", 7, 23, 0.12, 1.6); }],
    ["lajota_clara", function () { return stones("948e84", "4a4642", 7, 29, 0.1, 1.6); }],
    ["terra", function () { return ground("5e4a36", 5, "dirt"); }],
    ["terra_escura", function () { return ground("3e342c", 7, "dirt"); }],
    ["grama", function () { return ground("4a5a32", 9, "grass"); }],
    ["grama_escura", function () { return ground("323e2a", 13, "grass"); }],
    ["muro", function () { return bricks("5e5a56", "2a2624", 8, 5, 3); }],
    ["muro_topo", function () { return stones("7c7670", "3e3a36", 10, 41, 0.1, 1.5); }],
    ["telhado_barro", function () { return roofTiles("8a4a32", 5); }],
    ["telhado_ardosia", function () { return roofTiles("4a5058", 8); }],
    ["telhado_escuro", function () { return roofTiles("3a3036", 12); }],
    ["telhado_madeira", function () { return shingles("6a4e36", 4); }],
    ["telhado_palha", function () { return thatch("a88a52", 6); }],
    ["fachada_enxaimel", function () { return timber("cdbf9e", "4a3426", 2); }],
    ["fachada_pedra", function () { return bricks("7a746c", "3a3632", 8, 4, 7); }],
    ["fachada_pedra_clara", function () { return bricks("bab2a2", "6a645a", 8, 4, 9); }],
    ["fachada_pedra_escura", function () { return bricks("4a4446", "222022", 8, 4, 15); }],
    ["fachada_tabua", function () { return planks("5a4230", 3); }],
];

// ------------------------------------------------------------------ objetos

const O = [20, 14, 18];

function door() {
    const img = new Img(14, 20), wood = hex("5a3c26"), iron = hex("3a3634");
    for (let y = 0; y < 20; y++)
        for (let x = 0; x < 14; x++) {
            const dx = x - 6.5, top = y < 6;
            if (top && dx * dx + (y - 6) * (y - 6) > 42) continue;
            let c = (x % 4 === 3) ? dk(wood, 0.4) : wood;
            if (hsh(x, y >> 1, 3) % 6 === 0) c = dk(c, 0.12);
            if (y === 7 || y === 15) c = iron;
            img.set(x, y, c);
        }
    img.set(10, 11, hex("b89a50")); img.set(10, 12, hex("8a7038"));
    img.outline(O);
    return img;
}

function windowImg(night) {
    const img = new Img(10, 11), frame = hex("4a3426");
    img.rect(0, 0, 10, 11, frame);
    const glass = night ? hex("f0c060") : hex("2c3440");
    const glass2 = night ? hex("ffe0a0") : hex("4a5462");
    img.rect(1, 1, 8, 8, glass);
    img.set(2, 2, glass2); img.set(3, 2, glass2); img.set(2, 3, glass2);
    img.rect(1, 4, 8, 1, frame); img.rect(4, 1, 2, 8, frame);
    img.rect(0, 9, 10, 2, hex("6a6460"));
    img.outline(O);
    return img;
}

function tree() {
    const img = new Img(30, 38), trunk = hex("4a3424"), leaf = hex("3a5230");
    img.rect(13, 24, 4, 12, function (x, y) { return x === 13 ? lt(trunk, 0.1) : (x === 16 ? dk(trunk, 0.3) : trunk); });
    img.rect(11, 35, 8, 1, dk(trunk, 0.2));
    const blobs = [[15, 13, 10, 9], [8, 18, 7, 6], [22, 18, 7, 6], [15, 21, 9, 6], [11, 9, 6, 5], [19, 9, 6, 5]];
    for (const b of blobs) {
        img.ell(b[0], b[1], b[2], b[3], function (x, y) {
            const lx = (x - b[0]) / b[2], ly = (y - b[1]) / b[3];
            let c = leaf;
            if (lx + ly < -0.6) c = lt(leaf, 0.15);
            else if (lx + ly > 0.5) c = dk(leaf, 0.3);
            if (hsh(x, y, 4) % 5 === 0) c = dk(c, 0.15);
            return c;
        });
    }
    img.outline(O);
    return img;
}

function tent() {
    const img = new Img(36, 26), hide = hex("8a6a48"), pole = hex("4a3424");
    for (let y = 2; y < 24; y++) {
        const half = Math.floor((y - 2) * 0.8) + 1;
        for (let x = 18 - half; x < 18 + half; x++) {
            let c = x < 18 ? lt(hide, 0.08) : dk(hide, 0.18);
            if ((x + y) % 7 === 0) c = dk(c, 0.12);
            if (Math.abs(x - 18) < Math.max(1, (y - 10) * 0.35) && y > 10) c = hex("1e1612");
            img.set(x, y, c);
        }
    }
    img.rect(17, 0, 2, 3, pole);
    img.rect(15, 1, 1, 2, pole); img.rect(20, 1, 1, 2, pole);
    img.outline(O);
    return img;
}

function tomb(cross) {
    const img = new Img(10, 14), st = hex("7a7672");
    if (cross) {
        img.rect(4, 0, 2, 13, st);
        img.rect(1, 3, 8, 2, st);
        img.rect(4, 0, 1, 13, lt(st, 0.15));
    } else {
        img.rect(1, 3, 8, 10, st);
        img.rect(2, 1, 6, 2, st);
        img.rect(1, 3, 1, 10, lt(st, 0.15));
        img.rect(7, 3, 1, 10, dk(st, 0.25));
        img.rect(3, 5, 4, 1, dk(st, 0.35));
        img.rect(3, 7, 4, 1, dk(st, 0.35));
    }
    img.rect(0, 13, 10, 1, hex("3a3a30"));
    img.outline(O);
    return img;
}

function dummy() {
    const img = new Img(14, 24), straw = hex("b8984e"), post = hex("4a3424"), rope = hex("6a4e2e");
    img.rect(6, 12, 2, 12, post);
    img.rect(1, 8, 12, 2, post);
    img.ell(7, 12, 4, 5, function (x, y) { return (x + y) % 3 === 0 ? dk(straw, 0.15) : straw; });
    img.ell(7, 4, 3, 3, straw);
    img.rect(3, 13, 8, 1, rope);
    img.rect(6, 3, 1, 1, dk(straw, 0.5)); img.rect(8, 3, 1, 1, dk(straw, 0.5));
    img.outline(O);
    return img;
}

function barrel() {
    const img = new Img(10, 12), w = hex("6a4a2e"), band = hex("3a3634");
    img.rect(1, 1, 8, 10, function (x, y) { return x < 3 ? lt(w, 0.1) : (x > 6 ? dk(w, 0.25) : w); });
    img.rect(2, 0, 6, 1, w); img.rect(2, 11, 6, 1, w);
    img.rect(1, 3, 8, 1, band); img.rect(1, 8, 8, 1, band);
    img.rect(2, 0, 6, 1, dk(w, 0.3));
    img.outline(O);
    return img;
}

function crate() {
    const img = new Img(11, 10), w = hex("7a5a38");
    img.rect(0, 0, 11, 10, w);
    img.rect(0, 0, 11, 1, lt(w, 0.15)); img.rect(0, 9, 11, 1, dk(w, 0.3));
    img.rect(0, 0, 1, 10, dk(w, 0.2)); img.rect(10, 0, 1, 10, dk(w, 0.3));
    for (let i = 0; i < 9; i++) img.set(1 + i, 1 + i * 0.9, dk(w, 0.35));
    img.outline(O);
    return img;
}

function sign() {
    const img = new Img(46, 10), w = hex("5a4028");
    img.rect(0, 0, 46, 10, function (x, y) { return (hsh(x >> 2, y, 8) % 5 === 0) ? dk(w, 0.15) : w; });
    img.rect(0, 0, 46, 1, lt(w, 0.15)); img.rect(0, 9, 46, 1, dk(w, 0.35));
    img.set(2, 2, hex("2a2624")); img.set(43, 2, hex("2a2624"));
    img.outline(O);
    return img;
}

function banner(col) {
    const img = new Img(8, 18), c = hex(col);
    img.rect(0, 0, 8, 1, hex("4a3424"));
    for (let y = 1; y < 18; y++) {
        const w = y > 14 ? 8 - (y - 14) * 2 : 8;
        img.rect(Math.floor((8 - w) / 2), y, w, 1, function (x) { return x < 2 ? lt(c, 0.1) : (x > 5 ? dk(c, 0.25) : c); });
    }
    img.rect(3, 5, 2, 6, hex("c8a850")); img.rect(2, 7, 4, 1, hex("c8a850"));
    img.outline(O);
    return img;
}

const OBJ = [
    ["porta", door], ["janela", function () { return windowImg(false); }], ["janela_noite", function () { return windowImg(true); }],
    ["arvore", tree], ["tenda", tent], ["lapide", function () { return tomb(false); }], ["cruz", function () { return tomb(true); }],
    ["boneco", dummy], ["barril", barrel], ["caixa", crate], ["placa", sign],
    ["estandarte", function () { return banner("6a2a24"); }], ["estandarte_azul", function () { return banner("2c3e5e"); }],
];

for (const t of TEX) save(t[0], t[1]());
for (const o of OBJ) save(o[0], o[1]());
console.log("pronto: " + (TEX.length + OBJ.length) + " imagens da cidade");
