// Gerador de sprites medievais do Labirinto do Bárbaro (script do Besprited).
//
// Uso (linha de comando):
//   Besprited.exe -b --set out=C:/caminho/para/sprites --script gerar_sprites.js
//
// Cada personagem vira uma folha PNG com 3 colunas (parado, passo A, passo B)
// e 3 linhas (de frente, de costas, de lado olhando para a direita).
// O jogo espelha a linha de lado para olhar para a esquerda.
// Também grava art/preview.png com todas as folhas ampliadas.
// Para mudar um personagem, edite a ficha dele (função add, mais abaixo) e rode de novo.
// Os PNGs também podem ser abertos e retocados à mão no Besprited.

storage.load("out");
const OUT = String(storage.get("out") || ".").replace(/\\/g, "/");

// ------------------------------------------------------------------ cores

function hex(h) {
    return [parseInt(h.slice(0, 2), 16), parseInt(h.slice(2, 4), 16), parseInt(h.slice(4, 6), 16)];
}
function mixc(a, b, t) {
    return [0, 1, 2].map(function (i) { return Math.round(a[i] + (b[i] - a[i]) * t); });
}
function clamp(v) { return Math.max(0, Math.min(255, Math.round(v))); }
function lit(c) { return mixc(c.map(function (v) { return clamp(v * 1.2 + 10); }), [255, 236, 196], 0.12); }
function dim(c) { return mixc(c.map(function (v) { return v * 0.6; }), [34, 26, 56], 0.2); }
function dk(c, k) { return c.map(function (v) { return clamp(v * (1 - k)); }); }
function lt(c, k) { return c.map(function (v) { return clamp(v + (255 - v) * k); }); }
const OUTLINE = [20, 14, 18];

function hsh(x, y) {
    let h = (x * 374761393 + y * 668265263) | 0;
    h = Math.imul(h ^ (h >>> 13), 1274126177);
    return (h ^ (h >>> 16)) >>> 0;
}

// ------------------------------------------------------------------ tela

let PART = 0;
function np() { PART += 1; return PART; }

function Cv(w, h) {
    this.w = w; this.h = h;
    this.c = new Array(w * h).fill(null);
    this.p = new Int32Array(w * h);
    this.f = new Uint8Array(w * h);
}
Cv.prototype.set = function (x, y, c, p, flat) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || y < 0 || x >= this.w || y >= this.h || !c) return;
    const col = (typeof c === "function") ? c(x, y) : c;
    const i = y * this.w + x;
    this.c[i] = col; this.p[i] = p; this.f[i] = flat ? 1 : 0;
};
Cv.prototype.get = function (x, y) {
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return null;
    return this.c[y * this.w + x];
};
Cv.prototype.pid = function (x, y) {
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return 0;
    const i = y * this.w + x;
    return this.c[i] ? this.p[i] : 0;
};
Cv.prototype.rect = function (x, y, w, h, c, p, flat) {
    for (let j = 0; j < h; j++)
        for (let i = 0; i < w; i++)
            this.set(x + i, y + j, c, p, flat);
};
Cv.prototype.ell = function (cx, cy, rx, ry, c, p, flat) {
    for (let y = Math.floor(cy - ry) - 1; y <= Math.ceil(cy + ry) + 1; y++)
        for (let x = Math.floor(cx - rx) - 1; x <= Math.ceil(cx + rx) + 1; x++) {
            const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
            if (dx * dx + dy * dy <= 1.0) this.set(x, y, c, p, flat);
        }
};
Cv.prototype.line = function (x0, y0, x1, y1, c, p, flat, w) {
    const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0), 1);
    w = w || 1;
    for (let i = 0; i <= n; i++) {
        const x = x0 + (x1 - x0) * i / n, y = y0 + (y1 - y0) * i / n;
        this.rect(Math.round(x - (w - 1) / 2), Math.round(y), w, 1, c, p, flat);
    }
};
Cv.prototype.erase = function (x, y) {
    if (x < 0 || y < 0 || x >= this.w || y >= this.h) return;
    this.c[y * this.w + x] = null;
};
// Sombreamento por peça (luz de cima-esquerda) e contorno escuro.
Cv.prototype.render = function () {
    const w = this.w, h = this.h, out = new Uint8Array(w * h * 4);
    for (let y = 0; y < h; y++)
        for (let x = 0; x < w; x++) {
            const i = y * w + x, c = this.c[i];
            if (!c) continue;
            let col = c;
            if (!this.f[i]) {
                const p = this.p[i];
                const up = this.pid(x, y - 1) !== p, lf = this.pid(x - 1, y) !== p;
                const dn = this.pid(x, y + 1) !== p, rt = this.pid(x + 1, y) !== p;
                if ((up || lf) && !(dn || rt)) col = lit(c);
                else if ((dn || rt) && !(up || lf)) col = dim(c);
                else if (dn && lf && !up) col = dk(c, 0.15);
            }
            out[i * 4] = col[0]; out[i * 4 + 1] = col[1]; out[i * 4 + 2] = col[2]; out[i * 4 + 3] = 255;
        }
    for (let y = 0; y < h; y++)
        for (let x = 0; x < w; x++) {
            const i = y * w + x;
            if (this.c[i]) continue;
            if (this.get(x - 1, y) || this.get(x + 1, y) || this.get(x, y - 1) || this.get(x, y + 1)) {
                out[i * 4] = OUTLINE[0]; out[i * 4 + 1] = OUTLINE[1]; out[i * 4 + 2] = OUTLINE[2]; out[i * 4 + 3] = 255;
            }
        }
    return out;
};

// ------------------------------------------------------------------ texturas

function texChain(base, bob) {
    return function (x, y) { return ((x + y - bob) % 2 === 0) ? dk(base, 0.25) : base; };
}
function texScales(base, bob) {
    return function (x, y) {
        const yy = y - bob;
        return (yy % 2 === 0 && (x + (yy % 4 === 0 ? 0 : 2)) % 4 === 0) ? dk(base, 0.2) : base;
    };
}
function texFur(base, bob) {
    return function (x, y) {
        const v = hsh(x, y - bob) % 9;
        return v === 0 ? lt(base, 0.18) : (v < 3 ? dk(base, 0.18) : base);
    };
}
function texPlate(base, bob) {
    return function (x, y) { return ((y - bob) % 4 === 3) ? dk(base, 0.22) : base; };
}
function texCloth(base, bob) {
    return function (x, y) { return (hsh(x * 3, y - bob) % 13 === 0) ? dk(base, 0.1) : base; };
}

// ------------------------------------------------------------------ humanoide

