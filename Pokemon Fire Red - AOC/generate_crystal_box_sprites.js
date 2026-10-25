const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

// ==========================================
// PNG ENCODER
// ==========================================
const crcTable = [];
for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) {
        c = ((c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1));
    }
    crcTable[n] = c >>> 0;
}
function crc32(buf) {
    let c = 0xFFFFFFFF;
    for (let i = 0; i < buf.length; i++) {
        c = (crcTable[(c ^ buf[i]) & 0xFF] ^ (c >>> 8)) >>> 0;
    }
    return (c ^ 0xFFFFFFFF) >>> 0;
}

function createPng(width, height, rgbaBuffer) {
    const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

    const ihdr = Buffer.alloc(13);
    ihdr.writeUInt32BE(width, 0);
    ihdr.writeUInt32BE(height, 4);
    ihdr[8] = 8;
    ihdr[9] = 6;
    ihdr[10] = 0;
    ihdr[11] = 0;
    ihdr[12] = 0;

    function makeChunk(type, data) {
        const len = data.length;
        const buf = Buffer.alloc(12 + len);
        buf.writeUInt32BE(len, 0);
        buf.write(type, 4, 4, 'ascii');
        data.copy(buf, 8);
        const crc = crc32(buf.subarray(4, 8 + len));
        buf.writeUInt32BE(crc, 8 + len);
        return buf;
    }

    const ihdrChunk = makeChunk('IHDR', ihdr);
    const rowSize = 1 + width * 4;
    const rawData = Buffer.alloc(height * rowSize);
    for (let y = 0; y < height; y++) {
        rawData[y * rowSize] = 0;
        rgbaBuffer.copy(rawData, y * rowSize + 1, y * width * 4, (y + 1) * width * 4);
    }
    const compressed = zlib.deflateSync(rawData, { level: 9 });
    const idatChunk = makeChunk('IDAT', compressed);
    const iendChunk = makeChunk('IEND', Buffer.alloc(0));

    return Buffer.concat([signature, ihdrChunk, idatChunk, iendChunk]);
}

// ==========================================
// PIXEL CANVAS
// ==========================================
class PixelCanvas {
    constructor(w, h) {
        this.w = w;
        this.h = h;
        this.buf = Buffer.alloc(w * h * 4);
    }

    setPixel(x, y, r, g, b, a = 255) {
        x = Math.round(x);
        y = Math.round(y);
        if (x < 0 || x >= this.w || y < 0 || y >= this.h || a <= 0) return;
        const idx = (y * this.w + x) * 4;
        const inA = (a > 255 ? 255 : a) / 255;
        const curA = this.buf[idx + 3] / 255;
        const outA = inA + curA * (1 - inA);
        if (outA <= 0) return;

        const curR = this.buf[idx + 0];
        const curG = this.buf[idx + 1];
        const curB = this.buf[idx + 2];

        this.buf[idx + 0] = Math.round((r * inA + curR * curA * (1 - inA)) / outA);
        this.buf[idx + 1] = Math.round((g * inA + curG * curA * (1 - inA)) / outA);
        this.buf[idx + 2] = Math.round((b * inA + curB * curA * (1 - inA)) / outA);
        this.buf[idx + 3] = Math.round(outA * 255);
    }

    fillRect(x, y, w, h, r, g, b, a = 255) {
        for (let py = y; py < y + h; py++) {
            for (let px = x; px < x + w; px++) {
                this.setPixel(px, py, r, g, b, a);
            }
        }
    }

    drawCircle(cx, cy, radius, r, g, b, a = 255) {
        for (let y = Math.floor(cy - radius - 1); y <= Math.ceil(cy + radius + 1); y++) {
            for (let x = Math.floor(cx - radius - 1); x <= Math.ceil(cx + radius + 1); x++) {
                const dist = Math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
                if (dist <= radius) {
                    let fa = a;
                    if (dist > radius - 1.0) fa *= Math.max(0, radius - dist);
                    this.setPixel(x, y, r, g, b, Math.round(fa));
                }
            }
        }
    }

    drawLine(x0, y0, x1, y1, r, g, b, a = 255) {
        const dx = Math.abs(x1 - x0);
        const dy = Math.abs(y1 - y0);
        const sx = (x0 < x1) ? 1 : -1;
        const sy = (y0 < y1) ? 1 : -1;
        let err = dx - dy;
        let cx = x0, cy = y0;
        while (true) {
            this.setPixel(cx, cy, r, g, b, a);
            if (cx === x1 && cy === y1) break;
            const e2 = 2 * err;
            if (e2 > -dy) { err -= dy; cx += sx; }
            if (e2 < dx) { err += dx; cy += sy; }
        }
    }

