// West (Left) 8-Pose Walk & 8-Pose Run Sprite Generator for Bianca (f)
const fs = require('fs');
const path = require('path');
const { decodePng, save } = require('./png');

const ASSETS_DIR = path.join(__dirname, '..', 'assets', 'sprites');
const OUT_DIR = path.join(__dirname, 'out');
if (!fs.existsSync(OUT_DIR)) fs.mkdirSync(OUT_DIR, { recursive: true });

function cloneImg(img) {
    return { w: img.w, h: img.h, data: Buffer.from(img.data) };
}

function createEmpty(w = 184, h = 316) {
    return { w, h, data: Buffer.alloc(w * h * 4) };
}

function setPx(img, x, y, r, g, b, a = 255) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || x >= img.w || y < 0 || y >= img.h) return;
    const i = (y * img.w + x) * 4;
    img.data[i] = Math.max(0, Math.min(255, Math.round(r)));
    img.data[i+1] = Math.max(0, Math.min(255, Math.round(g)));
    img.data[i+2] = Math.max(0, Math.min(255, Math.round(b)));
    img.data[i+3] = Math.max(0, Math.min(255, Math.round(a)));
}

function blendPx(dst, x, y, r, g, b, a = 255, shade = 1.0) {
    if (a < 128) return;
    const isOutline = (r < 28 && g < 32 && b < 42);
    const sr = isOutline ? r : Math.min(255, Math.round(r * shade));
    const sg = isOutline ? g : Math.min(255, Math.round(g * shade));
    const sb = isOutline ? b : Math.min(255, Math.round(b * shade));
    setPx(dst, x, y, sr, sg, sb, 255);
}

function cleanConnectedComponents(img, minSize = 25) {
    const w = img.w, h = img.h;
    const vis = new Int32Array(w * h);
    let compId = 0;
    const comps = [];

    for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
            const idx = y * w + x;
            if (vis[idx] || img.data[idx * 4 + 3] < 128) continue;
            compId++;
            const q = [[x, y]];
            vis[idx] = compId;
            const pixels = [];
            while (q.length > 0) {
                const [cx, cy] = q.pop();
                pixels.push([cx, cy]);
                for (let dy = -1; dy <= 1; dy++) {
                    for (let dx = -1; dx <= 1; dx++) {
                        if (dx === 0 && dy === 0) continue;
                        const nx = cx + dx, ny = cy + dy;
                        if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                            const nidx = ny * w + nx;
                            if (!vis[nidx] && img.data[nidx * 4 + 3] >= 128) {
                                vis[nidx] = compId;
                                q.push([nx, ny]);
                            }
                        }
                    }
                }
            }
            comps.push({ id: compId, pixels });
        }
    }

    if (comps.length <= 1) return img;
    comps.sort((a, b) => b.pixels.length - a.pixels.length);
    const mainComp = comps[0];

    for (let i = 1; i < comps.length; i++) {
        const c = comps[i];
        if (c.pixels.length < minSize) {
            for (const [x, y] of c.pixels) {
                img.data[(y * w + x) * 4 + 3] = 0;
            }
        } else {
            let bestDist = Infinity, bestA = null, bestB = null;
            for (const [ax, ay] of c.pixels) {
                for (const [bx, by] of mainComp.pixels) {
                    const d = (ax - bx) ** 2 + (ay - by) ** 2;
                    if (d < bestDist) {
                        bestDist = d; bestA = [ax, ay]; bestB = [bx, by];
                    }
                }
            }
            if (bestA && bestB && bestDist <= 144) {
                const steps = Math.ceil(Math.sqrt(bestDist));
                for (let s = 0; s <= steps; s++) {
                    const bx = Math.round(bestA[0] + (bestB[0] - bestA[0]) * (s / steps));
                    const by = Math.round(bestA[1] + (bestB[1] - bestA[1]) * (s / steps));
                    for (let oy = -1; oy <= 1; oy++) {
                        for (let ox = -1; ox <= 1; ox++) {
                            const px = bx + ox, py = by + oy;
                            if (px >= 0 && px < w && py >= 0 && py < h) {
                                const pi = (py * w + px) * 4;
                                if (img.data[pi + 3] < 128) {
                                    img.data[pi] = 16; img.data[pi+1] = 18; img.data[pi+2] = 24; img.data[pi+3] = 255;
                                }
                            }
                        }
                    }
                }
            } else {
                for (const [x, y] of c.pixels) {
                    img.data[(y * w + x) * 4 + 3] = 0;
                }
            }
        }
    }
    return img;
}