function human(cv, s, dir, fr) {
    const W = s.W, H = s.H, cx = Math.floor(W / 2);
    const feet = H - 3;
    const walk = fr === 0 ? 0 : (fr === 1 ? 1 : -1);
    const bob = fr === 0 ? 0 : -1;
    const hipY = feet - s.leg + bob;
    const shY = hipY - s.torso;
    const headTop = shY - 1 - s.headH;
    const headBot = shY - 2;                      // última linha da cabeça
    const hx0 = cx - Math.floor(s.headW / 2);
    const hx1 = hx0 + s.headW - 1;
    const ey = headTop + Math.floor(s.headH * 0.5);
    const es = s.headW >= 12 ? 2 : 1;             // tamanho dos olhos
    const front = dir === "down", back = dir === "up", side = dir === "side";

    const skinC = hex(s.skin);
    const skin = s.scales ? texScales(skinC, bob) : skinC;
    const hair = s.hair ? hex(s.hair) : null;
    const topC = hex(s.shirt);
    const pants = hex(s.pants);
    const boots = hex(s.boots);
    const eye = s.eye ? hex(s.eye) : [24, 16, 14];
    const metal = [176, 170, 160];
    let top = topC;
    if (s.top === "bare") top = skin;
    else if (s.top === "chain") top = texChain(topC, bob);
    else if (s.top === "plate") top = texPlate(topC, bob);
    else if (s.top === "fur") top = texFur(topC, bob);
    else top = texCloth(topC, bob);
    let sleeve = s.sleeve ? hex(s.sleeve) : top;
    if (s.sleeve === "skin") sleeve = skin;
    if (s.top === "bare" && !s.sleeve) sleeve = skin;
    const hand = s.glove ? hex(s.glove) : skin;
    const lw = s.legW || Math.max(2, s.hip - 1);
    const d = Math.max(3, s.sh - 2);              // meia-largura de lado
    const isRobe = s.top === "robe";
    const bones = s.skeleton;

    // ---------------- pedaços

    function tail(over) {
        if (!s.tail) return;
        const tc = s.tail === "dragon" ? skin : hex(s.hair || s.skin);
        const p = np();
        const tip = walk;
        if (s.tail === "beast") {
            if (front && !over) {
                const bx = cx + s.hip;
                cv.line(bx, hipY + 2, bx + 3, hipY + 5, tc, p, false, 2);
                cv.line(bx + 3, hipY + 5, bx + 4 + tip, hipY + 2, tc, p, false, 2);
                cv.set(bx + 4 + tip, hipY + 1, lt(hex(s.hair || s.skin), 0.3), p);
            } else if (back && over) {
                cv.line(cx, hipY + 1, cx + 3, hipY + 6, tc, p, false, 3);
                cv.line(cx + 3, hipY + 6, cx + 6 + tip, hipY + 3, tc, p, false, 2);
                cv.set(cx + 6 + tip, hipY + 2, lt(hex(s.hair || s.skin), 0.3), p);
            } else if (side && !over) {
                const bx = cx - d;
                cv.line(bx, hipY + 2, bx - 4, hipY + 5, tc, p, false, 2);
                cv.line(bx - 4, hipY + 5, bx - 6, hipY + 2 + tip, tc, p, false, 2);
            }
        } else {
            if (front && !over) {
                const bx = cx + s.hip;
                cv.line(bx, feet - 4, bx + 4, feet - 1 + Math.min(0, tip), tc, p, false, 2);
            } else if (back && over) {
                cv.line(cx - 1, hipY + 1, cx - 1 + tip, feet - 3, tc, p, false, 4);
                cv.line(cx - 1 + tip, feet - 3, cx + 3 + tip, feet, tc, p, false, 2);
            } else if (side && !over) {
                const bx = cx - d;
                cv.line(bx, hipY + 1, bx - 5, feet - 4, tc, p, false, 4);
                cv.line(bx - 5, feet - 4, bx - 10, feet - 1 + Math.min(0, tip), tc, p, false, 2);
            }
        }
    }

    function cape(over) {
        if (!s.cape) return;
        const cc = hex(s.cape), p = np();
        const fl = walk === 0 ? 0 : 1;
        if (front && !over) {
            cv.rect(cx - s.sh - s.armW - 1, shY, (s.sh + s.armW + 1) * 2, feet - 4 - shY, dk(cc, 0.3), p);
        } else if (back && over) {
            const bot = feet - 3;
            for (let y = shY; y <= bot; y++) {
                const r = y - shY;
                const half = s.sh + 1 + Math.floor(r / 5) + (y > bot - 3 ? fl : 0);
                cv.rect(cx - half, y, half * 2, 1, function (x, yy) {
                    return ((x - cx + 64) % 4 === 1 && r > 2) ? dk(cc, 0.2) : cc;
                }, p);
            }
            if (s.capeTorn) for (let x = cx - s.sh - 4; x < cx + s.sh + 4; x++) if (hsh(x, 7) % 3 === 0) cv.erase(x, bot);
        } else if (side && !over) {
            for (let y = shY; y <= feet - 4; y++) {
                const r = y - shY;
                const back = cx - d - 1 - Math.floor(r / 4) - (fl * Math.floor(r / 6));
                cv.rect(back, y, cx - back, 1, dk(cc, 0.1), p);
            }
        }
    }

    function legs() {
        if (isRobe) {
            // só a ponta das botas aparece debaixo da túnica
            if (front || back) {
                const pB = np();
                cv.rect(cx - s.hip, feet - 1 - (walk === 1 ? 1 : 0), lw, 2, boots, pB);
                const pB2 = np();
                cv.rect(cx + s.hip - lw, feet - 1 - (walk === -1 ? 1 : 0), lw, 2, boots, pB2);
            } else {
                const pB = np();
                cv.rect(cx - 1 + walk * 2, feet - 1, 4, 2, boots, pB);
            }
            return;
        }
        const legC = bones ? skin : pants;
        if (front || back) {
            const xs = [cx - s.hip, cx + s.hip - lw];
            for (let k = 0; k < 2; k++) {
                const lift = (k === 0 ? walk === 1 : walk === -1) ? 1 : 0;
                const x0 = xs[k], topY = hipY + 2, bot = feet - lift;
                const pL = np(), pB = np();
                cv.rect(x0, topY, lw, bot - topY - 2, legC, pL);
                if (!s.barefoot) {
                    cv.rect(x0, bot - 2, lw, 3, boots, pB);
                    cv.set(k === 0 ? x0 - 1 : x0 + lw, bot, boots, pB);
                } else {
                    cv.rect(x0, bot - 2, lw, 3, legC, pL);
                }
            }
        } else {
            const lw2 = bones ? 2 : Math.max(3, s.hip);
            const strides = [-walk * 2, walk * 2];
            for (let k = 0; k < 2; k++) {
                const st = strides[k];
                const pL = np(), pB = np();
                const lc = k === 0 ? dk(bones ? skinC : pants, 0.3) : legC;
                const bc = k === 0 ? dk(boots, 0.3) : boots;
                for (let y = hipY + 2; y <= feet; y++) {
                    const t = (y - hipY - 2) / Math.max(1, feet - hipY - 2);
                    const x0 = cx - Math.floor(lw2 / 2) + Math.round(st * t);
                    const isBoot = y >= feet - 2 && !s.barefoot;
                    cv.rect(x0, y, lw2, 1, isBoot ? bc : lc, isBoot ? pB : pL);
                    if (y >= feet - 1) cv.set(x0 + lw2, y, isBoot ? bc : lc, isBoot ? pB : pL);
                }
            }
        }
    }

    function pelvis() {
        if (isRobe) return;
        const p = np();
        if (bones) {
            cv.rect(cx - s.hip + 1, hipY, s.hip * 2 - 2, 2, skin, p);
            return;
        }
        if (front || back) cv.rect(cx - s.hip, hipY, s.hip * 2, 2, pants, p);
        else cv.rect(cx - d, hipY, d * 2, 2, pants, p);
        if (s.loin) {
            const lc = hex(s.loin), pl = np();
            if (front || back) {
                cv.rect(cx - 2, hipY, 4, 5, texFur(lc, bob), pl);
            } else {
                cv.rect(cx - d, hipY, d * 2, 3, texFur(lc, bob), pl);
            }
        }
    }

    function torso() {
        const p = np();
        const half0 = (front || back) ? s.sh : d;
        const half1 = (front || back) ? s.hip : d - 1;
        if (bones) {
            // coluna e costelas
            cv.rect(cx - 1, shY, 2, s.torso, skin, p);
            for (let r = 1; r < Math.floor(s.torso * 0.65); r += 2) {
                const half = (front || back) ? s.sh - 1 - Math.floor(r / 4) : d;
                cv.rect(cx - half, shY + r, half * 2, 1, skin, p);
            }
            cv.rect(cx - half0, shY, half0 * 2, 1, skin, p);
            return;
        }
        for (let r = 0; r < s.torso; r++) {
            const t = r / Math.max(1, s.torso - 1);
            let half = Math.round(half0 + (half1 - half0) * t);
            if (r === 0) half -= 1;
            if (s.belly && t > 0.4 && t < 0.95) half += 1;
            let x0 = cx - half, w = half * 2;
            if (side && r > 0 && r < s.torso / 2) w += 1;
            cv.rect(x0, shY + r, w, 1, top, p);
        }
        if (isRobe) {
            const pr = np();
            for (let y = hipY; y <= feet - 1; y++) {
                const r = y - hipY;
                const half = ((front || back) ? s.hip + 1 : d) + Math.floor(r / 4);
                const sway = (y > feet - 4) ? walk : 0;
                cv.rect(cx - half + sway, y, half * 2, 1, top, pr);
            }
            if (s.trim) {
                const tc = hex(s.trim), pt = np();
                const half = ((front || back) ? s.hip + 1 : d) + Math.floor((feet - 1 - hipY) / 4);
                cv.rect(cx - half + walk, feet - 1, half * 2, 1, tc, pt, true);
                if (front) cv.rect(cx - 1, shY + 1, 2, feet - 2 - shY, tc, pt, true);
            }
        } else if (s.skirt) {
            const pr = np();
            for (let y = hipY; y < hipY + s.skirt; y++) {
                const half = ((front || back) ? s.hip + 1 : d) + (y - hipY > 1 ? 1 : 0);
                cv.rect(cx - half, y, half * 2, 1, top, pr);
            }
        }
        if (s.tabard && !side) {
            const tc = hex(s.tabard), pt = np();
            const tw = Math.max(2, s.sh - 2);
            cv.rect(cx - Math.floor(tw / 2) - 1, shY + 1, tw + 2, s.torso + 3, tc, pt);
            if (s.emblem) {
                const ec = hex(s.emblem), pe = np();
                cv.rect(cx - 1, shY + 3, 2, 4, ec, pe, true);
                cv.rect(cx - 2, shY + 4, 4, 1, ec, pe, true);
            }
        } else if (s.tabard && side) {
            const tc = hex(s.tabard), pt = np();
            cv.rect(cx, shY + 1, d, s.torso + 3, tc, pt);
        }
        if (s.strap && front) {
            const sc = hex(s.strap), ps = np();
            cv.line(cx - s.sh + 1, shY + 1, cx + s.hip - 1, hipY - 2, sc, ps, true, 1);
        }
        if (s.top === "bare" && front && !bones) {
            const pc = dk(skinC, 0.22);
            cv.rect(cx - 3, shY + 4, 2, 1, pc, p, true);
            cv.rect(cx + 1, shY + 4, 2, 1, pc, p, true);
            cv.rect(cx - 1, shY + 6, 1, s.torso - 8, pc, p, true);
        }
        if (s.tattoo && (front || back)) {
            const tc = hex(s.tattoo), pt = np();
            for (let r = 2; r < s.torso - 2; r += 3) {
                cv.set(cx - s.sh + 2 + (r % 2), shY + r, tc, pt, true);
                cv.set(cx + s.sh - 3 - (r % 2), shY + r, tc, pt, true);
            }
        }
        if (s.belt && !isRobe) {
            const bc = hex(s.belt), pb = np();
            const bw = (front || back) ? s.hip : d;
            cv.rect(cx - bw, hipY - 1, bw * 2, 1, bc, pb);
            if (front) cv.rect(cx - 1, hipY - 1, 2, 1, metal, pb, true);
        }
        if (s.top === "plate" && (front || back)) {
            const pc = lt(topC, 0.25), pp = np();
            cv.rect(cx - 2, shY + 2, 1, s.torso - 4, pc, pp, true);
        }
    }

    function armFB(sgn, behind) {
        const pA = np(), pH = np();
        const swing = walk === 0 ? 0 : (sgn < 0 ? walk : -walk);
        const aw = bones ? 2 : s.armW;
        const ax = sgn < 0 ? cx - s.sh - aw : cx + s.sh;
        const topY = shY + 1, len = s.torso + 1 - swing;
        const sc = behind ? dk(hex(s.sleeve && s.sleeve !== "skin" ? s.sleeve : (s.top === "bare" ? s.skin : s.shirt)), 0.0) : sleeve;
        cv.rect(ax, topY, aw, len - 2, sc, pA);
        cv.rect(ax, topY + len - 2, aw, 2, hand, pH);
        if (!bones) cv.erase(sgn < 0 ? ax : ax + aw - 1, topY);
        if (s.pauldron) {
            const pc = hex(s.pauldron), pp = np();
            cv.ell(ax + aw / 2, topY + 1, aw / 2 + 1, 2, pc, pp);
        }
    }

    function armSide(far) {
        const pA = np(), pH = np();
        const swing = far ? walk * 2 : -walk * 2;
        const aw = bones ? 2 : s.armW;
        const x0 = cx - 1 + (far ? 1 : 0);
        const hx = x0 + swing;
        const sc = far ? dk(bones ? skinC : (s.top === "bare" && !s.sleeve ? skinC : hex(s.sleeve && s.sleeve !== "skin" ? s.sleeve : s.shirt)), 0.3) : sleeve;
        const hc = far ? dk(s.glove ? hex(s.glove) : skinC, 0.3) : hand;
        cv.line(x0, shY + 1, hx, hipY - 1, sc, pA, false, aw);
        cv.rect(hx - Math.floor((aw - 1) / 2), hipY, aw, 2, hc, pH);
        if (s.pauldron && !far) {
            const pc = hex(s.pauldron), pp = np();
            cv.ell(x0 + 0.5, shY + 1.5, aw / 2 + 1, 2, pc, pp);
        }
    }

    function mantle() {
        if (!s.mantle) return;
        const mc = texFur(hex(s.mantle), bob), p = np();
        if (front || back) {
            const half = s.sh + s.armW;
            for (let y = shY - 1; y <= shY + 2; y++) {
                const inset = (y === shY - 1) ? 3 : (y === shY + 2 ? 1 : 0);
                cv.rect(cx - half + inset, y, (half - inset) * 2, 1, mc, p);
            }
            if (front) cv.rect(cx - 2, shY - 1, 4, 2, top, np());
        } else {
            for (let y = shY - 1; y <= shY + 2; y++) cv.rect(cx - d - 2, y, d * 2 + 3, 1, mc, p);
        }
    }

    function head() {
        const p = np();
        if (!bones) cv.rect(cx - 1, shY - 1, 2, 1, skin, np());
        else cv.rect(cx - 1, shY - 1, 2, 1, skin, p);
        if (side) {
            const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1;
            for (let r = 0; r < s.headH; r++) {
                let inL = 0, inR = 0;
                if (r === 0) { inL = 2; inR = 2; }
                else if (r === 1) { inL = 1; inR = 1; }
                else if (r === s.headH - 1) { inL = 2; inR = 1; }
                cv.rect(hs + inL, headTop + r, hw - inL - inR, 1, skin, p);
            }
            const fx = hs + hw - 1;          // borda da frente do rosto
            cv.set(fx + 1, ey + 1, skin, p);  // nariz
            if (s.snout) { cv.rect(fx + 1, ey + 1, 2, 2, skin, p); }
            if (bones) {
                cv.rect(fx - 2, ey - 1, 2, 2, [20, 12, 12], p, true);
                cv.set(fx - 1, ey, hex("e04020"), p, true);
                cv.rect(fx - 1, ey + 3, 2, 1, [60, 50, 40], p, true);
                return;
            }
            cv.rect(fx - 1 - (es - 1), ey, es, es, s.glowEye ? hex(s.glowEye) : eye, p, true);
            cv.rect(fx - 2, ey - 1, 2, 1, dk(skinC, 0.35), p, true);
            if (!s.beard) cv.set(fx - 1, ey + 3, dk(skinC, 0.3), p, true);
            if (s.tusks) cv.set(fx, ey + 3, hex("e8e0c8"), p, true);
            return;
        }
        for (let r = 0; r < s.headH; r++) {
            let inset = 0;
            if (r === 0) inset = 2;
            else if (r === 1 || r === s.headH - 1) inset = 1;
            cv.rect(hx0 + inset, headTop + r, s.headW - inset * 2, 1, skin, p);
        }
        if (!front) return;
        if (bones) {
            cv.rect(cx - 3, ey - 1, 2, 2, [20, 12, 12], p, true);
            cv.rect(cx + 1, ey - 1, 2, 2, [20, 12, 12], p, true);
            cv.set(cx - 2, ey, hex("e04020"), p, true);
            cv.set(cx + 1, ey, hex("e04020"), p, true);
            cv.rect(cx - 2, ey + 3, 4, 1, [60, 50, 40], p, true);
            return;
        }
        const ec = s.glowEye ? hex(s.glowEye) : eye;
        const gap = s.headW >= 12 ? 2 : 1;
        cv.rect(cx - gap - es, ey, es, es, ec, p, true);
        cv.rect(cx + gap, ey, es, es, ec, p, true);
        const bc = s.hair ? dk(hex(s.hair), 0.1) : dk(skinC, 0.35);
        cv.rect(cx - gap - es - 1, ey - 1, es + 1, 1, bc, p, true);
        cv.rect(cx + gap, ey - 1, es + 1, 1, bc, p, true);
        cv.set(cx, ey + 1 + (es - 1), dk(skinC, 0.2), p, true);
        if (!s.beard && ey + 3 <= headBot) cv.rect(cx - 1, ey + 3 + (es - 1), 2, 1, dk(skinC, 0.32), p, true);
        if (s.snout) cv.rect(cx - 1, ey + 1, 2, 2, lt(skinC, 0.1), p, true);
        if (s.tusks) {
            cv.set(cx - 2, ey + 3, hex("e8e0c8"), p, true);
            cv.set(cx + 1, ey + 3, hex("e8e0c8"), p, true);
        }
    }

    function hairDraw() {
        if (!hair || s.hairStyle === "bald") {
            if (s.hairStyle === "topknot" && hair) {
                const p = np();
                cv.rect(cx - 1, headTop - 2, 2, 2, hair, p);
            }
            return;
        }
        const p = np();
        const hc = hair;
        const st = s.hairStyle || "short";
        if (side) {
            const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1;
            if (st !== "topknot") {
                cv.rect(hs + 1, headTop - 1, hw - 3, 1, hc, p);
                cv.rect(hs, headTop, hw - 1, 2, hc, p);
                cv.rect(hs - 1, headTop + 1, 3, Math.floor(s.headH * 0.7), hc, p);
            }
            if (st === "long") cv.rect(hs - 1, headTop + 2, 3, s.headH + 3, hc, p);
            if (st === "braid") cv.line(hs, headTop + 3, hs - 1, shY + 4, hc, p, false, 2);
            if (st === "topknot") cv.rect(hs + 1, headTop - 2, 2, 2, hc, p);
            if (st === "mohawk") cv.rect(hs, headTop - 2, hw - 2, 2, hc, p);
            return;
        }
        if (back) {
            if (st === "mohawk") { cv.rect(cx - 1, headTop - 2, 2, s.headH, hc, p); return; }
            if (st === "topknot") { cv.rect(cx - 1, headTop - 2, 2, 2, hc, p); return; }
            for (let r = -1; r < s.headH - 1; r++) {
                let inset = r === -1 ? 2 : (r === 0 ? 1 : 0);
                cv.rect(hx0 + inset, headTop + r, s.headW - inset * 2, 1, hc, p);
            }
            if (st === "long") cv.rect(hx0, headBot, s.headW, 5, hc, p);
            if (st === "braid") cv.line(cx - 1, headBot, cx - 1, shY + 6, function (x, y) { return y % 2 ? dk(hc, 0.2) : hc; }, p, false, 2);
            return;
        }
        // de frente
        if (st === "mohawk") { cv.rect(cx - 1, headTop - 2, 2, 3, hc, p); return; }
        if (st === "topknot") { cv.rect(cx - 1, headTop - 2, 2, 2, hc, p); return; }
        cv.rect(hx0 + 2, headTop - 1, s.headW - 4, 1, hc, p);
        cv.rect(hx0 + 1, headTop, s.headW - 2, 1, hc, p);
        cv.rect(hx0, headTop + 1, s.headW, 1, hc, p);
        cv.set(hx0, headTop + 2, hc, p);
        cv.set(hx1, headTop + 2, hc, p);
        if (s.headH >= 10) cv.rect(hx0, headTop + 2, s.headW, 1, hc, p);
        if (st === "long") {
            cv.rect(hx0 - 1, headTop + 1, 2, s.headH + 3, hc, p);
            cv.rect(hx1, headTop + 1, 2, s.headH + 3, hc, p);
        }
        if (st === "braid") {
            const bz = function (x, y) { return y % 2 ? dk(hc, 0.22) : hc; };
            cv.rect(hx0 - 1, headTop + 2, 1, s.headH + 4, bz, p);
            cv.rect(hx1 + 1, headTop + 2, 1, s.headH + 4, bz, p);
        }
    }

    function beard() {
        if (!s.beard || !hair || back) return;
        const p = np();
        const bc = s.beardCol ? hex(s.beardCol) : hair;
        if (side) {
            const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1, fx = hs + hw - 1;
            const len = s.beard === "long" ? 6 : (s.beard === "braided" ? s.torso - 2 : 2);
            cv.rect(fx - 3, ey + 2, 4, headBot - ey - 1, bc, p);
            cv.rect(fx - 2, headBot + 1, 3, len, bc, p);
            return;
        }
        cv.set(hx0, ey + 1, bc, p);
        cv.set(hx1, ey + 1, bc, p);
        cv.rect(hx0, ey + 2, s.headW, headBot - ey - 1, bc, p);
        cv.rect(hx0 + 1, headBot + 1, s.headW - 2, 1, bc, p);
        if (s.beard === "long" || s.beard === "braided") {
            const len = s.beard === "long" ? 5 : s.torso - 2;
            for (let r = 0; r < len; r++) {
                const w = Math.max(2, s.headW - 2 - Math.floor(r / 2));
                const col = (s.beard === "braided" && r % 2) ? dk(bc, 0.22) : bc;
                cv.rect(cx - Math.floor(w / 2), headBot + 2 + r, w, 1, col, p);
            }
        }
        cv.rect(cx - 1, ey + 3, 2, 1, dk(bc, 0.35), p, true);
    }

    function helm() {
        if (!s.helm) return;
        const hc = s.helmCol ? hex(s.helmCol) : [120, 118, 116];
        const p = np();
        const hw = side ? s.headW - 1 : s.headW;
        const hs = side ? cx - Math.floor(hw / 2) + 1 : hx0;
        const he = hs + hw - 1;
        if (s.helm === "nasal" || s.helm === "dwarf" || s.helm === "great") {
            const bot = s.helm === "great" ? headBot : ey - 1;
            const extra = s.helm === "dwarf" ? 1 : 0;
            for (let y = headTop - 1 - extra; y <= bot; y++) {
                const inset = (y === headTop - 1 - extra) ? 2 : (y === headTop - extra ? 1 : 0);
                cv.rect(hs - (y >= headTop ? 1 : 0) + inset, y, hw + (y >= headTop ? 2 : 0) - inset * 2, 1, hc, p);
            }
            const rim = s.helm === "dwarf" ? hex("b08a40") : dk(hc, 0.25);
            if (s.helm !== "great") cv.rect(hs - 1, ey - 1, hw + 2, 1, rim, np());
            if (s.helm === "nasal" && front) cv.rect(cx - 1, ey - 1, 2, 3, hc, np());
            if (s.helm === "nasal" && side) cv.rect(he, ey - 1, 1, 3, hc, np());
            if (s.helm === "great") {
                const slit = [16, 10, 10];
                if (front) cv.rect(hs, ey, hw, 1, slit, np(), true);
                if (side) cv.rect(he - 3, ey, 4, 1, slit, np(), true);
                if (s.glowEye && front) {
                    cv.set(cx - 2, ey, hex(s.glowEye), np(), true);
                    cv.set(cx + 1, ey, hex(s.glowEye), np(), true);
                }
                if (s.glowEye && side) cv.set(he - 1, ey, hex(s.glowEye), np(), true);
            }
            if (s.helm === "dwarf") cv.rect(cx - 1, headTop - 3, 2, 1, hex("b08a40"), np());
            if (back) cv.rect(hs - 1, headTop, hw + 2, ey - headTop + 2, hc, p);
            return;
        }
        if (s.helm === "hood" || s.helm === "mask") {
            const x0 = hs - 1, x1 = he + 1;
            for (let y = headTop - 1; y <= shY + 1; y++) {
                for (let x = x0; x <= x1; x++) {
                    if (y === headTop - 1 && (x <= x0 + 1 || x >= x1 - 1)) continue;
                    if (y === headTop && (x === x0 || x === x1)) continue;
                    let open = false;
                    if (front) open = (x >= hs + 1 && x <= he - 1 && y >= ey - 1 && y <= headBot);
                    if (side) open = (x >= he - 2 && y >= ey - 1 && y <= headBot);
                    if (y > headBot && (front || side)) {
                        const half = (front ? s.sh - 1 : d + 1);
                        if (x < cx - half || x > cx + half - 1) continue;
                        if (front && x >= hs + 1 && x <= he - 1 && y === headBot + 1 && !s.beard) continue;
                    }
                    if (!open) cv.set(x, y, hc, p);
                }
            }
            if (back && s.hoodPoint) cv.rect(cx - 1, shY + 2, 2, 2, hc, p);
            // sombra que o capuz faz no rosto
            if (front) cv.rect(hs + 1, ey - 1, hw - 2, 1, dk(skinC, 0.45), np(), true);
            if (side) cv.rect(he - 2, ey - 1, 2, 1, dk(skinC, 0.45), np(), true);
            if (s.helm === "mask" && (front || side)) {
                const mc = hex("dcdad2"), pm = np();
                if (front) {
                    cv.rect(hs + 1, ey - 1, hw - 2, headBot - ey + 2, mc, pm);
                    cv.rect(cx - 3, ey, 2, 1, [16, 10, 10], pm, true);
                    cv.rect(cx + 1, ey, 2, 1, [16, 10, 10], pm, true);
                    cv.set(cx - 1, ey + 3, dk(mc, 0.35), pm, true);
                } else {
                    cv.rect(he - 2, ey - 1, 3, headBot - ey + 2, mc, pm);
                    cv.set(he - 1, ey, [16, 10, 10], pm, true);
                }
            }
        }
    }

    function ears() {
        if (!s.ears) return;
        const ec = s.ears === "beast" ? hex(s.hair || s.skin) : skinC;
        const p = np();
        if (s.ears === "elf") {
            if (side) {
                const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1, mx = hs + Math.floor(hw / 2) - 1;
                cv.set(mx, ey, ec, p); cv.set(mx - 1, ey - 1, ec, p); cv.set(mx - 2, ey - 2, ec, p);
                return;
            }
            cv.set(hx0 - 1, ey, ec, p); cv.set(hx0 - 1, ey - 1, ec, p); cv.set(hx0 - 2, ey - 2, ec, p);
            cv.set(hx1 + 1, ey, ec, p); cv.set(hx1 + 1, ey - 1, ec, p); cv.set(hx1 + 2, ey - 2, ec, p);
            return;
        }
        // orelhas de fera, no alto da cabeça
        const inner = hex("c88a7a");
        if (side) {
            const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1;
            cv.rect(hs + 1, headTop - 1, 3, 1, ec, p);
            cv.rect(hs + 1, headTop - 2, 2, 1, ec, p);
            cv.set(hs + 1, headTop - 3, ec, p);
            return;
        }
        for (const sgn of [-1, 1]) {
            const bx = sgn < 0 ? hx0 : hx1;
            cv.rect(sgn < 0 ? bx : bx - 2, headTop - 1, 3, 1, ec, p);
            cv.rect(sgn < 0 ? bx : bx - 1, headTop - 2, 2, 1, ec, p);
            cv.set(bx, headTop - 3, ec, p);
            if (front) cv.set(sgn < 0 ? bx + 1 : bx - 1, headTop - 1, inner, p, true);
        }
    }

    function horns() {
        if (!s.horns) return;
        const hc = hex(s.hornCol || "d6c8a8"), p = np();
        if (s.horns === "dragon") {
            if (side) {
                const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1;
                cv.line(hs + 3, headTop, hs - 1, headTop - 2, hc, p, false, 2);
                cv.line(hs - 1, headTop - 2, hs - 3, headTop - 2, hc, p);
                return;
            }
            cv.line(hx0 + 1, headTop, hx0 - 1, headTop - 3, hc, p, false, 2);
            cv.line(hx1 - 1, headTop, hx1 + 1, headTop - 3, hc, p, false, 2);
            return;
        }
        // chifres grandes de demônio (Guardião)
        const L = Math.floor(s.headW * 0.6);
        if (side) {
            const hw = s.headW - 1, hs = cx - Math.floor(hw / 2) + 1;
            cv.line(hs + 3, headTop + 1, hs - 2, headTop - L, hc, p, false, 3);
            cv.line(hs - 2, headTop - L, hs + 1, headTop - L - 3, hc, p, false, 2);
            return;
        }
        cv.line(hx0 + 1, headTop + 2, hx0 - L, headTop - 2, hc, p, false, 3);
        cv.line(hx0 - L, headTop - 2, hx0 - L + 1, headTop - L, hc, p, false, 2);
        cv.line(hx1 - 1, headTop + 2, hx1 + L, headTop - 2, hc, p, false, 3);
        cv.line(hx1 + L, headTop - 2, hx1 + L - 1, headTop - L, hc, p, false, 2);
    }

    // ---------------- ordem de desenho

    if (front) {
        tail(false); cape(false); legs(); pelvis(); torso();
        armFB(-1); armFB(1); mantle(); head(); hairDraw(); beard(); helm(); ears(); horns();
    } else if (back) {
        legs(); pelvis(); torso(); armFB(-1); armFB(1); head(); hairDraw(); helm(); ears(); horns();
        mantle(); cape(true); tail(true);
    } else {
        cape(false); armSide(true); tail(false); legs(); pelvis(); torso();
        head(); hairDraw(); beard(); helm(); ears(); horns(); armSide(false); mantle();
    }
}