    toPng() {
        return createPng(this.w, this.h, this.buf);
    }
}

// ==========================================
// PALETA DE CORES (Estilo Magitek / GBA Fire Red)
// ==========================================
const PAL = {
    // Carcaça Metálica de Aço/Obsidiana
    METAL_DARKEST: [18, 22, 32],
    METAL_DARK:    [30, 38, 54],
    METAL_MID:     [48, 62, 88],
    METAL_LIGHT:   [76, 96, 132],
    METAL_HILIGHT: [120, 145, 185],

    // Bordas e Cantoneiras de Ouro/Latão Arcano
    GOLD_DARK:    [110, 75, 15],
    GOLD_MID:     [195, 145, 30],
    GOLD_LIGHT:   [245, 195, 55],
    GOLD_HILIGHT: [255, 240, 150],

    // Cristal Energético de Captura (Cyan / Prisma Celeste)
    CRYSTAL_DEEP:   [0, 65, 105],
    CRYSTAL_DARK:   [0, 125, 180],
    CRYSTAL_MID:    [15, 185, 230],
    CRYSTAL_LIGHT:  [75, 235, 255],
    CRYSTAL_WHITE:  [225, 255, 255],

    // Runas / Linhas de Circuito Energético
    RUNE_GLOW:   [40, 220, 255],
    RUNE_PULSE:  [120, 245, 255],

    // Sombra no chão
    SHADOW: [10, 14, 20, 120]
};

// ==========================================
// DESENHO DO CRISTAL CENTRAL FACETADO
// ==========================================
function drawFacetedCrystal(canvas, cx, cy, size, glowIntensity = 1.0) {
    // 1. Halo / Brilho Radial Externo
    const glowR = size * 2.2;
    for (let r = glowR; r >= size * 0.8; r -= 1.0) {
        const factor = 1.0 - (r - size * 0.8) / (glowR - size * 0.8);
        const a = Math.round(glowIntensity * 110 * factor * factor);
        canvas.drawCircle(cx, cy, r, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2], a);
    }

    // 2. Facetas do Diamante Octogonal / Losango
    const s = size;
    const hs = s * 0.55;

    // Preenchimento de base do cristal
    for (let dy = -s; dy <= s; dy++) {
        for (let dx = -hs; dx <= hs; dx++) {
            const normX = Math.abs(dx) / hs;
            const normY = Math.abs(dy) / s;
            if (normX + normY <= 1.05) {
                // Shading por faceta (luz vem do topo-esquerdo)
                let c = PAL.CRYSTAL_MID;
                if (dy < 0 && dx < 0) c = PAL.CRYSTAL_LIGHT;
                else if (dy < 0 && dx >= 0) c = PAL.CRYSTAL_MID;
                else if (dy >= 0 && dx < 0) c = PAL.CRYSTAL_DARK;
                else c = PAL.CRYSTAL_DEEP;

                canvas.setPixel(cx + dx, cy + dy, c[0], c[1], c[2], 255);
            }
        }
    }

    // Aresta central vertical reflexiva
    for (let dy = -s + 1; dy <= s - 1; dy++) {
        canvas.setPixel(cx, cy + dy, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2], 220);
    }

    // Núcleo branco puro de energia incandescente
    canvas.setPixel(cx, cy - 1, PAL.CRYSTAL_WHITE[0], PAL.CRYSTAL_WHITE[1], PAL.CRYSTAL_WHITE[2], 255);
    canvas.setPixel(cx, cy, PAL.CRYSTAL_WHITE[0], PAL.CRYSTAL_WHITE[1], PAL.CRYSTAL_WHITE[2], 255);
    canvas.setPixel(cx - 1, cy, PAL.CRYSTAL_WHITE[0], PAL.CRYSTAL_WHITE[1], PAL.CRYSTAL_WHITE[2], 230);
    canvas.setPixel(cx + 1, cy, PAL.CRYSTAL_WHITE[0], PAL.CRYSTAL_WHITE[1], PAL.CRYSTAL_WHITE[2], 200);

    // Borda escura de contenção metálica do berço do cristal
    for (let a = 0; a < 6.28; a += 0.2) {
        const bx = Math.round(cx + Math.cos(a) * (s * 0.95));
        const by = Math.round(cy + Math.sin(a) * (s * 1.1));
        canvas.setPixel(bx, by, PAL.GOLD_DARK[0], PAL.GOLD_DARK[1], PAL.GOLD_DARK[2], 180);
    }
}