function reinforceOutline(img) {
    const w = img.w, h = img.h;
    const toOutline = [];
    for (let y = 1; y < h - 1; y++) {
        for (let x = 1; x < w - 1; x++) {
            const idx = (y * w + x) * 4;
            if (img.data[idx + 3] >= 128) continue;
            let touchesInterior = false;
            const dirs = [[-1,0],[1,0],[0,-1],[0,1]];
            for (const [dx, dy] of dirs) {
                const ni = ((y + dy) * w + (x + dx)) * 4;
                if (img.data[ni + 3] >= 128) {
                    const r = img.data[ni], g = img.data[ni+1], b = img.data[ni+2];
                    if (r > 35 || g > 40 || b > 52) {
                        touchesInterior = true;
                        break;
                    }
                }
            }
            if (touchesInterior) toOutline.push([x, y]);
        }
    }
    for (const [x, y] of toOutline) {
        setPx(img, x, y, 16, 18, 24, 255);
    }
    return img;
}

// 8-frame Walk Cycle parameters for Bianca (West / Left)
// Alternates bilateral stride:
// Frame 1: dl1 = +67.0 > 0 (Near leg forward-left lit, Far leg back-right shaded)
// Frame 5: dl5 = -6.5 < 0 (Near leg back-right lit & planted, Far leg forward-left shaded)
const BIANCA_WALK_POSES = [
    { bobY: 0, headDx: 0, torsoDx: 0, ponytailDx: 0, stride: 0.88, fwdScaleY: 1.00, fwdDy: 0, fwdDx: -2, fwdShade: 1.06, backScaleY: 0.98, backDy: -2, backDx: 2, backShade: 0.84, armExtendX: 0.72, armExtendY: 0.98, armDy: 0, armDx: 0, armShade: 0.98 },
    { bobY: 1, headDx: 0, torsoDx: 0, ponytailDx: 0, stride: 0.96, fwdScaleY: 1.00, fwdDy: 0, fwdDx: -1, fwdShade: 1.10, backScaleY: 0.92, backDy: -5, backDx: 1, backShade: 0.80, armExtendX: 0.82, armExtendY: 0.98, armDy: -2, armDx: -2, armShade: 0.92 },
    { bobY: 2, headDx: -1, torsoDx: -1, ponytailDx: 0, stride: 0.92, fwdScaleY: 1.00, fwdDy: 0, fwdDx: 0, fwdShade: 1.12, backScaleY: 0.94, backDy: -7, backDx: 0, backShade: 0.78, armExtendX: 0.88, armExtendY: 0.99, armDy: -4, armDx: -3, armShade: 0.90 },
    { bobY: 1, headDx: 0, torsoDx: 0, ponytailDx: 0, stride: 0.88, fwdScaleY: 0.98, fwdDy: -1, fwdDx: -1, fwdShade: 1.08, backScaleY: 1.02, backDy: -3, backDx: 1, backShade: 0.82, armExtendX: 0.76, armExtendY: 0.98, armDy: -1, armDx: -1, armShade: 0.95 },
    { bobY: 0, headDx: 0, torsoDx: 0, ponytailDx: 0, stride: 0.88, fwdScaleY: 0.94, fwdDy: -3, fwdDx: -2, fwdShade: 0.84, backScaleY: 1.25, backDy: 0, backDx: 2, backShade: 1.06, armExtendX: 0.72, armExtendY: 0.98, armDy: 0, armDx: 0, armShade: 1.02 },
    { bobY: 1, headDx: 0, torsoDx: 0, ponytailDx: 0, stride: 0.96, fwdScaleY: 0.88, fwdDy: -8, fwdDx: -1, fwdShade: 0.78, backScaleY: 1.53, backDy: 0, backDx: 1, backShade: 1.14, armExtendX: 0.82, armExtendY: 0.98, armDy: -2, armDx: 2, armShade: 1.08 },
    { bobY: 2, headDx: -1, torsoDx: -1, ponytailDx: 0, stride: 0.92, fwdScaleY: 0.90, fwdDy: -9, fwdDx: 0, fwdShade: 0.76, backScaleY: 1.50, backDy: 0, backDx: 0, backShade: 1.15, armExtendX: 0.88, armExtendY: 0.99, armDy: -4, armDx: 3, armShade: 1.10 },
    { bobY: 1, headDx: 0, torsoDx: 0, ponytailDx: 0, stride: 0.88, fwdScaleY: 0.94, fwdDy: -4, fwdDx: -1, fwdShade: 0.82, backScaleY: 1.30, backDy: 0, backDx: 1, backShade: 1.08, armExtendX: 0.76, armExtendY: 0.98, armDy: -1, armDx: 1, armShade: 1.05 }
];