// ------------------------------------------------------------------ rastejante (fera de seis patas)

function crawler(cv, s, dir, fr) {
    const W = s.W, H = s.H, cx = Math.floor(W / 2);
    const shell = hex(s.shell), belly = hex(s.belly), legC = hex(s.legs);
    const eye = hex("f0c030");
    const gy = H - 4;
    const step = fr === 0 ? 0 : (fr === 1 ? 1 : -1);
    const seg = function (base) {
        return function (x, y) { return (x % 3 === 0) ? dk(base, 0.28) : base; };
    };
    const segY = function (base) {
        return function (x, y) { return (y % 3 === 0) ? dk(base, 0.28) : base; };
    };
    if (dir === "side") {
        // pernas de trás (escuras) e da frente
        for (let k = 0; k < 3; k++) {
            const bx = cx - 7 + k * 6;
            const off = (k % 2 === 0 ? step : -step) * 2;
            cv.line(bx, gy - 7, bx - 2 + off, gy - 9, dk(legC, 0.35), np());
            cv.line(bx - 2 + off, gy - 9, bx - 3 + off, gy, dk(legC, 0.35), np());
        }
        cv.ell(cx - 5, gy - 8, 9, 6, seg(shell), np());
        cv.ell(cx + 4, gy - 9, 6, 5, shell, np());
        cv.rect(cx - 12, gy - 5, 20, 2, belly, np());
        cv.ell(cx + 11, gy - 8, 4, 3.5, dk(shell, 0.1), np());
        const pm = np();
        cv.line(cx + 14, gy - 7, cx + 17, gy - 5 - (step === 0 ? 0 : 1), hex("d8c8a0"), pm);
        cv.line(cx + 14, gy - 6, cx + 16, gy - 3, hex("d8c8a0"), pm);
        cv.set(cx + 12, gy - 10, eye, np(), true);
        cv.set(cx + 13, gy - 9, eye, np(), true);
        for (let k = 0; k < 3; k++) {
            const bx = cx - 5 + k * 6;
            const off = (k % 2 === 0 ? -step : step) * 2;
            cv.line(bx, gy - 6, bx + 2 + off, gy - 8, legC, np());
            cv.line(bx + 2 + off, gy - 8, bx + 3 + off, gy, legC, np());
        }
        // espinhos no dorso
        for (let k = 0; k < 4; k++) cv.set(cx - 9 + k * 4, gy - 15 + (k === 0 ? 1 : 0), dk(shell, 0.4), np());
        return;
    }
    const front = dir === "down";
    for (let k = 0; k < 3; k++) {
        const y = gy - 12 + k * 4;
        const off = (k % 2 === 0 ? step : -step);
        for (const sgn of [-1, 1]) {
            const p = np();
            const bx = cx + sgn * 6;
            cv.line(bx, y, bx + sgn * 5, y - 2 + off, legC, p);
            cv.line(bx + sgn * 5, y - 2 + off, bx + sgn * 8, y + 3 + off, legC, p);
        }
    }
    if (front) {
        cv.ell(cx, gy - 12, 8, 7, segY(shell), np());
        cv.ell(cx, gy - 5, 5.5, 4.5, dk(shell, 0.1), np());
        const pm = np();
        cv.line(cx - 3, gy - 2, cx - 2, gy + 1, hex("d8c8a0"), pm);
        cv.line(cx + 2, gy - 2, cx + 1, gy + 1, hex("d8c8a0"), pm);
        cv.set(cx - 3, gy - 6, eye, np(), true);
        cv.set(cx + 2, gy - 6, eye, np(), true);
        cv.set(cx - 2, gy - 7, eye, np(), true);
        cv.set(cx + 1, gy - 7, eye, np(), true);
    } else {
        cv.ell(cx, gy - 8, 8, 9, segY(shell), np());
        cv.rect(cx - 1, gy - 16, 2, 15, dk(shell, 0.3), np(), true);
        cv.ell(cx, gy - 17, 4, 2.5, dk(shell, 0.1), np());
    }
}

