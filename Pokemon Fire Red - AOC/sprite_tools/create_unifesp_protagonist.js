// Criação definitiva, cristalina e profissional do protagonista UNIFESP no novo estilo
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

// 2. Flood fill a partir das bordas externas para detectar o fundo ardósia
const isBgPixel = (x, y) => {
    const i = (y * W + x) * 4;
    const r = raw[i], g = raw[i+1], b = raw[i+2];
    return (r >= 22 && r <= 65 && g >= 30 && g <= 75 && b >= 40 && b <= 85);
};

const visited = new Uint8Array(W * H);
const queue = [];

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

const out = Buffer.alloc(W * H * 4);
for (let y = 0; y < H; y++) {
    for (let x = 0; x < W; x++) {
        const i = (y * W + x) * 4;
        if (visited[y * W + x]) {
            out[i+3] = 0; // transparente
        } else {
            out[i] = raw[i]; out[i+1] = raw[i+1]; out[i+2] = raw[i+2]; out[i+3] = 255;
        }
    }
}

const setPx = (x, y, r, g, b, a = 255) => {
    if (x < 0 || y < 0 || x >= W || y >= H) return;
    const i = (y * W + x) * 4;
    out[i] = r; out[i+1] = g; out[i+2] = b; out[i+3] = a;
};
const getPx = (x, y) => {
    if (x < 0 || y < 0 || x >= W || y >= H) return [0, 0, 0, 0];
    const i = (y * W + x) * 4;
    return [out[i], out[i+1], out[i+2], out[i+3]];
};

// Limpa estritamente qualquer artefato externo
for (let y = 0; y < H; y++) {
    for (let x = 48; x < W; x++) if (y >= 45) setPx(x, y, 0, 0, 0, 0); // remove faixa externa à direita da mão
    for (let x = 0; x <= 13; x++) if (y >= 68) setPx(x, y, 0, 0, 0, 0); // remove qualquer linha abaixo da caixa
}

// =============================================================================
// PALETA DE CORES DEFINITIVA
// =============================================================================
const PAL = {
    OL: [20, 16, 22],
    
    // Cabelo Marrom Escuro Rico
    HAIR_D: [32, 18, 14],       // Sombra profunda
    HAIR_S: [56, 30, 22],       // Sombra mechas
    HAIR_B: [82, 46, 32],       // Base marrom escuro
    HAIR_L: [118, 68, 48],      // Luz mechas
    HAIR_H: [158, 96, 68],      // Brilho superior
    
    // Pele Infantil Clara e Radiante
    SKIN_D: [198, 140, 118],
    SKIN_S: [230, 182, 158],
    SKIN_B: [254, 228, 212],
    BLUSH:  [248, 170, 156],
    
    // Olhos Expressivos Anime
    EYE_BLACK: [18, 14, 18],
    EYE_IRIS_D: [62, 34, 22],
    EYE_IRIS_L: [138, 82, 48],
    EYE_WHITE: [246, 248, 252],
    WHITE: [255, 255, 255],
    MOUTH_D: [144, 54, 50],
    
    // Moletom Verde UNIFESP Oficial
    HOOD_D: [10, 48, 26],       // Sombra profunda vincos
    HOOD_S: [16, 76, 42],       // Sombra moletom
    HOOD_B: [22, 116, 64],      // Verde UNIFESP base
    HOOD_L: [38, 160, 90],      // Verde UNIFESP luz
    HOOD_H: [70, 196, 120],     // Brilho
    CORD_L: [244, 248, 252],    // Cordões brancos
    CORD_D: [175, 185, 195],    // Sombra cordões
    GOLD:   [228, 192, 90],     // Dourado brasão
    
    // Calça Jeans Azul Escura (Denim Índigo)
    JEAN_D: [14, 22, 38],       // Sombra profunda vincos
    JEAN_S: [22, 36, 62],       // Sombra índigo
    JEAN_B: [32, 52, 90],       // Azul jeans escuro base
    JEAN_L: [50, 76, 126],      // Luz jeans
    JEAN_H: [72, 106, 166],     // Vinco claro
    
    // Tênis Esportivos
    SHOE_D: [34, 38, 46],
    SHOE_B: [64, 72, 84],
    SHOE_L: [116, 126, 142],
    SOLE:   [238, 240, 244],
    
    // Caixa de Cristal
    STEEL_D: [32, 42, 60],
    STEEL_M: [62, 80, 110],
    STEEL_L: [114, 138, 176],
    CRYS_D: [0, 110, 170],
    CRYS_M: [10, 190, 235],
    CRYS_L: [150, 248, 255],
    SHADOW: [20, 26, 38, 90]
};