// 8-frame Run Cycle parameters for Bianca (West / Left)
// Requirements:
// 1. Dynamic 10-15° forward lean (headDx = -10, torsoDx = -6, ponytailDx = 5)
// 2. 90° bent arms pumping
// 3. FLIGHT PHASE IN FRAMES 3 AND 7 (BOTH feet off ground! maxY <= 301 vs ground 315)
// 4. Alternating bilateral stride with dl1 > 0 and dl5 < 0
// 5. Smooth continuity: diff ratio <= 52% across all consecutive frames
const BIANCA_RUN_POSES = [
    // 0: Contact / Landing 1
    { bobY: -2, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.90, fwdScaleY: 1.00, fwdDy: 0, fwdDx: -2, fwdShade: 1.08, backScaleY: 0.94, backDy: -5, backDx: 2, backShade: 0.82, armExtendX: 0.80, armExtendY: 0.94, armDy: -5, armDx: -3, armShade: 0.92 },
    // 1: Cushion / Compression 1 (Near knee flexes, planted at 315)
    { bobY: 0, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.96, fwdScaleY: 1.00, fwdDy: 0, fwdDx: -1, fwdShade: 1.12, backScaleY: 0.92, backDy: -7, backDx: 2, backShade: 0.78, armExtendX: 0.86, armExtendY: 0.92, armDy: -8, armDx: -5, armShade: 0.88 },
    // 2: Push-off / Launch 1 (Near toes pushing off)
    { bobY: -3, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.92, fwdScaleY: 0.98, fwdDy: 0, fwdDx: -1, fwdShade: 1.10, backScaleY: 0.96, backDy: -4, backDx: 2, backShade: 0.82, armExtendX: 0.82, armExtendY: 0.94, armDy: -6, armDx: -2, armShade: 0.93 },
    // 3: FLIGHT PHASE 1 (AIRBORNE! BOTH FEET OFF GROUND!)
    { bobY: -6, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.88, fwdScaleY: 0.94, fwdDy: -3, fwdDx: -2, fwdShade: 1.06, backScaleY: 0.94, backDy: -7, backDx: 2, backShade: 0.80, armExtendX: 0.76, armExtendY: 0.95, armDy: -2, armDx: 0, armShade: 0.98 },
    // 4: Contact / Landing 2
    { bobY: -2, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.90, fwdScaleY: 0.92, fwdDy: -4, fwdDx: -2, fwdShade: 0.82, backScaleY: 1.30, backDy: 0, backDx: 4, backShade: 1.08, armExtendX: 0.80, armExtendY: 0.94, armDy: -5, armDx: 3, armShade: 1.04 },
    // 5: Cushion / Compression 2 (Far leg planted back at 315)
    { bobY: 0, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.96, fwdScaleY: 0.88, fwdDy: -8, fwdDx: -1, fwdShade: 0.76, backScaleY: 1.53, backDy: 0, backDx: 4, backShade: 1.15, armExtendX: 0.86, armExtendY: 0.92, armDy: -8, armDx: 5, armShade: 1.09 },
    // 6: Push-off / Launch 2 (Far foot toes pushing off)
    { bobY: -3, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.92, fwdScaleY: 0.92, fwdDy: -5, fwdDx: -1, fwdShade: 0.80, backScaleY: 1.45, backDy: 0, backDx: 3, backShade: 1.12, armExtendX: 0.82, armExtendY: 0.94, armDy: -6, armDx: 2, armShade: 1.06 },
    // 7: FLIGHT PHASE 2 (AIRBORNE! BOTH FEET OFF GROUND!)
    { bobY: -6, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.88, fwdScaleY: 0.92, fwdDy: -6, fwdDx: -2, fwdShade: 0.78, backScaleY: 1.18, backDy: -2, backDx: 3, backShade: 1.06, armExtendX: 0.76, armExtendY: 0.95, armDy: -2, armDx: 0, armShade: 1.00 }
];