// ------------------------------------------------------------------ fichas

function base(extra) {
    const o = {W: 32, H: 48, leg: 13, torso: 12, sh: 6, hip: 4, headW: 8, headH: 8, armW: 3};
    for (const k in extra) o[k] = extra[k];
    return o;
}
const BODY = {
    humano: {},
    barbaro: {leg: 14, torso: 14, sh: 8, hip: 5, headW: 9, headH: 9, armW: 4},
    anao: {leg: 8, torso: 11, sh: 7, hip: 5, headW: 9, headH: 8, armW: 3, legW: 4},
    fada: {leg: 14, torso: 12, sh: 5, hip: 4, headW: 8, headH: 8, armW: 2},
    draconico: {leg: 14, torso: 13, sh: 7, hip: 4, headW: 8, headH: 9, armW: 3},
    fera: {leg: 13, torso: 12, sh: 6, hip: 4, headW: 8, headH: 8, armW: 3},
};
function body(race, extra) {
    const o = {};
    for (const k in BODY[race]) o[k] = BODY[race][k];
    for (const k in extra) o[k] = extra[k];
    return base(o);
}

const SHEETS = [];
function add(name, spec, fn) { SHEETS.push({name: name, spec: spec, fn: fn || human}); }

// ---- jogador (uma folha por raça / profissão)
add("barbaro", body("barbaro", {
    skin: "b88262", hair: "3a261a", hairStyle: "braid", beard: "short",
    top: "bare", shirt: "b88262", tattoo: "3d6fae", mantle: "6e5a44",
    pants: "4a3626", loin: "5e4630", boots: "3e3026", belt: "2e2018",
    glove: "5a4430",
}));
add("fera", body("fera", {
    skin: "a07a58", hair: "6a4a2c", hairStyle: "short", ears: "beast", tail: "beast",
    top: "leather", shirt: "5a4232", strap: "3a2a1e", sleeve: "skin",
    pants: "3e3428", boots: "2e261e", belt: "2a1e16", snout: true,
}));
add("fada", body("fada", {
    skin: "e2ccb4", hair: "d8d0b0", hairStyle: "long", ears: "elf",
    top: "tunic", shirt: "4a6248", skirt: 4, cape: "34483a", sleeve: "3e5440",
    pants: "3a3a30", boots: "4a3a2a", belt: "6a5232", eye: "3a6a44",
}));
add("anao", body("anao", {
    skin: "c8907a", hair: "8a4422", hairStyle: "short", beard: "braided",
    top: "chain", shirt: "807c78", pauldron: "6a5a48", helm: "dwarf", helmCol: "8a8680",
    pants: "4a3a2c", boots: "3a2c22", belt: "4a3020", glove: "5a4634",
}));
add("draconico", body("draconico", {
    skin: "5e7a66", scales: true, horns: "dragon", hornCol: "d8ccae", tail: "dragon",
    hairStyle: "bald", top: "leather", shirt: "4a3a30", pauldron: "6e6a64", sleeve: "skin",
    pants: "3a3030", boots: "2c2624", belt: "6a4a2a", eye: "e0a020",
}));
add("humano", body("humano", {
    skin: "d0a07c", hair: "3c2c20", hairStyle: "short",
    top: "tunic", shirt: "6a5640", skirt: 3, sleeve: "5e4c38",
    pants: "4a4034", boots: "3a2e24", belt: "2e2218",
}));
add("humano_guerreiro", body("humano", {
    skin: "d0a07c", hair: "3c2c20", hairStyle: "short", helm: "nasal", helmCol: "8c8a88",
    top: "chain", shirt: "8a8682", tabard: "2c3e5e", emblem: "c8a850", cape: "243450",
    pants: "3e3a34", boots: "2e2a26", belt: "2a2018", glove: "4a3a2c", pauldron: "7a7874",
}));
add("humano_mago", body("humano", {
    skin: "d0a07c", hair: "3c2c20", hairStyle: "short", helm: "hood", helmCol: "3a2a52", hoodPoint: true,
    top: "robe", shirt: "40305a", trim: "a88a48", pants: "2e2a34", boots: "2a2228",
}));
add("humano_clerigo", body("humano", {
    skin: "d0a07c", hair: "5a4632", hairStyle: "short",
    top: "robe", shirt: "d8d0bc", trim: "b8963c", tabard: "a83a2c", cape: "c8c0a8",
    pants: "4a4034", boots: "4a3a2a", belt: "6a4a2a",
}));