// =============================================================================
// 1. CABELO MARROM ESCURO
// =============================================================================
for (let y = 2; y <= 37; y++) {
    for (let x = 6; x <= 50; x++) {
        const [r, g, b, a] = getPx(x, y);
        if (a === 0) continue;
        
        if (r < 45 && g < 45 && b < 45) {
            setPx(x, y, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
            continue;
        }
        
        const lum = (r * 0.299 + g * 0.587 + b * 0.114);
        const isFaceArea = (y >= 18 && y <= 37 && x >= 17 && x <= 42 && lum > 130);
        if (!isFaceArea && lum <= 145 && r > g && g >= b && (r - b) > 10) {
            let col = PAL.HAIR_B;
            if (lum < 60) col = PAL.HAIR_D;
            else if (lum < 85) col = PAL.HAIR_S;
            else if (lum < 115) col = PAL.HAIR_B;
            else if (lum < 135) col = PAL.HAIR_L;
            else col = PAL.HAIR_H;
            
            setPx(x, y, col[0], col[1], col[2]);
        }
    }
}

// =============================================================================
// 2. ROSTO INFANTIL LIMPO E RADIANTE
// =============================================================================
for (let y = 18; y <= 37; y++) {
    for (let x = 16; x <= 43; x++) {
        const [r, g, b, a] = getPx(x, y);
        if (a === 0 || (r < 45 && g < 45 && b < 45)) continue;
        
        const lum = (r * 0.299 + g * 0.587 + b * 0.114);
        if (lum > 130 && r > 160 && g > 120) {
            if (lum > 200) setPx(x, y, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
            else if (lum > 165) setPx(x, y, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
            else setPx(x, y, PAL.SKIN_S[0], PAL.SKIN_S[1], PAL.SKIN_S[2]);
        }
    }
}

// Suaviza a testa
for (let y = 19; y <= 21; y++) {
    for (let x = 21; x <= 35; x++) {
        const [r, g, b] = getPx(x, y);
        if (r > 150) setPx(x, y, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
    }
}
for (let x = 20; x <= 34; x++) {
    const [r, g, b] = getPx(x, 22);
    if (r > 150) setPx(x, 22, PAL.SKIN_S[0], PAL.SKIN_S[1], PAL.SKIN_S[2]);
}

// Sobrancelhas bem definidas
for (let x = 25; x <= 28; x++) setPx(x, 20, PAL.HAIR_D[0], PAL.HAIR_D[1], PAL.HAIR_D[2]);
for (let x = 36; x <= 39; x++) setPx(x, 20, PAL.HAIR_D[0], PAL.HAIR_D[1], PAL.HAIR_D[2]);

// Olho esquerdo expressivo
setPx(23, 23, PAL.EYE_WHITE[0], PAL.EYE_WHITE[1], PAL.EYE_WHITE[2]);
setPx(23, 24, PAL.EYE_WHITE[0], PAL.EYE_WHITE[1], PAL.EYE_WHITE[2]);
setPx(23, 25, PAL.EYE_WHITE[0], PAL.EYE_WHITE[1], PAL.EYE_WHITE[2]);

setPx(24, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
setPx(25, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
setPx(26, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
setPx(27, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);

setPx(24, 23, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]); // Catchlight brilhante!
setPx(25, 23, PAL.EYE_BLACK[0], PAL.EYE_BLACK[1], PAL.EYE_BLACK[2]);
setPx(26, 23, PAL.EYE_IRIS_D[0], PAL.EYE_IRIS_D[1], PAL.EYE_IRIS_D[2]);
setPx(27, 23, PAL.OL[0], PAL.OL[1], PAL.OL[2]);

setPx(24, 24, PAL.EYE_IRIS_D[0], PAL.EYE_IRIS_D[1], PAL.EYE_IRIS_D[2]);
setPx(25, 24, PAL.EYE_BLACK[0], PAL.EYE_BLACK[1], PAL.EYE_BLACK[2]);
setPx(26, 24, PAL.EYE_IRIS_D[0], PAL.EYE_IRIS_D[1], PAL.EYE_IRIS_D[2]);
setPx(27, 24, PAL.SKIN_S[0], PAL.SKIN_S[1], PAL.SKIN_S[2]);

setPx(24, 25, PAL.EYE_IRIS_L[0], PAL.EYE_IRIS_L[1], PAL.EYE_IRIS_L[2]);
setPx(25, 25, PAL.EYE_IRIS_L[0], PAL.EYE_IRIS_L[1], PAL.EYE_IRIS_L[2]);
setPx(26, 25, PAL.EYE_IRIS_L[0], PAL.EYE_IRIS_L[1], PAL.EYE_IRIS_L[2]);

// Olho direito expressivo
setPx(36, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
setPx(37, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
setPx(38, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
setPx(39, 22, PAL.OL[0], PAL.OL[1], PAL.OL[2]);

setPx(36, 23, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]); // Catchlight brilhante!
setPx(37, 23, PAL.EYE_BLACK[0], PAL.EYE_BLACK[1], PAL.EYE_BLACK[2]);
setPx(38, 23, PAL.EYE_IRIS_D[0], PAL.EYE_IRIS_D[1], PAL.EYE_IRIS_D[2]);
setPx(39, 23, PAL.EYE_WHITE[0], PAL.EYE_WHITE[1], PAL.EYE_WHITE[2]);

setPx(36, 24, PAL.EYE_IRIS_D[0], PAL.EYE_IRIS_D[1], PAL.EYE_IRIS_D[2]);
setPx(37, 24, PAL.EYE_BLACK[0], PAL.EYE_BLACK[1], PAL.EYE_BLACK[2]);
setPx(38, 24, PAL.EYE_IRIS_D[0], PAL.EYE_IRIS_D[1], PAL.EYE_IRIS_D[2]);
setPx(39, 24, PAL.EYE_WHITE[0], PAL.EYE_WHITE[1], PAL.EYE_WHITE[2]);

setPx(36, 25, PAL.EYE_IRIS_L[0], PAL.EYE_IRIS_L[1], PAL.EYE_IRIS_L[2]);
setPx(37, 25, PAL.EYE_IRIS_L[0], PAL.EYE_IRIS_L[1], PAL.EYE_IRIS_L[2]);
setPx(38, 25, PAL.EYE_IRIS_L[0], PAL.EYE_IRIS_L[1], PAL.EYE_IRIS_L[2]);
setPx(39, 25, PAL.EYE_WHITE[0], PAL.EYE_WHITE[1], PAL.EYE_WHITE[2]);

// Nariz delicado
setPx(31, 29, PAL.SKIN_D[0], PAL.SKIN_D[1], PAL.SKIN_D[2]);

// Sorriso jovem amigável
setPx(28, 33, PAL.MOUTH_D[0], PAL.MOUTH_D[1], PAL.MOUTH_D[2]);
setPx(29, 34, PAL.MOUTH_D[0], PAL.MOUTH_D[1], PAL.MOUTH_D[2]);
setPx(30, 34, PAL.MOUTH_D[0], PAL.MOUTH_D[1], PAL.MOUTH_D[2]);
setPx(31, 34, PAL.MOUTH_D[0], PAL.MOUTH_D[1], PAL.MOUTH_D[2]);
setPx(32, 34, PAL.MOUTH_D[0], PAL.MOUTH_D[1], PAL.MOUTH_D[2]);
setPx(33, 33, PAL.MOUTH_D[0], PAL.MOUTH_D[1], PAL.MOUTH_D[2]);
setPx(30, 35, PAL.SKIN_S[0], PAL.SKIN_S[1], PAL.SKIN_S[2]);

// Rubor infantil suave nas bochechas
setPx(20, 31, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]); setPx(21, 31, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]);
setPx(20, 32, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]); setPx(21, 32, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]);

setPx(39, 31, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]); setPx(40, 31, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]);
setPx(39, 32, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]); setPx(40, 32, PAL.BLUSH[0], PAL.BLUSH[1], PAL.BLUSH[2]);

// =============================================================================
// 3. BLUSA DE MOLETOM VERDE UNIFESP (Tronco e Mangas Longas)
// =============================================================================
for (let y = 38; y <= 65; y++) {
    for (let x = 6; x <= 47; x++) {
        const [r, g, b, a] = getPx(x, y);
        if (a === 0) continue;
        
        const isBorder = (getPx(x-1, y)[3] === 0 || getPx(x+1, y)[3] === 0 || getPx(x, y-1)[3] === 0 || getPx(x, y+1)[3] === 0);
        if (isBorder && r < 40 && g < 40 && b < 40) {
            setPx(x, y, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
            continue;
        }
        
        // Pescoço
        if (y <= 40 && x >= 27 && x <= 33 && r > 180) continue;
        // Mão direita
        if (y >= 65 && x >= 41) continue;
        
        let col = PAL.HOOD_B;
        if (x < 24) col = PAL.HOOD_L;
        else if (x > 38) col = PAL.HOOD_S;
        
        setPx(x, y, col[0], col[1], col[2]);
    }
}

// ---------------- CAPUZ E GOLA DO MOLETOM ----------------
for (let x = 16; x <= 22; x++) { setPx(x, 40, PAL.HOOD_S[0], PAL.HOOD_S[1], PAL.HOOD_S[2]); setPx(x, 41, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]); }
for (let x = 36; x <= 43; x++) { setPx(x, 40, PAL.HOOD_S[0], PAL.HOOD_S[1], PAL.HOOD_S[2]); setPx(x, 41, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]); }