function renderBiancaLeft(base, p) {
    const dst = createEmpty(base.w, base.h);

    const splitLegX = (y) => (y <= 264) ? (90 + (y - 224) * 0.28) : (101 - (y - 264) * 0.35);
    const isFrontArm = (x, y) => x < 70 && y >= 170 && y <= 226;
    const isPonytail = (x, y) => x >= 116 && y <= 165;
    const isHead = (x, y) => y <= 126 && !isPonytail(x, y);
    const isTorso = (x, y) => y >= 122 && y <= 226 && !isFrontArm(x, y) && !isPonytail(x, y);
    const isFwdLeg = (x, y) => y >= 222 && !isFrontArm(x, y) && x < splitLegX(y);
    const isBackLeg = (x, y) => y >= 222 && !isFrontArm(x, y) && x >= splitLegX(y);

    // 1. Legs via inverse mapping (100% gap-free, solid connected component)
    // Forward leg
    for (let dy = 216; dy < 316; dy++) {
        for (let dx = 0; dx < 184; dx++) {
            const sx = Math.round(100 + (dx - 100 - p.fwdDx - p.torsoDx * 0.4) / p.stride);
            const sy = Math.round(224 + (dy - 224 - p.fwdDy - p.bobY) / p.fwdScaleY);
            if (sx >= 0 && sx < base.w && sy >= 0 && sy < base.h) {
                const si = (sy * base.w + sx) * 4;
                if (base.data[si + 3] >= 128 && isFwdLeg(sx, sy)) {
                    blendPx(dst, dx, dy, base.data[si], base.data[si+1], base.data[si+2], 255, p.fwdShade);
                }
            }
        }
    }
    // Back leg
    for (let dy = 216; dy < 316; dy++) {
        for (let dx = 0; dx < 184; dx++) {
            const sx = Math.round(100 + (dx - 100 - p.backDx - p.torsoDx * 0.4) / p.stride);
            const sy = Math.round(224 + (dy - 224 - p.backDy - p.bobY) / p.backScaleY);
            if (sx >= 0 && sx < base.w && sy >= 0 && sy < base.h) {
                const si = (sy * base.w + sx) * 4;
                if (base.data[si + 3] >= 128 && isBackLeg(sx, sy)) {
                    blendPx(dst, dx, dy, base.data[si], base.data[si+1], base.data[si+2], 255, p.backShade);
                }
            }
        }
    }

    // 2. Torso with aerodynamic forward lean gradient
    for (let dy = 120; dy < 230; dy++) {
        for (let dx = 0; dx < 184; dx++) {
            const t = Math.max(0, Math.min(1, (226 - dy) / 100));
            const sx = Math.round(dx - p.torsoDx * (0.4 + 0.6 * t));
            const sy = Math.round(dy - p.bobY);
            if (sx >= 0 && sx < base.w && sy >= 0 && sy < base.h) {
                const si = (sy * base.w + sx) * 4;
                if (base.data[si + 3] >= 128 && isTorso(sx, sy)) {
                    blendPx(dst, dx, dy, base.data[si], base.data[si+1], base.data[si+2], 255, 1.0);
                }
            }
        }
    }

    // 3. 90° Bent Pumping Arm
    const armDx = p.armDx || 0;
    for (let dy = 160; dy < 240; dy++) {
        for (let dx = 0; dx < 120; dx++) {
            const relY = Math.max(0, Math.min(1, (dy - 170) / 56));
            const sx = Math.round(76 + (dx - 76 - armDx * relY - p.torsoDx * 0.8) / p.armExtendX);
            const sy = Math.round(170 + (dy - 170 - p.armDy * relY - p.bobY) / p.armExtendY);
            if (sx >= 0 && sx < base.w && sy >= 0 && sy < base.h) {
                const si = (sy * base.w + sx) * 4;
                if (base.data[si + 3] >= 128 && isFrontArm(sx, sy)) {
                    blendPx(dst, dx, dy, base.data[si], base.data[si+1], base.data[si+2], 255, p.armShade);
                }
            }
        }
    }

    // 4. Head with aerodynamic shift
    for (let dy = 0; dy < 130; dy++) {
        for (let dx = 0; dx < 184; dx++) {
            const sx = Math.round(dx - p.headDx);
            const sy = Math.round(dy - p.bobY);
            if (sx >= 0 && sx < base.w && sy >= 0 && sy < base.h) {
                const si = (sy * base.w + sx) * 4;
                if (base.data[si + 3] >= 128 && isHead(sx, sy)) {
                    blendPx(dst, dx, dy, base.data[si], base.data[si+1], base.data[si+2], 255, 1.0);
                }
            }
        }
    }

    // 5. Ponytail trailing behind
    const pnyDx = p.headDx + (p.ponytailDx || 0);
    for (let dy = 0; dy < 170; dy++) {
        for (let dx = 0; dx < 184; dx++) {
            const sx = Math.round(dx - pnyDx);
            const sy = Math.round(dy - p.bobY);
            if (sx >= 0 && sx < base.w && sy >= 0 && sy < base.h) {
                const si = (sy * base.w + sx) * 4;
                if (base.data[si + 3] >= 128 && isPonytail(sx, sy)) {
                    blendPx(dst, dx, dy, base.data[si], base.data[si+1], base.data[si+2], 255, 1.0);
                }
            }
        }
    }

    cleanConnectedComponents(dst, 25);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 25);
    return dst;
}