// ---- moradores da cidade (2 roupas por raça; a roupa é escolhida pelo nome do NPC)
add("npc_humano_0", body("humano", {
    skin: "c8946e", hair: "5a3c22", hairStyle: "short", beard: "short",
    top: "tunic", shirt: "6a4a3a", skirt: 3, pants: "4a4232", boots: "3a2e22", belt: "2e2218", sleeve: "5a3e30",
}));
add("npc_humano_1", body("humano", {
    skin: "dcae8c", hair: "8a6a3a", hairStyle: "long",
    top: "robe", shirt: "5a5a3e", trim: "8a7a4a", pants: "3a3a30", boots: "3a2e24",
}));
add("npc_barbaro_0", body("barbaro", {
    skin: "b07a58", hair: "6a3a1e", hairStyle: "braid", beard: "long",
    top: "bare", shirt: "b07a58", tattoo: "3d6fae", mantle: "54483a",
    pants: "4a3626", loin: "5e4630", boots: "3e3026", belt: "2e2018",
}));
add("npc_barbaro_1", body("barbaro", {
    skin: "c08a64", hair: "2a2018", hairStyle: "topknot",
    top: "fur", shirt: "5a4a38", sleeve: "skin", pants: "3e3226", boots: "3e3026", belt: "2e2018",
}));
add("npc_fera_0", body("fera", {
    skin: "8a6a4a", hair: "4a3a2a", ears: "beast", tail: "beast", snout: true,
    top: "leather", shirt: "4a3a2e", sleeve: "skin", pants: "3a3226", boots: "2e261e", belt: "2a1e16",
}));
add("npc_fera_1", body("fera", {
    skin: "b8986e", hair: "d8c8a8", ears: "beast", tail: "beast", snout: true,
    top: "tunic", shirt: "6a5a3a", skirt: 3, sleeve: "skin", pants: "4a4232", boots: "3a2e22", belt: "3a2a1a",
}));
add("npc_fada_0", body("fada", {
    skin: "e8d4bc", hair: "c8b880", hairStyle: "long", ears: "elf",
    top: "tunic", shirt: "3e5a4e", skirt: 4, sleeve: "3a5246", pants: "3a3a30", boots: "4a3a2a", belt: "6a5232",
}));
add("npc_fada_1", body("fada", {
    skin: "dcc4a8", hair: "3a3040", hairStyle: "long", ears: "elf",
    top: "robe", shirt: "2e4a54", trim: "a8b0a0", pants: "2e3434", boots: "3a3230",
}));
add("npc_anao_0", body("anao", {
    skin: "c08870", hair: "4a3a30", beard: "braided", hairStyle: "bald",
    top: "leather", shirt: "6a4a30", strap: "3a2a1e", sleeve: "skin", pants: "4a3a2c", boots: "3a2c22", belt: "4a3020",
}));
add("npc_anao_1", body("anao", {
    skin: "d09a80", hair: "a85a2a", beard: "long", hairStyle: "short",
    top: "chain", shirt: "7a7672", pants: "4a3a2c", boots: "3a2c22", belt: "4a3020",
}));
add("npc_draconico_0", body("draconico", {
    skin: "6a6a5a", scales: true, horns: "dragon", tail: "dragon", hairStyle: "bald",
    top: "robe", shirt: "5a2a28", trim: "a88a48", pants: "3a3030", boots: "2c2624", eye: "e0a020",
}));
add("npc_draconico_1", body("draconico", {
    skin: "4e6a7a", scales: true, horns: "dragon", tail: "dragon", hairStyle: "bald",
    top: "leather", shirt: "3a3a40", sleeve: "skin", pants: "2e2e34", boots: "2a2626", belt: "5a4a3a", eye: "e0a020",
}));
add("npc_guarda", body("humano", {
    skin: "c8946e", hair: "3a2a1e", hairStyle: "short", beard: "short", helm: "nasal", helmCol: "8a8886",
    top: "chain", shirt: "8a8682", tabard: "6a2a24", emblem: "c8a850",
    pants: "3e3a34", boots: "2e2a26", belt: "2a2018", glove: "4a3a2c",
}));

