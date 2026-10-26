// Sprite detalhado de batalha do protagonista (estilo treinador Pokémon GBA / Sugimori), 64x88 pixels nativos.
// Versão Refinada v2:
// - Rosto infantil nítido e carismático: olhos expressivos sem olheiras, catchlight nítido, sorriso limpo e amigável
// - Cabelo marrom escuro com mechas despojadas no topo e franja estilosa
// - Moletom verde UNIFESP: capuz nas costas, cordões brancos com ponteiras metálicas, brasão no peito esquerdo com monograma 'U'
// - Calça jeans azul escura (denim escuro com vincos realistas e barra dobrada)
// - Sapatos esportivos e caixa de cristal capturadora brilhante

const path = require('path');
const fs = require('fs');
const { Canvas } = require('./paint');
const { upscale, flatten, save } = require('./png');

const P = {
    OL: 0,
    HAIR_D: 1, HAIR_S: 2, HAIR_B: 3, HAIR_L: 4, HAIR_H: 5,
    SKIN_D: 6, SKIN_S: 7, SKIN_B: 8, BLUSH: 9,
    EYE_BLACK: 10, EYE_IRIS_D: 11, EYE_IRIS_L: 12, EYE_WHITE: 13, WHITE: 14,
    MOUTH_D: 15,
    HOOD_D: 17, HOOD_S: 18, HOOD_B: 19, HOOD_L: 20, HOOD_H: 21,
    CORD_D: 22, CORD_L: 23,
    EMBLEM_GOLD: 24, EMBLEM_WHITE: 25,
    JEAN_D: 26, JEAN_S: 27, JEAN_B: 28, JEAN_L: 29, JEAN_H: 30,
    SHOE_D: 31, SHOE_B: 32, SHOE_L: 33, SOLE: 34,
    STEEL_D: 35, STEEL_M: 36, STEEL_L: 37,
    CRYS_D: 38, CRYS_M: 39, CRYS_L: 40,
    SHADOW: 41
};

const palette = [
    [22, 16, 22],       // 0: OL (contorno geral escuro)
    [28, 16, 12],       // 1: HAIR_D (marrom escuro profundo)
    [48, 28, 20],       // 2: HAIR_S (sombra do cabelo)
    [76, 44, 30],       // 3: HAIR_B (base marrom escuro)
    [108, 64, 44],      // 4: HAIR_L (meio-tom iluminado)
    [142, 88, 60],      // 5: HAIR_H (brilho do cabelo)
    [200, 144, 124],    // 6: SKIN_D (sombra da pele)
    [232, 188, 164],    // 7: SKIN_S (sombra suave da pele)
    [254, 230, 214],    // 8: SKIN_B (base pele)
    [248, 172, 160],    // 9: BLUSH (rubor infantil)
    [18, 14, 18],       // 10: EYE_BLACK (cílios/pupila)
    [64, 36, 24],       // 11: EYE_IRIS_D (íris castanha escura)
    [136, 82, 48],      // 12: EYE_IRIS_L (íris âmbar quente)
    [244, 246, 250],    // 13: EYE_WHITE (esclera)
    [255, 255, 255],    // 14: WHITE (brilho máximo / cordões)
    [146, 56, 50],      // 15: MOUTH_D (linha do sorriso)
    [218, 106, 102],    // 16: MOUTH_IN (lábio jovem)
    [10, 48, 26],       // 17: HOOD_D (verde UNIFESP sombra profunda)
    [16, 76, 42],       // 18: HOOD_S (verde UNIFESP sombra)
    [22, 116, 64],      // 19: HOOD_B (verde UNIFESP base)
    [38, 160, 90],      // 20: HOOD_L (verde UNIFESP luz)
    [70, 196, 120],     // 21: HOOD_H (verde UNIFESP brilho)
    [176, 184, 192],    // 22: CORD_D (sombra dos cordões)
    [242, 246, 250],    // 23: CORD_L (cordões brancos do capuz)
    [228, 192, 92],     // 24: EMBLEM_GOLD (dourado do brasão)
    [250, 250, 252],    // 25: EMBLEM_WHITE (branco do brasão)
    [14, 20, 36],       // 26: JEAN_D (jeans escuro vinco profundo)
    [22, 34, 60],       // 27: JEAN_S (jeans escuro sombra)
    [32, 50, 88],       // 28: JEAN_B (jeans azul escuro base)
    [48, 74, 124],      // 29: JEAN_L (jeans azul escuro iluminado)
    [70, 104, 165],     // 30: JEAN_H (jeans vinco claro)
    [36, 40, 48],       // 31: SHOE_D (detalhe escuro do tênis)
    [64, 72, 84],       // 32: SHOE_B (corpo do tênis grafite)
    [118, 128, 144],    // 33: SHOE_L (luz do tênis)
    [235, 238, 242],    // 34: SOLE (sola branca do tênis)
    [34, 44, 64],       // 35: STEEL_D (metal escuro da caixa)
    [64, 82, 112],      // 36: STEEL_M (metal médio da caixa)
    [118, 142, 180],    // 37: STEEL_L (metal claro da caixa)
    [0, 110, 170],      // 38: CRYS_D (cristal sombra)
    [10, 190, 235],     // 39: CRYS_M (cristal médio)
    [150, 248, 255],    // 40: CRYS_L (cristal brilho ciano)
    [10, 14, 22, 90]    // 41: SHADOW (sombra no chão)
];