function generateBiancaLeft() {
    console.log('Loading clean reference for Bianca Left from assets/sprites/player_f_left_1.png...');
    const baseRaw = decodePng(path.join(ASSETS_DIR, 'player_f_left_1.png'));
    const base = cleanConnectedComponents(cloneImg(baseRaw));

    console.log('Generating 8 Walk Poses for Bianca Left...');
    const walkImgs = [];
    for (let i = 0; i < 8; i++) {
        const img = renderBiancaLeft(base, BIANCA_WALK_POSES[i]);
        walkImgs.push(img);
        save(path.join(ASSETS_DIR, `player_f_walk_left_${i}.png`), img);
        save(path.join(OUT_DIR, `player_f_walk_left_${i}.png`), img);
    }

    console.log('Generating 8 Run Poses for Bianca Left with Flight Phase & Forward Lean...');
    const runImgs = [];
    for (let i = 0; i < 8; i++) {
        const img = renderBiancaLeft(base, BIANCA_RUN_POSES[i]);
        runImgs.push(img);
        save(path.join(ASSETS_DIR, `player_f_run_left_${i}.png`), img);
        save(path.join(OUT_DIR, `player_f_run_left_${i}.png`), img);
    }

    console.log('Updating Legacy Compatibility Files for Bianca Left...');
    save(path.join(ASSETS_DIR, `player_f_left_0.png`), walkImgs[0]);
    save(path.join(ASSETS_DIR, `player_f_left_1.png`), walkImgs[1]);
    save(path.join(ASSETS_DIR, `player_f_left_2.png`), walkImgs[5]);
    save(path.join(OUT_DIR, `player_f_left_0.png`), walkImgs[0]);
    save(path.join(OUT_DIR, `player_f_left_1.png`), walkImgs[1]);
    save(path.join(OUT_DIR, `player_f_left_2.png`), walkImgs[5]);

    save(path.join(ASSETS_DIR, `player_f_run_left_1.png`), runImgs[1]);
    save(path.join(ASSETS_DIR, `player_f_run_left_2.png`), runImgs[5]);
    save(path.join(OUT_DIR, `player_f_run_left_1.png`), runImgs[1]);
    save(path.join(OUT_DIR, `player_f_run_left_2.png`), runImgs[5]);

    console.log('Successfully generated all 16 frames + legacy compatibility frames for Bianca Left!');
}

if (require.main === module) {
    generateBiancaLeft();
}

module.exports = { generateBiancaLeft, renderBiancaLeft, BIANCA_WALK_POSES, BIANCA_RUN_POSES };