setPx(28, 40, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
setPx(29, 41, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
setPx(30, 41, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
setPx(31, 41, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
setPx(32, 40, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);

// ---------------- CORDÕES BRANCOS DO CAPUZ ----------------
for (let y = 42; y <= 48; y++) setPx(27, y, PAL.CORD_L[0], PAL.CORD_L[1], PAL.CORD_L[2]);
setPx(28, 43, PAL.CORD_D[0], PAL.CORD_D[1], PAL.CORD_D[2]);
setPx(27, 49, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]);
setPx(27, 50, PAL.STEEL_L[0], PAL.STEEL_L[1], PAL.STEEL_L[2]);

for (let y = 42; y <= 48; y++) setPx(32, y, PAL.CORD_L[0], PAL.CORD_L[1], PAL.CORD_L[2]);
setPx(33, 43, PAL.CORD_D[0], PAL.CORD_D[1], PAL.CORD_D[2]);
setPx(32, 49, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]);
setPx(32, 50, PAL.STEEL_L[0], PAL.STEEL_L[1], PAL.STEEL_L[2]);

// ---------------- BRASÃO ACADÊMICO UNIFESP NO PEITO ESQUERDO ----------------
setPx(36, 44, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]); setPx(37, 44, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]);
setPx(35, 45, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]); setPx(36, 45, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]); setPx(37, 45, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]); setPx(38, 45, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]);
setPx(35, 46, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]); setPx(36, 46, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]); setPx(37, 46, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]); setPx(38, 46, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]);
setPx(36, 47, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]); setPx(37, 47, PAL.GOLD[0], PAL.GOLD[1], PAL.GOLD[2]);

