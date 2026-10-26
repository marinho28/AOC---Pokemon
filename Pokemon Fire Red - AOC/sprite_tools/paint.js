// Mini-engine de pixel art: máscaras (polígono, elipse, cápsula), pintura por camadas com contorno automático
// e sombreamento restrito às cores-base (para o sombreado nunca vazar para fora da forma).
const { encodePng } = require('./png');

class Mask {
    constructor(w, h) { this.w = w; this.h = h; this.d = new Uint8Array(w * h); }
    set(x, y) { if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.d[y * this.w + x] = 1; }
    get(x, y) { return x >= 0 && y >= 0 && x < this.w && y < this.h && this.d[y * this.w + x] === 1; }
    union(o) { for (let i = 0; i < this.d.length; i++) if (o.d[i]) this.d[i] = 1; return this; }
    subtract(o) { for (let i = 0; i < this.d.length; i++) if (o.d[i]) this.d[i] = 0; return this; }
}

class Canvas {
    constructor(w, h, palette) {
        this.w = w; this.h = h; this.pal = palette;
        this.px = new Int16Array(w * h).fill(-1); // índice de cor, -1 = transparente
    }
    mask() { return new Mask(this.w, this.h); }

    // ---------- formas ----------
    poly(pts) {
        const m = this.mask();
        for (let y = 0; y < this.h; y++) {
            const yc = y + 0.5, xs = [];
            for (let i = 0; i < pts.length; i++) {
                const [x1, y1] = pts[i], [x2, y2] = pts[(i + 1) % pts.length];
                if ((y1 <= yc && y2 > yc) || (y2 <= yc && y1 > yc)) xs.push(x1 + (yc - y1) * (x2 - x1) / (y2 - y1));
            }
            xs.sort((a, b) => a - b);
            for (let k = 0; k + 1 < xs.length; k += 2) {
                for (let x = Math.ceil(xs[k] - 0.5); x <= Math.floor(xs[k + 1] - 0.5); x++) m.set(x, y);
            }
        }
        return m;
    }
    ellipse(cx, cy, rx, ry) {
        const m = this.mask();
        for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) {
            const dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
            if (dx * dx + dy * dy <= 1) m.set(x, y);
        }
        return m;
    }
    rect(x0, y0, x1, y1) { const m = this.mask(); for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) m.set(x, y); return m; }
    // cápsula afunilada (membros)
    cap(x1, y1, x2, y2, r1, r2) {
        const m = this.mask();
        const vx = x2 - x1, vy = y2 - y1, L2 = vx * vx + vy * vy;
        for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) {
            const px = x + 0.5, py = y + 0.5;
            let t = L2 ? ((px - x1) * vx + (py - y1) * vy) / L2 : 0;
            t = Math.max(0, Math.min(1, t));
            const cx = x1 + vx * t, cy = y1 + vy * t, r = r1 + (r2 - r1) * t;
            if ((px - cx) ** 2 + (py - cy) ** 2 <= r * r) m.set(x, y);
        }
        return m;
    }
    line(x1, y1, x2, y2) {
        const m = this.mask();
        let x = Math.round(x1), y = Math.round(y1);
        const X2 = Math.round(x2), Y2 = Math.round(y2);
        const dx = Math.abs(X2 - x), dy = Math.abs(Y2 - y), sx = x < X2 ? 1 : -1, sy = y < Y2 ? 1 : -1;
        let err = dx - dy;
        for (;;) {
            m.set(x, y);
            if (x === X2 && y === Y2) break;
            const e2 = 2 * err;
            if (e2 > -dy) { err -= dy; x += sx; }
            if (e2 < dx) { err += dx; y += sy; }
        }
        return m;
    }
    dots(list) { const m = this.mask(); list.forEach(([x, y]) => m.set(x, y)); return m; }

    // ---------- pintura ----------
    // preenche a máscara com a cor `c`; outline = índice de cor do contorno (desenhado 1px ao redor, por baixo do preenchimento)
    fill(mask, c, outline) {
        if (outline !== undefined) {
            for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) {
                if (mask.get(x, y)) continue;
                if (mask.get(x - 1, y) || mask.get(x + 1, y) || mask.get(x, y - 1) || mask.get(x, y + 1)) this.px[y * this.w + x] = outline;
            }
        }
        for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) if (mask.get(x, y)) this.px[y * this.w + x] = c;
    }
    // pinta somente onde a cor atual é uma das `only` (sombreamento seguro)
    shade(mask, c, only) {
        const set = new Set(Array.isArray(only) ? only : [only]);
        for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) {
            if (mask.get(x, y) && set.has(this.px[y * this.w + x])) this.px[y * this.w + x] = c;
        }
    }
    put(x, y, c) { if (x >= 0 && y >= 0 && x < this.w && y < this.h) this.px[y * this.w + x] = c; }
    get(x, y) { return (x >= 0 && y >= 0 && x < this.w && y < this.h) ? this.px[y * this.w + x] : -1; }

    // contorno externo final (qualquer pixel transparente encostado na silhueta)
    outerOutline(c) {
        const add = [];
        for (let y = 0; y < this.h; y++) for (let x = 0; x < this.w; x++) {
            if (this.get(x, y) !== -1) continue;
            if (this.get(x - 1, y) !== -1 || this.get(x + 1, y) !== -1 || this.get(x, y - 1) !== -1 || this.get(x, y + 1) !== -1) add.push([x, y]);
        }
        add.forEach(([x, y]) => this.put(x, y, c));
    }

    toImage() {
        const data = Buffer.alloc(this.w * this.h * 4);
        for (let i = 0; i < this.px.length; i++) {
            const c = this.px[i];
            if (c < 0) continue;
            const p = this.pal[c];
            data[i * 4] = p[0]; data[i * 4 + 1] = p[1]; data[i * 4 + 2] = p[2]; data[i * 4 + 3] = p[3] === undefined ? 255 : p[3];
        }
        return { w: this.w, h: this.h, data };
    }
}

module.exports = { Canvas, Mask };