const W = 64, H = 88;
const FLOOR = 81; // nível dos sapatos

function build() {
    const c = new Canvas(W, H, palette);
    const U = (...ms) => { const m = c.mask(); ms.forEach(x => m.union(x)); return m; };
    const cut = (m, y0) => m.subtract(c.rect(0, y0, W - 1, H - 1));

    // =========================================================================
    // 1. SAPATOS DE TREINADOR (Tênis esportivo com sola branca)
    // =========================================================================
    const shoeL = cut(c.ellipse(23.5, 83.0, 7.8, 3.8), 86);
    const shoeR = cut(c.ellipse(40.5, 83.0, 7.8, 3.8), 86);
    c.fill(U(shoeL, shoeR), P.SHOE_B, P.OL);
    c.shade(U(c.ellipse(20.0, 81.2, 3.2, 1.2), c.ellipse(44.0, 81.2, 3.2, 1.2)), P.SHOE_L, P.SHOE_B);
    c.shade(c.rect(0, 84, W - 1, H - 1), P.SHOE_D, P.SHOE_B);
    c.shade(c.rect(0, 85, W - 1, H - 1), P.SOLE, [P.SHOE_D, P.SHOE_B]);
    c.put(21, 82, P.SOLE); c.put(23, 82, P.SOLE);
    c.put(41, 82, P.SOLE); c.put(43, 82, P.SOLE);

    // =========================================================================
    // 2. CALÇA JEANS AZUL ESCURA (Denim Índigo)
    // =========================================================================
    const legL = cut(c.cap(26.6, 58, 26.0, FLOOR, 5.5, 4.8), FLOOR);
    const legR = cut(c.cap(37.4, 58, 38.0, FLOOR, 5.5, 4.8), FLOOR);
    const hips = c.poly([[21.5, 54], [42.5, 54], [43.5, 62], [20.5, 62]]);
    c.fill(U(legL, legR, hips), P.JEAN_B, P.OL);

    // Luz nas coxas / canelas
    c.shade(U(c.rect(22, 59, 24, FLOOR - 2), c.rect(34, 62, 35, FLOOR - 2)), P.JEAN_L, P.JEAN_B);
    c.shade(U(c.rect(23, 61, 23, 75), c.rect(35, 64, 35, 75)), P.JEAN_H, P.JEAN_L);

    // Sombras nas laterais e entrepernas
    c.shade(U(c.rect(28, 62, 31, FLOOR - 1), c.rect(40, 58, 43, FLOOR - 1)), P.JEAN_S, P.JEAN_B);
    c.shade(c.rect(32, 62, 32, FLOOR - 1), P.JEAN_D, [P.JEAN_B, P.JEAN_S, P.JEAN_L]);
    c.fill(c.line(32, 63, 32, FLOOR), P.OL);

    // Costuras e vincos de joelho do jeans
    c.shade(U(c.line(23, 67, 27, 68), c.line(37, 67, 41, 68)), P.JEAN_S, [P.JEAN_B, P.JEAN_L]);
    c.shade(U(c.line(23, 73, 27, 74), c.line(37, 73, 41, 74)), P.JEAN_S, [P.JEAN_B, P.JEAN_L]);
    c.shade(U(c.line(24, 68, 26, 69), c.line(38, 68, 40, 69)), P.JEAN_D, [P.JEAN_S, P.JEAN_B]);

    // Barra da calça dobrada sobre o tênis
    c.shade(c.rect(0, FLOOR - 2, W - 1, FLOOR - 1), P.JEAN_S, [P.JEAN_B, P.JEAN_L]);
    c.shade(c.rect(0, FLOOR - 1, W - 1, FLOOR - 1), P.JEAN_D, [P.JEAN_S]);
    c.shade(c.line(22, FLOOR - 2, 28, FLOOR - 2), P.JEAN_H, P.JEAN_S);
    c.shade(c.line(34, FLOOR - 2, 40, FLOOR - 2), P.JEAN_H, P.JEAN_S);

    // =========================================================================
    // 3. PESCOÇO
    // =========================================================================
    c.fill(c.rect(28, 32, 35, 38), P.SKIN_S, P.OL);
    c.shade(c.rect(28, 32, 35, 34), P.SKIN_D, P.SKIN_S);

    // =========================================================================
    // 4. BLUSA DE MOLETOM VERDE UNIFESP (Hoodie)
    // =========================================================================
    // Capuz nas costas / ombros
    const hoodBack = c.poly([
        [17, 39], [22, 34], [28, 35], [36, 35], [42, 34], [47, 39],
        [46, 44], [40, 42], [32, 43], [24, 42], [18, 44]
    ]);
    c.fill(hoodBack, P.HOOD_D, P.OL);
    c.shade(c.poly([[18, 39], [23, 35], [26, 36], [22, 42]]), P.HOOD_S, P.HOOD_D);
    c.shade(c.poly([[46, 39], [41, 35], [38, 36], [42, 42]]), P.HOOD_S, P.HOOD_D);

    // Tronco principal do moletom
    const torso = c.poly([
        [19, 41], [24, 38], [28, 38.5], [36, 38.5], [40, 38], [45, 41],
        [46, 48], [45.5, 56], [44, 59], [20, 59], [18.5, 56], [18, 48]
    ]);
    c.fill(torso, P.HOOD_B, P.OL);

    // Sombreamento do moletom verde UNIFESP
    c.shade(c.poly([[19, 42], [24, 39], [25, 57], [19, 56]]), P.HOOD_L, P.HOOD_B);
    c.shade(c.rect(20, 43, 21, 55), P.HOOD_H, P.HOOD_L);
    c.shade(c.poly([[39, 40], [45, 42], [45, 57], [39, 58]]), P.HOOD_S, P.HOOD_B);
    c.shade(c.rect(43, 44, 45, 56), P.HOOD_D, P.HOOD_S);

    // Gola do moletom
    const collar = c.poly([[27, 38], [32, 42], [37, 38], [35, 40], [32, 43], [29, 40]]);
    c.fill(collar, P.HOOD_D, P.OL);

    // ---------------- BOLSO CANGURU FRONTAL ----------------
    const pocket = c.poly([
        [24, 48], [40, 48],
        [42, 53], [42, 56],
        [22, 56], [22, 53]
    ]);
    c.fill(pocket, P.HOOD_B);
    c.fill(c.line(24, 48, 40, 48), P.HOOD_D);
    c.fill(c.line(22, 53, 24, 48), P.HOOD_D);
    c.fill(c.line(42, 53, 40, 48), P.HOOD_D);
    c.shade(c.poly([[24, 49], [40, 49], [39, 55], [25, 55]]), P.HOOD_S, P.HOOD_B);
    c.shade(c.rect(25, 50, 31, 54), P.HOOD_B, P.HOOD_S);
    c.shade(c.line(26, 51, 30, 51), P.HOOD_L, P.HOOD_B);

    // ---------------- BARRA SANFONADA NA CINTURA ----------------
    c.fill(c.rect(20, 56, 44, 59), P.HOOD_S, P.OL);
    c.shade(c.rect(20, 56, 25, 59), P.HOOD_L, P.HOOD_S);
    c.shade(c.rect(38, 56, 44, 59), P.HOOD_D, P.HOOD_S);
    for (let x = 21; x <= 43; x += 2) {
        c.put(x, 57, P.HOOD_B);
        c.put(x, 58, P.HOOD_D);
    }

    // ---------------- CORDÕES BRANCOS DO CAPUZ (DRAWSTRINGS) ----------------
    c.fill(c.line(28, 40, 27, 47), P.CORD_L);
    c.fill(c.line(29, 41, 28, 47), P.CORD_D);
    c.put(27, 48, P.WHITE); c.put(28, 48, P.STEEL_L);

    c.fill(c.line(34, 40, 35, 47), P.CORD_L);
    c.fill(c.line(35, 41, 36, 47), P.CORD_D);
    c.put(35, 48, P.WHITE); c.put(36, 48, P.STEEL_L);

    // ---------------- BRASÃO ACADÊMICO UNIFESP COM 'U' (PEITO ESQUERDO) ----------------
    // Linha 42: borda superior do brasão
    c.put(40, 42, P.EMBLEM_GOLD); c.put(41, 42, P.EMBLEM_GOLD); c.put(42, 42, P.EMBLEM_GOLD);
    // Linha 43: topo da letra U
    c.put(39, 43, P.EMBLEM_GOLD); c.put(40, 43, P.EMBLEM_WHITE); c.put(41, 43, P.HOOD_D); c.put(42, 43, P.EMBLEM_WHITE); c.put(43, 43, P.EMBLEM_GOLD);
    // Linha 44: curva da letra U
    c.put(39, 44, P.EMBLEM_GOLD); c.put(40, 44, P.EMBLEM_WHITE); c.put(41, 44, P.EMBLEM_WHITE); c.put(42, 44, P.EMBLEM_WHITE); c.put(43, 44, P.EMBLEM_GOLD);
    // Linha 45: base arredondada do brasão
    c.put(40, 45, P.EMBLEM_GOLD); c.put(41, 45, P.EMBLEM_GOLD); c.put(42, 45, P.EMBLEM_GOLD);
    // Linha 46: bico do escudo
    c.put(41, 46, P.EMBLEM_GOLD);

    // =========================================================================
    // 5. BRAÇO DIREITO (MANGA LONGA DE MOLETOM + PUNHO + MÃO)
    // =========================================================================
    const sleeveR = c.poly([
        [43, 40], [48, 43], [50, 48], [49, 56], [45, 56], [43, 48]
    ]);
    c.fill(sleeveR, P.HOOD_B, P.OL);
    c.shade(c.poly([[46, 44], [50, 48], [49, 56], [46, 56]]), P.HOOD_S, P.HOOD_B);
    c.shade(c.line(48, 49, 50, 55), P.HOOD_D, P.HOOD_S);
    c.shade(c.line(44, 42, 46, 44), P.HOOD_L, P.HOOD_B);

    // Punho sanfonado
    c.fill(c.rect(44, 56, 49, 58), P.HOOD_S, P.OL);
    c.shade(c.rect(44, 56, 46, 58), P.HOOD_B, P.HOOD_S);
    c.shade(c.rect(48, 56, 49, 58), P.HOOD_D, P.HOOD_S);

    // Mão direita
    const handR = c.ellipse(47.0, 61.2, 3.2, 3.5);
    c.fill(handR, P.SKIN_B, P.OL);
    c.shade(c.rect(47, 59, 50, 64), P.SKIN_S, P.SKIN_B);
    c.shade(U(c.line(46, 61, 46, 63), c.line(48, 61, 48, 63)), P.SKIN_D, [P.SKIN_B, P.SKIN_S]);

    // =========================================================================
    // 6. CAIXA DE CRISTAL DE CAPTURA (Mão esquerda erguida)
    // =========================================================================
    c.fill(c.rect(3, 23, 15, 34), P.STEEL_M, P.OL);
    c.shade(c.rect(3, 23, 15, 24), P.STEEL_L, P.STEEL_M);
    c.shade(c.rect(3, 23, 4, 34), P.STEEL_L, P.STEEL_M);
    c.shade(c.rect(14, 24, 15, 34), P.STEEL_D, P.STEEL_M);
    c.shade(c.rect(3, 33, 15, 34), P.STEEL_D, P.STEEL_M);
    c.fill(c.line(5, 26, 14, 26), P.STEEL_D);

    // Cristal central facetado
    c.fill(c.poly([[9.5, 26.6], [13, 29.5], [9.5, 33], [6, 29.5]]), P.CRYS_M, P.OL);
    c.shade(c.poly([[9.5, 27.4], [6.8, 29.5], [9.5, 29.5]]), P.CRYS_L, P.CRYS_M);
    c.shade(c.poly([[9.5, 29.8], [12.2, 29.8], [9.5, 32.4]]), P.CRYS_D, P.CRYS_M);
    c.put(9, 29, P.WHITE); c.put(9, 28, P.WHITE);

    // Trilhas de energia do cristal aos 4 cantos
    [[5, 25], [14, 25], [4, 32], [14, 32]].forEach(([x, y]) => c.put(x, y, P.CRYS_L));
    c.fill(c.line(7, 28, 5, 26), P.CRYS_M); c.fill(c.line(12, 28, 14, 26), P.CRYS_M);
    c.fill(c.line(7, 31, 5, 32), P.CRYS_M); c.fill(c.line(12, 31, 14, 32), P.CRYS_M);

    // =========================================================================
    // 7. BRAÇO ESQUERDO (MANGA LONGA DE MOLETOM + PUNHO + MÃO SEGURANDO A CAIXA)
    // =========================================================================
    const sleeveL = U(
        c.cap(21.0, 42, 14.5, 48.5, 4.2, 3.8),
        c.cap(14.5, 48.5, 11.0, 40.0, 3.8, 3.5)
    );
    c.fill(sleeveL, P.HOOD_B, P.OL);
    c.shade(c.poly([[19, 40], [23, 38], [22, 43], [16, 46]]), P.HOOD_L, P.HOOD_B);
    c.shade(c.poly([[13, 47], [18, 52], [14, 52]]), P.HOOD_S, P.HOOD_B);
    c.shade(c.line(13, 50, 16, 48), P.HOOD_D, P.HOOD_S);

    // Punho sanfonado
    c.fill(c.rect(9, 38, 14, 40), P.HOOD_S, P.OL);
    c.shade(c.rect(9, 38, 11, 40), P.HOOD_L, P.HOOD_S);

    // Mão esquerda
    const handL = c.ellipse(11.2, 35.8, 3.8, 3.3);
    c.fill(handL, P.SKIN_B, P.OL);
    c.shade(c.rect(12, 34, 14, 38), P.SKIN_S, P.SKIN_B);
    c.shade(U(c.line(8, 35, 8, 37), c.line(10, 34, 10, 37), c.line(12, 34, 12, 37)), P.SKIN_D, [P.SKIN_B, P.SKIN_S]);

    // =========================================================================
    // 8. CABEÇA E FORMATO DO ROSTO DE CRIANÇA
    // =========================================================================
    c.fill(U(c.ellipse(21.5, 25.5, 2.2, 3.0), c.ellipse(42.5, 25.5, 2.2, 3.0)), P.SKIN_B, P.OL);
    c.put(21, 25, P.SKIN_D); c.put(21, 26, P.SKIN_S);
    c.put(43, 25, P.SKIN_D); c.put(43, 26, P.SKIN_S);

    // Rosto arredondado de criança
    const face = c.poly([
        [22, 17], [42, 17],
        [43.5, 23], [42.5, 28], [39.5, 32], [35.5, 34.5], [28.5, 34.5], [24.5, 32], [21.5, 28], [20.5, 23]
    ]);
    c.fill(face, P.SKIN_B, P.OL);

    // Sombras faciais
    c.shade(c.poly([[39, 21], [43, 23], [42, 30], [37, 34.5], [38, 28]]), P.SKIN_S, P.SKIN_B);
    c.shade(c.rect(27, 33, 37, 34), P.SKIN_S, P.SKIN_B);
    c.shade(c.rect(30, 34, 34, 34), P.SKIN_D, P.SKIN_S);

    // Rubor infantil suave nas bochechas
    c.put(23, 28, P.BLUSH); c.put(24, 28, P.BLUSH); c.put(25, 28, P.BLUSH);
    c.put(24, 29, P.BLUSH);
    c.put(39, 28, P.BLUSH); c.put(40, 28, P.BLUSH); c.put(41, 28, P.BLUSH);
    c.put(40, 29, P.BLUSH);

    // =========================================================================
    // 9. CABELO MARROM ESCURO COM MECHAS E TEXTURA
    // =========================================================================
    const hairPts = [
        [19, 26], [19.5, 22], [18, 17], [19.5, 15], [21, 11],
        [24, 9], [25, 6], [28, 7.5], [30, 5], [33, 4.5], [36, 5],
        [39, 6.5], [42, 9.5], [45, 13], [46, 17],
        [44.5, 22], [45, 26], [43, 26],
        // Franja em mechas dinâmicas sobre a testa
        [43, 21], [41.5, 19], [40, 22.5], [37.5, 19.5], [35, 22],
        [33, 19], [32, 21.5], [31, 19], [28.5, 22], [26.5, 19.5],
        [24, 22.5], [22.5, 19], [21, 21], [21, 26]
    ];
    const hair = c.poly(hairPts);
    c.fill(hair, P.HAIR_B, P.OL);

    // Sombreamento do cabelo marrom escuro
    c.shade(c.poly([[38, 7], [44, 12], [46, 20], [44, 26], [41, 20], [38, 12]]), P.HAIR_S, P.HAIR_B);
    c.shade(c.rect(43, 17, 46, 26), P.HAIR_D, [P.HAIR_B, P.HAIR_S]);
    c.shade(c.rect(18, 17, 21, 26), P.HAIR_S, P.HAIR_B);
    c.shade(c.line(19, 22, 19, 26), P.HAIR_D, P.HAIR_S);

    // Luz nas mechas
    c.shade(c.poly([[23, 9], [28, 6], [32, 8], [28, 13], [24, 13]]), P.HAIR_L, P.HAIR_B);
    c.shade(c.poly([[33, 6], [37, 7], [36, 12], [32, 11]]), P.HAIR_L, P.HAIR_B);
    // Linha de brilho (sheen) no topo
    c.put(27, 8, P.HAIR_H); c.put(28, 8, P.HAIR_H); c.put(29, 8, P.HAIR_H);
    c.put(29, 7, P.HAIR_H); c.put(30, 7, P.HAIR_H); c.put(31, 7, P.HAIR_H);
    c.put(34, 7, P.HAIR_H); c.put(35, 7, P.HAIR_H);

    // Definição das mechas da franja
    c.shade(U(
        c.line(26, 15, 26.5, 19.5),
        c.line(30, 14, 31, 19),
        c.line(34, 14, 33, 19),
        c.line(38, 15, 37.5, 19.5)
    ), P.HAIR_S, [P.HAIR_B, P.HAIR_L]);
    c.shade(U(
        c.line(24, 19, 24, 22),
        c.line(28, 19, 28.5, 22),
        c.line(32, 19, 32, 21.5),
        c.line(35, 19, 35, 22),
        c.line(40, 19, 40, 22.5)
    ), P.HAIR_D, [P.HAIR_B, P.HAIR_S, P.HAIR_L]);

    // =========================================================================
    // 10. ROSTO DETALHADO DE CRIANÇA (OLHOS EXPRESSIVOS ANIME, BOCA E NARIZ)
    // =========================================================================
    // Sobrancelhas animadas e amigáveis de treinador
    c.fill(c.poly([[24, 20.5], [28, 20], [28, 21], [24, 21.5]]), P.HAIR_D);
    c.fill(c.poly([[36, 20], [40, 20.5], [40, 21.5], [36, 21]]), P.HAIR_D);

    // Dobra da pálpebra superior sutil
    c.put(26, 21, P.SKIN_S); c.put(27, 21, P.SKIN_S);
    c.put(37, 21, P.SKIN_S); c.put(38, 21, P.SKIN_S);

    // ---------------- OLHO ESQUERDO (Estilo Ken Sugimori GBA) ----------------
    // Linha superior dos cílios (curva elegante)
    c.fill(c.line(24, 22, 28, 22), P.EYE_BLACK);
    c.put(24, 23, P.EYE_BLACK);
    // Esclera apenas no canto externo
    c.put(24, 24, P.EYE_WHITE); c.put(24, 25, P.EYE_WHITE);
    // Íris grande e expressiva
    c.put(25, 23, P.WHITE);         // Brilho catchlight superior esquerdo!
    c.put(26, 23, P.EYE_BLACK);     // Pupila
    c.put(27, 23, P.EYE_IRIS_D);    // Íris castanha
    c.put(28, 23, P.EYE_BLACK);     // Canto do olho

    c.put(25, 24, P.EYE_IRIS_D);
    c.put(26, 24, P.EYE_BLACK);     // Centro da pupila
    c.put(27, 24, P.EYE_IRIS_D);
    c.put(28, 24, P.EYE_IRIS_D);

    c.put(25, 25, P.EYE_IRIS_L);    // Realce âmbar quente
    c.put(26, 25, P.EYE_IRIS_L);
    c.put(27, 25, P.EYE_IRIS_L);
    c.put(28, 25, P.SKIN_B);

    // ---------------- OLHO DIREITO (Estilo Ken Sugimori GBA) ----------------
    // Linha superior dos cílios
    c.fill(c.line(36, 22, 40, 22), P.EYE_BLACK);
    c.put(40, 23, P.EYE_BLACK);
    // Esclera apenas no canto externo
    c.put(40, 24, P.EYE_WHITE); c.put(40, 25, P.EYE_WHITE);
    // Íris grande e expressiva
    c.put(36, 23, P.EYE_BLACK);     // Canto do olho
    c.put(37, 23, P.WHITE);         // Brilho catchlight superior esquerdo!
    c.put(38, 23, P.EYE_BLACK);     // Pupila
    c.put(39, 23, P.EYE_IRIS_D);    // Íris castanha

    c.put(36, 24, P.EYE_IRIS_D);
    c.put(37, 24, P.EYE_IRIS_D);
    c.put(38, 24, P.EYE_BLACK);     // Centro da pupila
    c.put(39, 24, P.EYE_IRIS_D);

    c.put(36, 25, P.SKIN_B);
    c.put(37, 25, P.EYE_IRIS_L);    // Realce âmbar quente
    c.put(38, 25, P.EYE_IRIS_L);
    c.put(39, 25, P.EYE_IRIS_L);

    // ---------------- NARIZ DE CRIANÇA (Delicado e limpo) ----------------
    c.put(32, 28, P.SKIN_D);

    // ---------------- SORRISO AMIGÁVEL E CONFIANTE DE CRIANÇA ----------------
    // Sorriso limpo em linha nítida e expressiva
    c.put(29, 31, P.MOUTH_D);
    c.put(30, 32, P.MOUTH_D);
    c.put(31, 32, P.MOUTH_D);
    c.put(32, 32, P.MOUTH_D);
    c.put(33, 32, P.MOUTH_D);
    c.put(34, 32, P.MOUTH_D);
    c.put(35, 31, P.MOUTH_D);
    // Sombra sutil sob o sorriso
    c.put(32, 33, P.SKIN_S);

    // =========================================================================
    // 11. CONTORNO EXTERNO, FAÍSCAS DE ENERGIA E SOMBRA NO CHÃO
    // =========================================================================
    c.outerOutline(P.OL);

    // Faíscas mágicas de energia ciano saindo da caixa de captura
    [[1, 22], [18, 24], [9, 19], [0, 28], [17, 30]].forEach(([x, y]) => {
        c.put(x, y, P.CRYS_L);
        c.put(x - 1, y, P.CRYS_M); c.put(x + 1, y, P.CRYS_M);
        c.put(x, y - 1, P.CRYS_M); c.put(x, y + 1, P.CRYS_M);
    });

    // Sombra elíptica sob os pés
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
        const dx = (x + 0.5 - 32) / 21, dy = (y + 0.5 - (FLOOR + 4.8)) / 2.3;
        if (dx * dx + dy * dy <= 1 && c.get(x, y) === -1) c.put(x, y, P.SHADOW);
    }

    return c;
}

if (require.main === module) {
    const outDir = path.resolve(__dirname, 'out');
    fs.mkdirSync(outDir, { recursive: true });
    const img = build().toImage();
    save(path.join(outDir, 'battle_native.png'), img);
    save(path.join(outDir, 'battle_x8.png'), upscale(flatten(img, [120, 160, 120]), 8));
    console.log('Battle sprite build ok');
}

module.exports = { build, palette, P };