// ==========================================
// DESENHO DA CAIXA BÁSICA (Cubo Isométrico Chanfrado)
// ==========================================
function drawBaseBox(canvas, bx, by, tiltAngle = 0, isOpen = false) {
    // Sombra projetada no solo
    for (let sy = by + 22; sy <= by + 27; sy++) {
        const sw = 18 - Math.abs(sy - (by + 24)) * 3;
        for (let sx = bx - sw; sx <= bx + sw; sx++) {
            canvas.setPixel(sx, sy, PAL.SHADOW[0], PAL.SHADOW[1], PAL.SHADOW[2], PAL.SHADOW[3]);
        }
    }

    const cosA = Math.cos(tiltAngle);
    const sinA = Math.sin(tiltAngle);

    function mapPoint(px, py) {
        const dx = px - bx;
        const dy = py - by;
        return {
            x: Math.round(bx + dx * cosA - dy * sinA),
            y: Math.round(by + dx * sinA + dy * cosA)
        };
    }

    // Dimensões do Cubo: Largura 32px, Altura Frontal 22px, Profundidade Topo 10px
    const halfW = 15;
    const bodyH = isOpen ? 12 : 20;
    const baseTopY = isOpen ? by + 2 : by - 6;

    // 1. Corpo Frontal Principal (Placa de Metal)
    for (let py = 0; py <= bodyH; py++) {
        for (let px = -halfW; px <= halfW; px++) {
            const pt = mapPoint(bx + px, baseTopY + py);
            // Chanfro nos 4 cantos
            if ((Math.abs(px) === halfW && (py === 0 || py === bodyH))) continue;

            // Gradiente metálico horizontal e vertical
            const xf = (px + halfW) / (halfW * 2);
            const yf = py / bodyH;
            let c = PAL.METAL_DARK;
            if (xf < 0.2) c = PAL.METAL_MID;
            else if (xf > 0.8) c = PAL.METAL_DARKEST;
            else if (yf < 0.25) c = PAL.METAL_MID;

            canvas.setPixel(pt.x, pt.y, c[0], c[1], c[2], 255);
        }
    }

    // 2. Topo da Tampa (quando fechada)
    if (!isOpen) {
        for (let ty = -8; ty <= 0; ty++) {
            const rowW = halfW - Math.round(Math.abs(ty) * 0.45);
            for (let tx = -rowW; tx <= rowW; tx++) {
                const pt = mapPoint(bx + tx, baseTopY + ty);
                let c = PAL.METAL_LIGHT;
                if (tx < -rowW * 0.3) c = PAL.METAL_HILIGHT;
                else if (tx > rowW * 0.4) c = PAL.METAL_MID;
                canvas.setPixel(pt.x, pt.y, c[0], c[1], c[2], 255);
            }
        }
    } else {
        // Tampa Aberta Inclinada para Trás / Cima
        const lidH = 14;
        for (let ly = 0; ly < lidH; ly++) {
            const lw = halfW - Math.round(ly * 0.25);
            for (let lx = -lw; lx <= lw; lx++) {
                const pt = mapPoint(bx + lx, baseTopY - 14 + ly);
                let c = PAL.METAL_LIGHT;
                if (ly < 3) c = PAL.METAL_HILIGHT;
                else if (lx > lw * 0.4) c = PAL.METAL_MID;
                canvas.setPixel(pt.x, pt.y, c[0], c[1], c[2], 240);
            }
        }
        // Dobradiças de latão visíveis
        const h1 = mapPoint(bx - 10, baseTopY);
        const h2 = mapPoint(bx + 10, baseTopY);
        canvas.setPixel(h1.x, h1.y, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);
        canvas.setPixel(h2.x, h2.y, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);
    }

    // 3. Cantoneiras de Ouro e Rebites Arcanos (4 cantos da face frontal)
    const corners = [
        { x: -halfW + 2, y: baseTopY + 2 },
        { x: halfW - 2,  y: baseTopY + 2 },
        { x: -halfW + 2, y: baseTopY + bodyH - 2 },
        { x: halfW - 2,  y: baseTopY + bodyH - 2 }
    ];

    corners.forEach((cn, idx) => {
        const pt = mapPoint(bx + cn.x, cn.y);
        canvas.setPixel(pt.x, pt.y, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);
        canvas.setPixel(pt.x + 1, pt.y, PAL.GOLD_MID[0], PAL.GOLD_MID[1], PAL.GOLD_MID[2], 255);
        canvas.setPixel(pt.x, pt.y + 1, PAL.GOLD_DARK[0], PAL.GOLD_DARK[1], PAL.GOLD_DARK[2], 255);

        // Rebite brilhante no centro da cantoneira
        canvas.setPixel(pt.x, pt.y, PAL.GOLD_HILIGHT[0], PAL.GOLD_HILIGHT[1], PAL.GOLD_HILIGHT[2], 255);
    });

    // 4. Linhas de Circuito Rúnico conectando os cantos ao centro
    const centerPt = mapPoint(bx, baseTopY + Math.floor(bodyH * 0.5));
    corners.forEach(cn => {
        const pt = mapPoint(bx + cn.x, cn.y);
        const midX = Math.round((pt.x + centerPt.x) * 0.5);
        const midY = Math.round((pt.y + centerPt.y) * 0.5);
        canvas.setPixel(midX, midY, PAL.RUNE_GLOW[0], PAL.RUNE_GLOW[1], PAL.RUNE_GLOW[2], 190);
    });

    // 5. Friso / Costura Horizontal Central (Onde a caixa se abre)
    if (!isOpen) {
        for (let px = -halfW + 2; px <= halfW - 2; px++) {
            if (Math.abs(px) < 6) continue; // Pula o berço do cristal
            const pt = mapPoint(bx + px, baseTopY + Math.floor(bodyH * 0.5));
            canvas.setPixel(pt.x, pt.y, PAL.GOLD_MID[0], PAL.GOLD_MID[1], PAL.GOLD_MID[2], 255);
            canvas.setPixel(pt.x, pt.y + 1, PAL.METAL_DARKEST[0], PAL.METAL_DARKEST[1], PAL.METAL_DARKEST[2], 230);
        }
    }

    // 6. Cristal de Energia no Centro
    const crystalSize = isOpen ? 7 : 6;
    drawFacetedCrystal(canvas, centerPt.x, centerPt.y, crystalSize, isOpen ? 1.4 : 1.0);

    return centerPt;
}

