// Isolamento perfeito do personagem via Flood-Fill do fundo externo
const fs = require('fs');
const path = require('path');
const { decodePng, save, upscale } = require('./png');

const REF_PATH = 'C:/Users/mathe/.gemini/antigravity/brain/49d859b1-345d-424f-9e75-b5f8004c2ca2/.user_uploaded/media_1792979563388_6d969979.png';
const img = decodePng(REF_PATH);

const W = 57, H = 108;
const X0 = 96, Y0 = 3;

// 1. Extrai o bloco bruto
const raw = Buffer.alloc(W * H * 4);
for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) {
        const si = ((Y0 + y) * img.w + (X0 + x)) * 4;
        const di = (y * W + x) * 4;
        raw[di] = img.data[si];
        raw[di+1] = img.data[si+1];
        raw[di+2] = img.data[si+2];
        raw[di+3] = 255;
    }
}

// 2. Flood fill a partir das bordas para identificar o fundo exterior
const isBgPixel = (x, y) => {
    const i = (y * W + x) * 4;
    const r = raw[i], g = raw[i+1], b = raw[i+2];
    // O fundo é ardósia escuro ~ (36, 46, 59)
    // O contorno do personagem é preto / muito escuro (r,g,b < 20)
    // Então o fundo tem r ~ 25..55, g ~ 35..65, b ~ 45..75
    return (r >= 22 && r <= 65 && g >= 30 && g <= 75 && b >= 40 && b <= 85);
};

const visited = new Uint8Array(W * H);
const queue = [];

// Adiciona todas as bordas que são fundo
for (let x = 0; x < W; x++) {
    if (isBgPixel(x, 0)) { visited[x] = 1; queue.push([x, 0]); }
    if (isBgPixel(x, H - 1)) { visited[(H - 1) * W + x] = 1; queue.push([x, H - 1]); }
}
for (let y = 0; y < H; y++) {
    if (isBgPixel(0, y)) { visited[y * W] = 1; queue.push([0, y]); }
    if (isBgPixel(W - 1, y)) { visited[y * W + W - 1] = 1; queue.push([W - 1, y]); }
}

while (queue.length > 0) {
    const [cx, cy] = queue.shift();
    const neighbors = [[cx-1, cy], [cx+1, cy], [cx, cy-1], [cx, cy+1]];
    for (const [nx, ny] of neighbors) {
        if (nx >= 0 && nx < W && ny >= 0 && ny < H) {
            const idx = ny * W + nx;
            if (!visited[idx] && isBgPixel(nx, ny)) {
                visited[idx] = 1;
                queue.push([nx, ny]);
            }
        }
    }
}

// Aplica transparência apenas nos pixels visitados pelo flood fill do fundo
for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) {
        if (visited[y * W + x]) {
            raw[(y * W + x) * 4 + 3] = 0;
        }
    }
}

save('./sprite_tools/out/char1_flood_isolated.png', { w: W, h: H, data: raw });
save('./sprite_tools/out/char1_flood_isolated_x4.png', upscale({ w: W, h: H, data: raw }, 4));
console.log('Flood fill isolation complete');