// ---------------- BOLSO CANGURU FRONTAL ----------------
for (let x = 20; x <= 36; x++) setPx(x, 53, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
setPx(19, 54, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]); setPx(18, 55, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
setPx(37, 54, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]); setPx(38, 55, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);

for (let x = 21; x <= 35; x++) {
    setPx(x, 54, PAL.HOOD_S[0], PAL.HOOD_S[1], PAL.HOOD_S[2]);
    setPx(x, 56, PAL.HOOD_B[0], PAL.HOOD_B[1], PAL.HOOD_B[2]);
    setPx(x, 58, PAL.HOOD_L[0], PAL.HOOD_L[1], PAL.HOOD_L[2]);
}

// ---------------- BARRA SANFONADA (CINTURA) ----------------
for (let x = 16; x <= 38; x++) {
    setPx(x, 63, PAL.HOOD_S[0], PAL.HOOD_S[1], PAL.HOOD_S[2]);
    setPx(x, 64, (x % 2 === 0) ? PAL.HOOD_B[0] : PAL.HOOD_S[0], (x % 2 === 0) ? PAL.HOOD_B[1] : PAL.HOOD_S[1], (x % 2 === 0) ? PAL.HOOD_B[2] : PAL.HOOD_S[2]);
    setPx(x, 65, (x % 2 === 0) ? PAL.HOOD_D[0] : PAL.HOOD_B[0], (x % 2 === 0) ? PAL.HOOD_D[1] : PAL.HOOD_B[1], (x % 2 === 0) ? PAL.HOOD_D[2] : PAL.HOOD_B[2]);
}

