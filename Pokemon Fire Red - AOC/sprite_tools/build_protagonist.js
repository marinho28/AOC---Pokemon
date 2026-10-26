// Gera os assets finais do protagonista e uma folha de pré-visualização conferida visualmente.
const fs = require('fs');
const path = require('path');
const { decodePng, upscale, flatten, save } = require('./png');
const { build } = require('./generate_battle_sprite');

const ROOT = path.resolve(__dirname, '..');
const SPR = path.join(ROOT, 'assets', 'sprites');
const SRC = path.join(__dirname, 'reference_overworld_sheet.png');
const ARTIFACT_DIR = path.resolve('C:\\Users\\mathe\\.gemini\\antigravity\\brain\\49d859b1-345d-424f-9e75-b5f8004c2ca2');

// ---------- 1. Folha do usuário -> 64x96 pixels nativos limpos e recoloridos ----------
function extractNativeSheet() {
    const img = decodePng(SRC);
    const NW = 64, NH = 96, sx = img.w / NW, sy = img.h / NH;
    const px = (x, y) => { const i = (y * img.w + x) * 4; return [img.data[i], img.data[i + 1], img.data[i + 2]]; };
    const native = [];
    for (let ny = 0; ny < NH; ny++) for (let nx = 0; nx < NW; nx++) {
        const cx = Math.floor((nx + 0.5) * sx), cy = Math.floor((ny + 0.5) * sy);
        const ch = [[], [], []];
        for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
            const p = px(Math.min(img.w - 1, Math.max(0, cx + dx)), Math.min(img.h - 1, Math.max(0, cy + dy)));
            for (let k = 0; k < 3; k++) ch[k].push(p[k]);
        }
        native.push(ch.map(a => a.sort((p, q) => p - q)[4]));
    }
    const isBg = c => c[0] > 228 && c[1] > 228 && c[2] > 222;
    const counts = new Map();
    native.forEach(c => { if (!isBg(c)) counts.set(c.join(','), (counts.get(c.join(',')) || 0) + 1); });
    const dominant = [];
    [...counts.entries()].sort((a, b) => b[1] - a[1]).forEach(([k]) => {
        const c = k.split(',').map(Number);
        if (!dominant.some(d => Math.hypot(d[0] - c[0], d[1] - c[1], d[2] - c[2]) < 42)) dominant.push(c);
    });

    // Mapeamento de cores para a nova identidade:
    // Cabelo marrom escuro, moletom verde UNIFESP, calça jeans azul escura e tênis escuros
    const recolorMap = {
        '187,119,80': [76, 44, 30],   // Cabelo marrom escuro
        '223,34,15':  [22, 116, 64],  // Blusa moletom verde UNIFESP
        '16,164,223': [32, 50, 88],   // Calça jeans azul escura
        '117,46,6':   [54, 60, 72]    // Tênis esportivos
    };

    const data = Buffer.alloc(NW * NH * 4);
    native.forEach((c, i) => {
        if (isBg(c)) return;
        const q = dominant.reduce((b, d) => { const e = Math.hypot(d[0] - c[0], d[1] - c[1], d[2] - c[2]); return e < b.e ? { d, e } : b; }, { d: dominant[0], e: 1e9 }).d;
        const key = `${q[0]},${q[1]},${q[2]}`;
        const finalColor = recolorMap[key] || q;

        data[i * 4] = finalColor[0];
        data[i * 4 + 1] = finalColor[1];
        data[i * 4 + 2] = finalColor[2];
        data[i * 4 + 3] = 255;
    });
    return { w: NW, h: NH, data };
}

function cell(sheet, col, row) {
    const o = Buffer.alloc(16 * 24 * 4);
    for (let y = 0; y < 24; y++) for (let x = 0; x < 16; x++) {
        const s = ((row * 24 + y) * sheet.w + col * 16 + x) * 4;
        sheet.data.copy(o, (y * 16 + x) * 4, s, s + 4);
    }
    return { w: 16, h: 24, data: o };
}

// ---------- helpers de composição ----------
function newImg(w, h, rgb) {
    const data = Buffer.alloc(w * h * 4);
    for (let i = 0; i < w * h; i++) { data[i * 4] = rgb[0]; data[i * 4 + 1] = rgb[1]; data[i * 4 + 2] = rgb[2]; data[i * 4 + 3] = 255; }
    return { w, h, data };
}
function blit(dst, src, dx, dy, dw, dh) {
    dw = dw || src.w; dh = dh || src.h;
    for (let y = 0; y < dh; y++) for (let x = 0; x < dw; x++) {
        const X = dx + x, Y = dy + y;
        if (X < 0 || Y < 0 || X >= dst.w || Y >= dst.h) continue;
        const s = (Math.floor(y * src.h / dh) * src.w + Math.floor(x * src.w / dw)) * 4;
        const a = src.data[s + 3] / 255;
        if (a <= 0) continue;
        const d = (Y * dst.w + X) * 4;
        for (let k = 0; k < 3; k++) dst.data[d + k] = Math.round(src.data[s + k] * a + dst.data[d + k] * (1 - a));
    }
}
function rect(dst, x0, y0, w, h, rgb) {
    for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) {
        if (x < 0 || y < 0 || x >= dst.w || y >= dst.h) continue;
        const d = (y * dst.w + x) * 4;
        dst.data[d] = rgb[0]; dst.data[d + 1] = rgb[1]; dst.data[d + 2] = rgb[2]; dst.data[d + 3] = 255;
    }
}