// ---- monstros
add("rastejante", {W: 40, H: 32, shell: "3e4a30", belly: "8a8a5a", legs: "2e3424"}, crawler);
add("arqueiro", body("humano", {
    skeleton: true, skin: "cfc6aa", helm: "hood", helmCol: "3e3a32", hoodPoint: true,
    top: "rags", shirt: "3e3a32", pants: "3e3a32", boots: "3e3a32", barefoot: true,
}));
add("brutamontes", base({
    W: 48, H: 60, leg: 15, torso: 18, sh: 12, hip: 8, headW: 12, headH: 10, armW: 5, legW: 6,
    skin: "7a5a46", hair: "2a2018", hairStyle: "topknot", tusks: true, belly: true,
    top: "bare", shirt: "7a5a46", pants: "4a3a2a", loin: "5a4430", boots: "3a2e24", barefoot: true,
    belt: "3a2a1a", eye: "c83020",
}));
add("guardiao", base({
    W: 72, H: 88, leg: 24, torso: 26, sh: 17, hip: 11, headW: 14, headH: 13, armW: 7, legW: 9,
    skin: "4a3a4a", helm: "great", helmCol: "3a3040", glowEye: "e04030", horns: "demon", hornCol: "b8ac94",
    top: "plate", shirt: "3c3246", pauldron: "4c4258", cape: "5a1e22", capeTorn: true,
    pants: "2e2834", boots: "2a2430", belt: "6a5030", glove: "3a3040",
}));
add("cacador", body("humano", {
    skin: "c8946e", helm: "mask", helmCol: "3a3434",
    top: "chain", shirt: "6e6c6a", tabard: "2e2a2a", cape: "7a1e1e", pauldron: "5a5856",
    pants: "2e2c2a", boots: "242220", belt: "4a2a1e", glove: "2e2a28",
}));

