// Utilitários PNG sem dependências: decodificador COMPLETO (com filtros de linha) e codificador.
const fs = require('fs');
const zlib = require('zlib');

const crcTable = [];
for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    crcTable[n] = c >>> 0;
}
function crc32(buf) {
    let c = 0xFFFFFFFF;
    for (let i = 0; i < buf.length; i++) c = (crcTable[(c ^ buf[i]) & 0xFF] ^ (c >>> 8)) >>> 0;
    return (c ^ 0xFFFFFFFF) >>> 0;
}

function encodePng(w, h, rgba) {
    const sig = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
    const ihdr = Buffer.alloc(13);
    ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4);
    ihdr[8] = 8; ihdr[9] = 6;
    const chunk = (type, data) => {
        const b = Buffer.alloc(12 + data.length);
        b.writeUInt32BE(data.length, 0);
        b.write(type, 4, 4, 'ascii');
        data.copy(b, 8);
        b.writeUInt32BE(crc32(b.subarray(4, 8 + data.length)), 8 + data.length);
        return b;
    };
    const stride = 1 + w * 4;
    const raw = Buffer.alloc(h * stride);
    for (let y = 0; y < h; y++) {
        raw[y * stride] = 0;
        rgba.copy(raw, y * stride + 1, y * w * 4, (y + 1) * w * 4);
    }
    return Buffer.concat([sig, chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

function paeth(a, b, c) {
    const p = a + b - c;
    const pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
    if (pa <= pb && pa <= pc) return a;
    return pb <= pc ? b : c;
}

// Decodifica PNG (8 bits; tipos 0,2,3,4,6; sem interlace) -> { w, h, data(RGBA) }
function decodePng(file) {
    const d = fs.readFileSync(file);
    let off = 8, w = 0, h = 0, depth = 8, ctype = 6, interlace = 0;
    const idat = [];
    let plte = null, trns = null;
    while (off < d.length) {
        const len = d.readUInt32BE(off);
        const type = d.toString('ascii', off + 4, off + 8);
        const body = d.subarray(off + 8, off + 8 + len);
        if (type === 'IHDR') {
            w = body.readUInt32BE(0); h = body.readUInt32BE(4);
            depth = body[8]; ctype = body[9]; interlace = body[12];
        } else if (type === 'PLTE') plte = body;
        else if (type === 'tRNS') trns = body;
        else if (type === 'IDAT') idat.push(body);
        off += 12 + len;
    }
    if (depth !== 8 || interlace !== 0) throw new Error('PNG nao suportado: depth=' + depth + ' interlace=' + interlace);
    const bpp = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 }[ctype];
    const raw = zlib.inflateSync(Buffer.concat(idat));
    const stride = w * bpp;
    const px = Buffer.alloc(h * stride);
    for (let y = 0; y < h; y++) {
        const f = raw[y * (stride + 1)];
        const src = y * (stride + 1) + 1;
        for (let x = 0; x < stride; x++) {
            const cur = raw[src + x];
            const a = x >= bpp ? px[y * stride + x - bpp] : 0;
            const b = y > 0 ? px[(y - 1) * stride + x] : 0;
            const c = (x >= bpp && y > 0) ? px[(y - 1) * stride + x - bpp] : 0;
            let v;
            switch (f) {
                case 0: v = cur; break;
                case 1: v = cur + a; break;
                case 2: v = cur + b; break;
                case 3: v = cur + ((a + b) >> 1); break;
                case 4: v = cur + paeth(a, b, c); break;
                default: throw new Error('filtro invalido ' + f);
            }
            px[y * stride + x] = v & 255;
        }
    }
    const out = Buffer.alloc(w * h * 4);
    for (let i = 0; i < w * h; i++) {
        let r, g, b, a = 255;
        if (ctype === 6) { r = px[i * 4]; g = px[i * 4 + 1]; b = px[i * 4 + 2]; a = px[i * 4 + 3]; }
        else if (ctype === 2) { r = px[i * 3]; g = px[i * 3 + 1]; b = px[i * 3 + 2]; }
        else if (ctype === 0) { r = g = b = px[i]; }
        else if (ctype === 4) { r = g = b = px[i * 2]; a = px[i * 2 + 1]; }
        else { const p = px[i]; r = plte[p * 3]; g = plte[p * 3 + 1]; b = plte[p * 3 + 2]; if (trns && p < trns.length) a = trns[p]; }
        out[i * 4] = r; out[i * 4 + 1] = g; out[i * 4 + 2] = b; out[i * 4 + 3] = a;
    }
    return { w, h, data: out };
}

// Ampliação nearest-neighbor por fator inteiro
function upscale(img, k) {
    const out = Buffer.alloc(img.w * k * img.h * k * 4);
    for (let y = 0; y < img.h * k; y++) {
        for (let x = 0; x < img.w * k; x++) {
            const s = (Math.floor(y / k) * img.w + Math.floor(x / k)) * 4;
            const d = (y * img.w * k + x) * 4;
            out[d] = img.data[s]; out[d + 1] = img.data[s + 1]; out[d + 2] = img.data[s + 2]; out[d + 3] = img.data[s + 3];
        }
    }
    return { w: img.w * k, h: img.h * k, data: out };
}

// Compõe a imagem sobre um fundo sólido (para pré-visualizar transparência)
function flatten(img, bg) {
    const out = Buffer.alloc(img.data.length);
    for (let i = 0; i < img.w * img.h; i++) {
        const a = img.data[i * 4 + 3] / 255;
        for (let c = 0; c < 3; c++) out[i * 4 + c] = Math.round(img.data[i * 4 + c] * a + bg[c] * (1 - a));
        out[i * 4 + 3] = 255;
    }
    return { w: img.w, h: img.h, data: out };
}

function save(file, img) { fs.writeFileSync(file, encodePng(img.w, img.h, img.data)); }

module.exports = { decodePng, encodePng, upscale, flatten, save };