// ==========================================
// GERAÇÃO DOS SPRITES ESPECÍFICOS
// ==========================================

// 1. ESTADO: FECHADA / REPOUSO (Idle / Normal)
function generateBoxClosed() {
    const c = new PixelCanvas(64, 64);
    drawBaseBox(c, 32, 36, 0, false);
    return c;
}

// 2. ESTADO: ABERTA / EMITINDO FEIXE DE CAPTURA (Open & Active Beam)
function generateBoxOpen() {
    const c = new PixelCanvas(64, 64);
    // 1. Feixe de Luz de Captura saindo da caixa em cone ascendente
    const beamBaseX = 32, beamBaseY = 32;
    for (let by = 0; by < 30; by++) {
        const spread = Math.round(by * 0.65) + 3;
        const alpha = Math.round(180 * (1.0 - (by / 30)));
        for (let bx = -spread; bx <= spread; bx++) {
            const normX = Math.abs(bx) / spread;
            let col = PAL.CRYSTAL_LIGHT;
            if (normX < 0.3) col = PAL.CRYSTAL_WHITE;
            else if (normX > 0.8) col = PAL.CRYSTAL_MID;
            c.setPixel(beamBaseX + bx, beamBaseY - by, col[0], col[1], col[2], Math.round(alpha * (1.0 - normX * 0.4)));
        }
    }

    // Partículas de dados/cristais flutuando no feixe
    const sparks = [
        { x: -5, y: -8, r: 1.5 }, { x: 6, y: -14, r: 1.2 }, { x: -8, y: -20, r: 1.8 },
        { x: 3, y: -24, r: 1.4 }, { x: 10, y: -10, r: 1.0 }, { x: -2, y: -28, r: 1.5 }
    ];
    sparks.forEach(sp => {
        c.drawCircle(beamBaseX + sp.x, beamBaseY + sp.y, sp.r, PAL.CRYSTAL_WHITE[0], PAL.CRYSTAL_WHITE[1], PAL.CRYSTAL_WHITE[2], 255);
    });

    // 2. Caixa Aberta
    drawBaseBox(c, 32, 40, 0, true);
    return c;
}