// ------------------------------------------------------------------ montagem

const DIRS = ["down", "up", "side"];
function buildSheet(sh) {
    const W = sh.spec.W, H = sh.spec.H;
    const buf = new Uint8Array(W * 3 * H * 3 * 4);
    for (let r = 0; r < 3; r++)
        for (let f = 0; f < 3; f++) {
            const cv = new Cv(W, H);
            sh.fn(cv, sh.spec, DIRS[r], f);
            const img = cv.render();
            for (let y = 0; y < H; y++)
                for (let x = 0; x < W; x++) {
                    const si = (y * W + x) * 4;
                    const di = ((r * H + y) * W * 3 + f * W + x) * 4;
                    buf[di] = img[si]; buf[di + 1] = img[si + 1]; buf[di + 2] = img[si + 2]; buf[di + 3] = img[si + 3];
                }
        }
    return buf;
}

function save(path, w, h, buf) {
    if (command.NewFile({width: w, height: h, "color-mode": "rgb", "background": "transparent"}) === 0) {
        console.log("erro: não consegui criar " + path);
        return;
    }
    app.activeImage.putImageData(buf);
    app.activeSprite.saveAs(path, true);
}

const built = [];
for (const sh of SHEETS) {
    const buf = buildSheet(sh);
    save(OUT + "/" + sh.name + ".png", sh.spec.W * 3, sh.spec.H * 3, buf);
    built.push({sh: sh, buf: buf});
    console.log("sprite: " + sh.name);
}