// ---------------- MANGAS LONGAS E PUNHOS SANFONADOS ----------------
// Manga esquerda
for (let y = 44; y <= 58; y++) for (let x = 6; x <= 14; x++) {
    const a = getPx(x, y)[3];
    if (a > 0) setPx(x, y, PAL.HOOD_L[0], PAL.HOOD_L[1], PAL.HOOD_L[2]);
}
for (let x = 6; x <= 13; x++) { setPx(x, 58, PAL.HOOD_S[0], PAL.HOOD_S[1], PAL.HOOD_S[2]); setPx(x, 59, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]); }

// Manga direita
for (let y = 44; y <= 63; y++) for (let x = 39; x <= 47; x++) {
    const a = getPx(x, y)[3];
    if (a > 0) setPx(x, y, PAL.HOOD_S[0], PAL.HOOD_S[1], PAL.HOOD_S[2]);
}
for (let x = 40; x <= 47; x++) {
    setPx(x, 63, PAL.HOOD_B[0], PAL.HOOD_B[1], PAL.HOOD_B[2]);
    setPx(x, 64, PAL.HOOD_D[0], PAL.HOOD_D[1], PAL.HOOD_D[2]);
}

// Mão direita (y: 65..73, x: 41..47)
for (let y = 65; y <= 73; y++) {
    for (let x = 41; x <= 47; x++) {
        const a = getPx(x, y)[3];
        if (a > 0) {
            const isHandBorder = (getPx(x-1, y)[3] === 0 || getPx(x+1, y)[3] === 0 || getPx(x, y+1)[3] === 0);
            if (isHandBorder) {
                setPx(x, y, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
            } else {
                const col = (x <= 44 && y <= 69) ? PAL.SKIN_B : PAL.SKIN_S;
                setPx(x, y, col[0], col[1], col[2]);
            }
        }
    }
}
setPx(43, 70, PAL.SKIN_D[0], PAL.SKIN_D[1], PAL.SKIN_D[2]);
setPx(45, 70, PAL.SKIN_D[0], PAL.SKIN_D[1], PAL.SKIN_D[2]);

// =============================================================================
// 4. CALÇA JEANS AZUL ESCURA (Denim Índigo Perfeito, Sem Ruído)
// =============================================================================
for (let y = 66; y <= 97; y++) {
    for (let x = 14; x <= 42; x++) {
        const a = getPx(x, y)[3];
        if (a === 0 || (y <= 74 && x <= 15)) continue;
        
        const isLegBorder = (getPx(x-1, y)[3] === 0 || getPx(x+1, y)[3] === 0 || getPx(x, y-1)[3] === 0 || getPx(x, y+1)[3] === 0);
        if (isLegBorder) {
            setPx(x, y, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
            continue;
        }
        
        let col = PAL.JEAN_B;
        if (x >= 14 && x <= 24) {
            if (x >= 17 && x <= 22 && y >= 70 && y <= 86) col = PAL.JEAN_L;
            else if (x === 14 || x >= 23) col = PAL.JEAN_S;
            else col = PAL.JEAN_B;
        } else if (x >= 25 && x <= 40) {
            if (x >= 29 && x <= 35 && y >= 71 && y <= 86) col = PAL.JEAN_L;
            else if (x >= 37 || x <= 26) col = PAL.JEAN_S;
            else col = PAL.JEAN_B;
        }
        if (y <= 72 && x >= 23 && x <= 26) col = PAL.JEAN_D;
        
        setPx(x, y, col[0], col[1], col[2]);
    }
}

// Vincos suaves dos joelhos
for (let x = 16; x <= 22; x++) setPx(x, 82, PAL.JEAN_S[0], PAL.JEAN_S[1], PAL.JEAN_S[2]);
for (let x = 17; x <= 21; x++) setPx(x, 83, PAL.JEAN_D[0], PAL.JEAN_D[1], PAL.JEAN_D[2]);
for (let x = 29; x <= 35; x++) setPx(x, 83, PAL.JEAN_S[0], PAL.JEAN_S[1], PAL.JEAN_S[2]);
for (let x = 30; x <= 34; x++) setPx(x, 84, PAL.JEAN_D[0], PAL.JEAN_D[1], PAL.JEAN_D[2]);

// Barra dobrada da calça sobre o calçado
for (let x = 15; x <= 24; x++) { setPx(x, 95, PAL.JEAN_H[0], PAL.JEAN_H[1], PAL.JEAN_H[2]); setPx(x, 96, PAL.JEAN_S[0], PAL.JEAN_S[1], PAL.JEAN_S[2]); }
for (let x = 28; x <= 38; x++) { setPx(x, 95, PAL.JEAN_H[0], PAL.JEAN_H[1], PAL.JEAN_H[2]); setPx(x, 96, PAL.JEAN_S[0], PAL.JEAN_S[1], PAL.JEAN_S[2]); }

// =============================================================================
// 5. TÊNIS ESPORTIVOS
// =============================================================================
for (let y = 97; y <= 106; y++) {
    for (let x = 12; x <= 43; x++) {
        const a = getPx(x, y)[3];
        if (a === 0) continue;
        
        const isShoeBorder = (getPx(x-1, y)[3] === 0 || getPx(x+1, y)[3] === 0 || getPx(x, y+1)[3] === 0);
        if (isShoeBorder && y >= 105) {
            setPx(x, y, PAL.OL[0], PAL.OL[1], PAL.OL[2]);
            continue;
        }
        
        if (y >= 104) {
            setPx(x, y, PAL.SOLE[0], PAL.SOLE[1], PAL.SOLE[2]);
        } else if (y === 103) {
            setPx(x, y, PAL.SHOE_D[0], PAL.SHOE_D[1], PAL.SHOE_D[2]);
        } else {
            const col = (x < 20 || (x >= 28 && x <= 33)) ? PAL.SHOE_L : PAL.SHOE_B;
            setPx(x, y, col[0], col[1], col[2]);
        }
    }
}
setPx(18, 99, PAL.SOLE[0], PAL.SOLE[1], PAL.SOLE[2]); setPx(19, 99, PAL.SOLE[0], PAL.SOLE[1], PAL.SOLE[2]);
setPx(32, 99, PAL.SOLE[0], PAL.SOLE[1], PAL.SOLE[2]); setPx(33, 99, PAL.SOLE[0], PAL.SOLE[1], PAL.SOLE[2]);

// =============================================================================
// 6. CAIXA DE CRISTAL DE CAPTURA
// =============================================================================
// Estrutura metálica da caixa (x: 1..13, y: 55..67)
for (let cy = 55; cy <= 67; cy++) {
    for (let cx = 1; cx <= 13; cx++) {
        setPx(cx, cy, PAL.STEEL_M[0], PAL.STEEL_M[1], PAL.STEEL_M[2]);
    }
}
for (let cx = 1; cx <= 13; cx++) { setPx(cx, 55, PAL.OL[0], PAL.OL[1], PAL.OL[2]); setPx(cx, 67, PAL.OL[0], PAL.OL[1], PAL.OL[2]); }
for (let cy = 55; cy <= 67; cy++) { setPx(1, cy, PAL.OL[0], PAL.OL[1], PAL.OL[2]); setPx(13, cy, PAL.OL[0], PAL.OL[1], PAL.OL[2]); }
for (let cx = 2; cx <= 12; cx++) { setPx(cx, 56, PAL.STEEL_L[0], PAL.STEEL_L[1], PAL.STEEL_L[2]); setPx(cx, 66, PAL.STEEL_D[0], PAL.STEEL_D[1], PAL.STEEL_D[2]); }
for (let cy = 56; cy <= 66; cy++) { setPx(2, cy, PAL.STEEL_L[0], PAL.STEEL_L[1], PAL.STEEL_L[2]); setPx(12, cy, PAL.STEEL_D[0], PAL.STEEL_D[1], PAL.STEEL_D[2]); }

// Cristal ciano central facetado
setPx(7, 59, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
setPx(6, 60, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);
setPx(7, 60, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]);
setPx(8, 60, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
setPx(5, 61, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);
setPx(6, 61, PAL.WHITE[0], PAL.WHITE[1], PAL.WHITE[2]);
setPx(7, 61, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
setPx(8, 61, PAL.CRYS_D[0], PAL.CRYS_D[1], PAL.CRYS_D[2]);
setPx(9, 61, PAL.CRYS_D[0], PAL.CRYS_D[1], PAL.CRYS_D[2]);
setPx(6, 62, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
setPx(7, 62, PAL.CRYS_D[0], PAL.CRYS_D[1], PAL.CRYS_D[2]);
setPx(8, 62, PAL.CRYS_D[0], PAL.CRYS_D[1], PAL.CRYS_D[2]);
setPx(7, 63, PAL.CRYS_D[0], PAL.CRYS_D[1], PAL.CRYS_D[2]);

// Condução de energia aos 4 cantos
setPx(3, 57, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);
setPx(11, 57, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);
setPx(3, 65, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);
setPx(11, 65, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);

// Faíscas mágicas ciano flutuando
[[0, 53], [14, 52], [7, 51], [15, 62]].forEach(([fx, fy]) => {
    setPx(fx, fy, PAL.CRYS_L[0], PAL.CRYS_L[1], PAL.CRYS_L[2]);
    setPx(fx-1, fy, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
    setPx(fx+1, fy, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
    setPx(fx, fy-1, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
    setPx(fx, fy+1, PAL.CRYS_M[0], PAL.CRYS_M[1], PAL.CRYS_M[2]);
});

// Dedos da mão envolvendo a borda da caixa
setPx(11, 60, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
setPx(12, 60, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
setPx(11, 62, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
setPx(12, 62, PAL.SKIN_B[0], PAL.SKIN_B[1], PAL.SKIN_B[2]);
setPx(11, 64, PAL.SKIN_S[0], PAL.SKIN_S[1], PAL.SKIN_S[2]);
setPx(12, 64, PAL.SKIN_S[0], PAL.SKIN_S[1], PAL.SKIN_S[2]);

// Sombra suave sob os pés
for (let y = 105; y <= 107; y++) {
    for (let x = 12; x <= 44; x++) {
        const dx = (x - 28) / 16, dy = (y - 106) / 1.5;
        if (dx * dx + dy * dy <= 1) {
            const a = getPx(x, y)[3];
            if (a === 0) setPx(x, y, PAL.SHADOW[0], PAL.SHADOW[1], PAL.SHADOW[2], PAL.SHADOW[3]);
        }
    }
}

// Salva arquivos finais
const SPR = path.resolve(__dirname, '..', 'assets', 'sprites');
const ARTIFACT_DIR = path.resolve('C:\\Users\\mathe\\.gemini\\antigravity\\brain\\49d859b1-345d-424f-9e75-b5f8004c2ca2');

const finalNative = { w: W, h: H, data: out };
const finalX4 = upscale(finalNative, 4);

save(path.join(__dirname, 'out', 'protagonist_new_style_native.png'), finalNative);
save(path.join(__dirname, 'out', 'protagonist_new_style_x4.png'), finalX4);

save(path.join(SPR, 'player_battle_front.png'), finalNative);
save(path.join(SPR, 'player_battle_front_x4.png'), finalX4);

if (fs.existsSync(ARTIFACT_DIR)) {
    save(path.join(ARTIFACT_DIR, 'player_battle_front.png'), finalNative);
    save(path.join(ARTIFACT_DIR, 'player_battle_front_x4.png'), finalX4);
}

// Atualiza também a folha geral de pré-visualização comparativa!
const ROOT = path.resolve(__dirname, '..');
const prevPath = path.join(SPR, 'preview_protagonist_styles.png');
const prev = decodePng(prevPath);
// Atualiza o painel direito com o novo sprite de batalha
const battleScaled = upscale(finalNative, 5); // 57x108 -> 285x540
// Blit no painel direito
const blit = (dst, src, dx, dy) => {
    for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
        const X = dx + x, Y = dy + y;
        if (X < 0 || Y < 0 || X >= dst.w || Y >= dst.h) continue;
        const s = (y * src.w + x) * 4;
        const a = src.data[s + 3] / 255;
        if (a <= 0) continue;
        const d = (Y * dst.w + X) * 4;
        for (let k = 0; k < 3; k++) dst.data[d + k] = Math.round(src.data[s + k] * a + dst.data[d + k] * (1 - a));
    }
};
// Limpa área da batalha
for (let y = 38; y < 520; y++) for (let x = 622; x < 940; x++) {
    const d = (y * prev.w + x) * 4;
    prev.data[d] = 42; prev.data[d+1] = 60; prev.data[d+2] = 50; prev.data[d+3] = 255;
}
blit(prev, battleScaled, 640, 16);
save(prevPath, prev);
if (fs.existsSync(ARTIFACT_DIR)) {
    save(path.join(ARTIFACT_DIR, 'preview_protagonist_styles.png'), prev);
}

console.log('Finished generating clean UNIFESP protagonist in new style!');