// 3. ESTADO: BALANÇO ESQUERDA (Shake Left)
function generateBoxShakeLeft() {
    const c = new PixelCanvas(64, 64);
    // Inclinação de ~15 graus para a esquerda (-0.26 rad)
    drawBaseBox(c, 30, 37, -0.26, false);
    // Fagulhas cinéticas de resistência
    c.drawCircle(18, 30, 1.5, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2], 230);
    c.drawCircle(14, 38, 1.2, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2], 200);
    return c;
}

// 4. ESTADO: BALANÇO DIREITA (Shake Right)
function generateBoxShakeRight() {
    const c = new PixelCanvas(64, 64);
    // Inclinação de ~15 graus para a direita (+0.26 rad)
    drawBaseBox(c, 34, 37, 0.26, false);
    // Fagulhas cinéticas
    c.drawCircle(46, 30, 1.5, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2], 230);
    c.drawCircle(50, 38, 1.2, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2], 200);
    return c;
}

// 5. ESTADO: SUCESSO / CAPTURADO! (Success with Stars & Golden Click)
function generateBoxCaptured() {
    const c = new PixelCanvas(64, 64);
    drawBaseBox(c, 32, 36, 0, false);

    // Estrelas clássicas de captura bem-sucedida (4 estrelinhas cintilantes)
    function drawStar(sx, sy, size, r, g, b) {
        c.setPixel(sx, sy, 255, 255, 255, 255);
        for (let d = 1; d <= size; d++) {
            const f = 1.0 - (d / (size + 1));
            const a = Math.round(255 * f);
            c.setPixel(sx + d, sy, r, g, b, a);
            c.setPixel(sx - d, sy, r, g, b, a);
            c.setPixel(sx, sy + d, r, g, b, a);
            c.setPixel(sx, sy - d, r, g, b, a);
        }
    }

    drawStar(14, 18, 4, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2]);
    drawStar(50, 16, 5, PAL.CRYSTAL_LIGHT[0], PAL.CRYSTAL_LIGHT[1], PAL.CRYSTAL_LIGHT[2]);
    drawStar(10, 42, 3, PAL.GOLD_HILIGHT[0], PAL.GOLD_HILIGHT[1], PAL.GOLD_HILIGHT[2]);
    drawStar(52, 44, 4, PAL.CRYSTAL_WHITE[0], PAL.CRYSTAL_WHITE[1], PAL.CRYSTAL_WHITE[2]);
    drawStar(32, 10, 5, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2]);

    return c;
}

// 6. ÍCONE DE INVENTÁRIO (32x32)
function generateBoxIcon32() {
    const c = new PixelCanvas(32, 32);
    // Dimensões compactas para menus
    const bx = 16, by = 18;
    // Sombra
    c.drawCircle(bx, by + 10, 8, PAL.SHADOW[0], PAL.SHADOW[1], PAL.SHADOW[2], PAL.SHADOW[3]);

    // Corpo frontal
    for (let py = -8; py <= 6; py++) {
        for (let px = -9; px <= 9; px++) {
            if (Math.abs(px) === 9 && (py === -8 || py === 6)) continue;
            let col = PAL.METAL_DARK;
            if (px < -3) col = PAL.METAL_MID;
            else if (px > 4) col = PAL.METAL_DARKEST;
            c.setPixel(bx + px, by + py, col[0], col[1], col[2], 255);
        }
    }

    // Topo chanfrado
    for (let ty = -12; ty <= -8; ty++) {
        const tw = 8 - Math.abs(ty + 10);
        for (let tx = -tw; tx <= tw; tx++) {
            c.setPixel(bx + tx, by + ty, PAL.METAL_LIGHT[0], PAL.METAL_LIGHT[1], PAL.METAL_LIGHT[2], 255);
        }
    }

    // Bordas de ouro
    c.setPixel(bx - 7, by - 6, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);
    c.setPixel(bx + 7, by - 6, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);
    c.setPixel(bx - 7, by + 4, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);
    c.setPixel(bx + 7, by + 4, PAL.GOLD_LIGHT[0], PAL.GOLD_LIGHT[1], PAL.GOLD_LIGHT[2], 255);

    // Cristal central
    drawFacetedCrystal(c, bx, by - 1, 4, 1.1);

    return c;
}