// pré-visualização: todas as folhas lado a lado, ampliadas 2x, em fundo de pedra
const S = 2, PADX = 8;
let pw = PADX, ph = 0, rowW = 0, rowH = 0;
const places = [];
const MAXW = 1400;
for (const b of built) {
    const w = b.sh.spec.W * 3 * S, h = b.sh.spec.H * 3 * S;
    if (rowW + w + PADX > MAXW) { ph += rowH + PADX; rowW = 0; rowH = 0; }
    places.push({b: b, x: PADX + rowW, y: PADX + ph});
    rowW += w + PADX; rowH = Math.max(rowH, h);
    pw = Math.max(pw, rowW + PADX);
}
ph += rowH + PADX * 2;
const prev = new Uint8Array(pw * ph * 4);
for (let i = 0; i < pw * ph; i++) { prev[i * 4] = 40; prev[i * 4 + 1] = 36; prev[i * 4 + 2] = 40; prev[i * 4 + 3] = 255; }
for (const pl of places) {
    const sw = pl.b.sh.spec.W * 3, shh = pl.b.sh.spec.H * 3;
    for (let y = 0; y < shh * S; y++)
        for (let x = 0; x < sw * S; x++) {
            const si = (Math.floor(y / S) * sw + Math.floor(x / S)) * 4;
            if (pl.b.buf[si + 3] === 0) continue;
            const di = ((pl.y + y) * pw + pl.x + x) * 4;
            prev[di] = pl.b.buf[si]; prev[di + 1] = pl.b.buf[si + 1]; prev[di + 2] = pl.b.buf[si + 2]; prev[di + 3] = 255;
        }
}
storage.load("preview");
save(String(storage.get("preview") || (OUT + "/../art/preview.png")).replace(/\\/g, "/"), pw, ph, prev);
console.log("pronto: " + built.length + " folhas");