// ---------- 2. Execução ----------
const sheet = extractNativeSheet();
const dirs = ['down', 'up', 'left', 'right'];
fs.mkdirSync(path.join(SPR, 'player_walk'), { recursive: true });

const idle = [];
dirs.forEach((d, row) => {
    const c0 = upscale(cell(sheet, 0, row), 3); // 16x24 -> 48x72 (tamanho de asset do jogo)
    idle.push(c0);
    save(path.join(SPR, `player_${d}.png`), c0);
    for (let col = 0; col < 4; col++) {
        save(path.join(SPR, 'player_walk', `player_${d}_${col}.png`), upscale(cell(sheet, col, row), 3));
    }
});

const battle = build().toImage();
const battleNativePath = path.join(SPR, 'player_battle_front.png');
const battleX4Path = path.join(SPR, 'player_battle_front_x4.png');
const battleX4 = upscale(battle, 4);  // 256x352 nítido

save(battleNativePath, battle);
save(battleX4Path, battleX4);

// Sincroniza com diretório de artefatos
if (fs.existsSync(ARTIFACT_DIR)) {
    save(path.join(ARTIFACT_DIR, 'player_battle_front.png'), battle);
    save(path.join(ARTIFACT_DIR, 'player_battle_front_x4.png'), battleX4);
    dirs.forEach((d, row) => {
        save(path.join(ARTIFACT_DIR, `player_${d}.png`), idle[row]);
    });
}

// ---------- 3. Folha de Pré-visualização Unificada ----------
const sheetW = 980, sheetH = 560;
const prev = newImg(sheetW, sheetH, [20, 24, 36]);
for (let y = 0; y < sheetH; y += 28) rect(prev, 0, y, sheetW, 1, [28, 34, 48]);
for (let x = 0; x < sheetW; x += 28) rect(prev, x, 0, 1, sheetH, [28, 34, 48]);

// Painel esquerdo: Overworld (Moletom UNIFESP + Jeans escuro + Cabelo Marrom)
rect(prev, 16, 16, 560, 528, [28, 36, 52]);
rect(prev, 16, 16, 560, 3, [34, 160, 92]); // verde UNIFESP topo
for (let i = 0; i < 4; i++) {
    const x = 36 + i * 132;
    rect(prev, x - 6, 40, 120, 168, [42, 60, 50]);
    blit(prev, upscale(cell(sheet, 0, i), 1), x, 46, 108, 162); // 16x24 -> 108x162 (~6.75x)
}

// In-game: mapa da vila com o sprite desenhado exatamente como o jogo faz (40x60 em y = ty*40-16)
const map = decodePng(path.join(ROOT, 'assets', 'maps', 'cenario_vila.png'));
const mapScaled = { w: 800, h: 600, data: Buffer.alloc(800 * 600 * 4) };
for (let y = 0; y < 600; y++) for (let x = 0; x < 800; x++) {
    const s = (Math.floor(y * map.h / 600) * map.w + Math.floor(x * map.w / 800)) * 4;
    map.data.copy(mapScaled.data, (y * 800 + x) * 4, s, s + 4);
}
const tiles = [[7, 9], [9, 9], [11, 9], [13, 9]];
tiles.forEach(([tx, ty], i) => blit(mapScaled, idle[i], tx * 40, ty * 40 - 16, 40, 60));
const crop = { w: 520, h: 270, data: Buffer.alloc(520 * 270 * 4) };
for (let y = 0; y < 270; y++) for (let x = 0; x < 520; x++) {
    mapScaled.data.copy(crop.data, (y * 520 + x) * 4, ((y + 290) * 800 + (x + 140)) * 4, ((y + 290) * 800 + (x + 140)) * 4 + 4);
}
rect(prev, 36, 236, 524, 274, [34, 160, 92]);
blit(prev, crop, 38, 238);

// Painel direito: Batalha Detalhada (Ken Sugimori GBA Style)
rect(prev, 600, 16, 364, 528, [28, 36, 52]);
rect(prev, 600, 16, 364, 3, [60, 190, 255]); // ciano cristal
rect(prev, 620, 36, 324, 488, [42, 60, 50]);
blit(prev, upscale(battle, 5), 630, 60);

const prevPath = path.join(SPR, 'preview_protagonist_styles.png');
save(prevPath, prev);
if (fs.existsSync(ARTIFACT_DIR)) {
    save(path.join(ARTIFACT_DIR, 'preview_protagonist_styles.png'), prev);
}

console.log('Build protagonist complete! All assets and previews saved.');