// ==========================================
// PAINEL DE APRESENTAÇÃO COMPLETO (Preview Sheet)
// ==========================================
function generatePresentationSheet(sprites) {
    const cardW = 120;
    const cardH = 140;
    const pad = 16;
    const cols = 5;
    const sheetW = cols * cardW + pad * 2;
    const sheetH = cardH + 110;

    const sheet = new PixelCanvas(sheetW, sheetH);

    // Fundo elegante de laboratório / blueprint escuro
    for (let y = 0; y < sheetH; y++) {
        for (let x = 0; x < sheetW; x++) {
            const grid = (x % 20 === 0 || y % 20 === 0) ? 28 : 20;
            sheet.setPixel(x, y, 16, grid, 34, 255);
        }
    }

    // Título estilizado na parte superior
    // Moldura de cada estado
    const labels = [
        "1. FECHADA (IDLE)",
        "2. ATIVA (BEAM)",
        "3. BALANÇO ESQ.",
        "4. BALANÇO DIR.",
        "5. CAPTURADO!"
    ];

    for (let i = 0; i < 5; i++) {
        const cx = pad + i * cardW;
        const cy = 60;
        const sp = sprites[i];

        // Card de fundo
        sheet.fillRect(cx + 6, cy, cardW - 12, cardH - 20, 26, 36, 50, 255);
        sheet.drawLine(cx + 6, cy, cx + cardW - 6, cy, PAL.GOLD_MID[0], PAL.GOLD_MID[1], PAL.GOLD_MID[2], 255);
        sheet.drawLine(cx + 6, cy + cardH - 20, cx + cardW - 6, cy + cardH - 20, PAL.GOLD_DARK[0], PAL.GOLD_DARK[1], PAL.GOLD_DARK[2], 255);

        // Blit sprite centralizado no card
        const offX = cx + Math.floor((cardW - sp.w) / 2);
        const offY = cy + Math.floor((cardH - 30 - sp.h) / 2);

        for (let sy = 0; sy < sp.h; sy++) {
            for (let sx = 0; sx < sp.w; sx++) {
                const sIdx = (sy * sp.w + sx) * 4;
                const r = sp.buf[sIdx + 0];
                const g = sp.buf[sIdx + 1];
                const b = sp.buf[sIdx + 2];
                const a = sp.buf[sIdx + 3];
                sheet.setPixel(offX + sx, offY + sy, r, g, b, a);
            }
        }
    }

    return sheet;
}

// ==========================================
// EXECUÇÃO E SALVAMENTO
// ==========================================
console.log('Generating Crystal Capture Box Sprites...');
const effectsDir = path.resolve(__dirname, 'assets', 'effects');
const spritesDir = path.resolve(__dirname, 'assets', 'sprites');

if (!fs.existsSync(effectsDir)) fs.mkdirSync(effectsDir, { recursive: true });
if (!fs.existsSync(spritesDir)) fs.mkdirSync(spritesDir, { recursive: true });

const sIdle = generateBoxClosed();
const sOpen = generateBoxOpen();
const sShakeL = generateBoxShakeLeft();
const sShakeR = generateBoxShakeRight();
const sCaptured = generateBoxCaptured();
const sIcon32 = generateBoxIcon32();

// Salva os sprites individuais
fs.writeFileSync(path.join(effectsDir, 'crystal_box_idle.png'), sIdle.toPng());
fs.writeFileSync(path.join(effectsDir, 'crystal_box_open.png'), sOpen.toPng());
fs.writeFileSync(path.join(effectsDir, 'crystal_box_shake_left.png'), sShakeL.toPng());
fs.writeFileSync(path.join(effectsDir, 'crystal_box_shake_right.png'), sShakeR.toPng());
fs.writeFileSync(path.join(effectsDir, 'crystal_box_captured.png'), sCaptured.toPng());

// Salva ícones para a interface e mochila
fs.writeFileSync(path.join(spritesDir, 'crystal_box_icon.png'), sIcon32.toPng());
fs.writeFileSync(path.join(spritesDir, 'crystal_box_64.png'), sIdle.toPng());

console.log('Individual sprites saved successfully in assets/effects/ and assets/sprites/!');

// Gera o preview combinado
const presentation = generatePresentationSheet([sIdle, sOpen, sShakeL, sShakeR, sCaptured]);
const previewFile = path.join(effectsDir, 'preview_crystal_box.png');
fs.writeFileSync(previewFile, presentation.toPng());
console.log(`Preview sheet saved at ${previewFile}!`);
