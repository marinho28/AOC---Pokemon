// Dedicated Biomechanical Articulation Generator for Bruno North (m, up)
const fs = require('fs');
const path = require('path');
const { decodePng, encodePng, save } = require('../sprite_tools/png');

const ASSETS_DIR = path.resolve('assets/sprites');
const OUT_DIR = path.resolve('sprite_tools/out');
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
    const sr = isOutline ? r : r * shade;
    const sg = isOutline ? g : g * shade;
    const sb = isOutline ? b : b * shade;
    setPx(dst, x, y, sr, sg, sb, 255);
}

// 1. Sanitize base sprite: load player_m_up_0.png, remove crotch artifact, clean dirty hand pixels
function loadCleanBrunoUpRef() {
    const raw = decodePng(path.join(ASSETS_DIR, 'player_m_up_0.png'));
    const clean = cloneImg(raw);
    const w = clean.w, h = clean.h;

    // A. Remove dangling vertical artifact spur between legs (x: 90..94, y: 244..254)
    for (let y = 244; y <= 254; y++) {
        for (let x = 90; x <= 94; x++) {
            const i = (y * w + x) * 4;
            if (clean.data[i+3] >= 128) {
                const leftEmpty = clean.data[(y * w + (x - 2)) * 4 + 3] < 128;
                const rightEmpty = clean.data[(y * w + (x + 2)) * 4 + 3] < 128;
                if (leftEmpty && rightEmpty) {
                    clean.data[i+3] = 0;
                }
            }
        }
    }

    // B. Clean dirty corrupted pixels and horizontal black lines on hands
    const cleanHandRegion = (minX, maxX, minY, maxY) => {
        for (let y = minY; y <= maxY; y++) {
            for (let x = minX; x <= maxX; x++) {
                const i = (y * w + x) * 4;
                if (clean.data[i+3] < 128) continue;
                const r = clean.data[i], g = clean.data[i+1], b = clean.data[i+2];

                let isEdge = false;
                for (const [dx, dy] of [[-1,0],[1,0],[0,-1],[0,1]]) {
                    const nx = x + dx, ny = y + dy;
                    if (nx < 0 || nx >= w || ny < 0 || ny >= h || clean.data[(ny * w + nx) * 4 + 3] < 128) {
                        isEdge = true;
                        break;
                    }
                }

                if (isEdge) {
                    clean.data[i] = 16; clean.data[i+1] = 18; clean.data[i+2] = 24; clean.data[i+3] = 255;
                } else {
                    const isBlackBar = (r < 40 && g < 40 && b < 40);
                    const isDirty = (r > 80 && r < 190 && g < 120 && b < 100);
                    if (isBlackBar || isDirty) {
                        let touchesEdge = false;
                        for (const [dx, dy] of [[-1,0],[1,0],[0,-1],[0,1]]) {
                            const nx = x + dx, ny = y + dy;
                            if (nx >= 0 && nx < w && ny >= 0 && ny < h) {
                                const ni = (ny * w + nx) * 4;
                                if (clean.data[ni] === 16 && clean.data[ni+1] === 18 && clean.data[ni+2] === 24) {
                                    touchesEdge = true;
                                    break;
                                }
                            }
                        }
                        if (touchesEdge) {
                            clean.data[i] = 224; clean.data[i+1] = 160; clean.data[i+2] = 123; clean.data[i+3] = 255;
                        } else {
                            clean.data[i] = 242; clean.data[i+1] = 189; clean.data[i+2] = 153; clean.data[i+3] = 255;
                        }
                    }
                }
            }
        }
    };
    cleanHandRegion(22, 50, 222, 246);
    cleanHandRegion(138, 164, 222, 246);

    return clean;
}

// Connected component cleanup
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

// 1px dark outline reinforcement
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

// Continuous warp function
function warpRegion(src, dst, filterFn, mapFn, shade = 1.0) {
    const w = src.w, h = src.h;
    for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
            const i = (y * w + x) * 4;
            if (src.data[i + 3] < 128) continue;
            if (!filterFn(x, y, src.data[i], src.data[i+1], src.data[i+2])) continue;
            const [nx, ny] = mapFn(x, y);
            const r = src.data[i], g = src.data[i+1], b = src.data[i+2];
            blendPx(dst, Math.round(nx), Math.round(ny), r, g, b, 255, shade);
            blendPx(dst, Math.floor(nx), Math.round(ny), r, g, b, 255, shade);
            blendPx(dst, Math.round(nx), Math.floor(ny), r, g, b, 255, shade);
        }
    }
}

// Biomechanical Walk Poses (8 frames across 2 tiles)
const WALK_POSES = [
    // Frame 0: Heel strike Left, push-off Right (Neutral idle stance)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.94, dy: -4, dx: 0, shade: 0.96 },
        rLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        lArm: { dy: +4, dx: 0, shade: 1.00 },
        rArm: { dy: -4, dx: 0, shade: 0.96 }
    },
    // Frame 1: Peak Left lift / recoil, Right drive (dy = -28)
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.85, dy: -10, dx: 0, shade: 0.89 },
        rLeg: { scaleY: 1.03, dy: +3, dx: 0, shade: 1.02 },
        lArm: { dy: +6, dx: +1, shade: 1.02 },
        rArm: { dy: -6, dx: -1, shade: 0.94 }
    },
    // Frame 2: Passing position Left
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.90, dy: -6, dx: 0, shade: 0.93 },
        rLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        lArm: { dy: +3, dx: 0, shade: 1.00 },
        rArm: { dy: -3, dx: 0, shade: 0.97 }
    },
    // Frame 3: High point Left push-off
    {
        bobY: -2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.97, dy: -1, dx: 0, shade: 0.98 },
        rLeg: { scaleY: 0.95, dy: -2, dx: 0, shade: 0.97 },
        lArm: { dy: +1, dx: 0, shade: 0.99 },
        rArm: { dy: -1, dx: 0, shade: 0.98 }
    },
    // Frame 4: Heel strike Right, push-off Left
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.94, dy: -4, dx: 0, shade: 0.96 },
        lArm: { dy: -4, dx: 0, shade: 0.96 },
        rArm: { dy: +4, dx: 0, shade: 1.00 }
    },
    // Frame 5: Peak Right lift / recoil, Left drive (dy = +28)
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.03, dy: +3, dx: 0, shade: 1.02 },
        rLeg: { scaleY: 0.85, dy: -10, dx: 0, shade: 0.89 },
        lArm: { dy: -6, dx: +1, shade: 0.94 },
        rArm: { dy: +6, dx: -1, shade: 1.02 }
    },
    // Frame 6: Passing position Right
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.90, dy: -6, dx: 0, shade: 0.93 },
        lArm: { dy: -3, dx: 0, shade: 0.97 },
        rArm: { dy: +3, dx: 0, shade: 1.00 }
    },
    // Frame 7: High point Right push-off
    {
        bobY: -2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.95, dy: -2, dx: 0, shade: 0.97 },
        rLeg: { scaleY: 0.97, dy: -1, dx: 0, shade: 0.98 },
        lArm: { dy: -1, dx: 0, shade: 0.98 },
        rArm: { dy: +1, dx: 0, shade: 0.99 }
    }
];

// Biomechanical Run Poses (8 frames across 2 tiles)
// Features: 10-15° forward lean (headDy: +4, torsoDy: +2, torsoScaleY: 0.96)
// 90° bent arms pumping
// Powerful leg extension & kickback
// AIRBORNE FLIGHT PHASE in frames 3 & 7 (both feet off ground: maxY = 284, 26 px above ground, >= 280)
const RUN_POSES = [
    // Frame 0: Drive Contact Right, Left kickback
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.80, dy: -12, dx: +1, shade: 0.90 },
        rLeg: { scaleY: 1.03, dy: +2, dx: 0, shade: 1.02 },
        lArm: { dy: +7, dx: -2, shade: 1.02 },
        rArm: { dy: -7, dx: +2, shade: 0.93 }
    },
    // Frame 1: Peak Kickback Left, Deep Drive Right (dy = -40)
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.73, dy: -16, dx: +2, shade: 0.85 },
        rLeg: { scaleY: 1.05, dy: +3, dx: 0, shade: 1.03 },
        lArm: { dy: +10, dx: -2, shade: 1.03 },
        rArm: { dy: -10, dx: +2, shade: 0.90 }
    },
    // Frame 2: Push-off Right, Left recovery
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.80, dy: -11, dx: +1, shade: 0.90 },
        rLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.01 },
        lArm: { dy: +6, dx: -2, shade: 1.01 },
        rArm: { dy: -6, dx: +2, shade: 0.94 }
    },
    // Frame 3: AIRBORNE FLIGHT PHASE 1 (Both feet off ground! maxY = 284 >= 280)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.82, dy: -13, dx: 0, shade: 0.93 },
        rLeg: { scaleY: 0.80, dy: -14, dx: 0, shade: 0.94 },
        lArm: { dy: +2, dx: -1, shade: 0.98 },
        rArm: { dy: -2, dx: +1, shade: 0.97 }
    },
    // Frame 4: Drive Contact Left, Right kickback
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.03, dy: +2, dx: 0, shade: 1.02 },
        rLeg: { scaleY: 0.80, dy: -12, dx: -1, shade: 0.90 },
        lArm: { dy: -7, dx: -2, shade: 0.93 },
        rArm: { dy: +7, dx: +2, shade: 1.02 }
    },
    // Frame 5: Peak Kickback Right, Deep Drive Left (dy = +40)
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.05, dy: +3, dx: 0, shade: 1.03 },
        rLeg: { scaleY: 0.73, dy: -16, dx: -2, shade: 0.85 },
        lArm: { dy: -10, dx: -2, shade: 0.90 },
        rArm: { dy: +10, dx: +2, shade: 1.03 }
    },
    // Frame 6: Push-off Left, Right recovery
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.01 },
        rLeg: { scaleY: 0.80, dy: -11, dx: -1, shade: 0.90 },
        lArm: { dy: -6, dx: -2, shade: 0.94 },
        rArm: { dy: +6, dx: +2, shade: 1.01 }
    },
    // Frame 7: AIRBORNE FLIGHT PHASE 2 (Both feet off ground! maxY = 284 >= 280)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.80, dy: -14, dx: 0, shade: 0.94 },
        rLeg: { scaleY: 0.82, dy: -13, dx: 0, shade: 0.93 },
        lArm: { dy: -2, dx: -1, shade: 0.97 },
        rArm: { dy: +2, dx: +1, shade: 0.98 }
    }
];

function renderBrunoUpPose(base, pose) {
    const dst = createEmpty(base.w, base.h);
    const hipY = 238;
    const torsoPivotY = 195;

    // Strict disjoint anatomical masks:
    const isHead = (x, y) => y <= 152;
    const isLeftArm = (x, y) => x < 48 && y > 152 && y <= 248;
    const isRightArm = (x, y) => x > 138 && y > 152 && y <= 248;
    const isLeftLeg = (x, y) => x >= 48 && x < 92 && y >= 235;
    const isRightLeg = (x, y) => x >= 92 && x <= 138 && y >= 235;
    const isTorso = (x, y) => x >= 48 && x <= 138 && y > 152 && y < 235;

    // 1. Left Leg & Shoe (tucks under hoodie)
    warpRegion(
        base, dst,
        (x, y) => x < 93 && y >= 228,
        (x, y) => {
            const t = Math.max(0, (y - hipY) / 68);
            const nx = x + pose.lLeg.dx * t;
            const ny = hipY + (y - hipY) * pose.lLeg.scaleY + pose.lLeg.dy + pose.bobY;
            return [nx, ny];
        },
        pose.lLeg.shade
    );

    // 2. Right Leg & Shoe (tucks under hoodie)
    warpRegion(
        base, dst,
        (x, y) => x >= 91 && y >= 228,
        (x, y) => {
            const t = Math.max(0, (y - hipY) / 68);
            const nx = x + pose.rLeg.dx * t;
            const ny = hipY + (y - hipY) * pose.rLeg.scaleY + pose.rLeg.dy + pose.bobY;
            return [nx, ny];
        },
        pose.rLeg.shade
    );

    // 3. Left Arm (smooth shoulder anchor at y=156)
    warpRegion(
        base, dst,
        (x, y) => x < 50 && y >= 152 && y <= 248,
        (x, y) => {
            const t = Math.max(0, Math.min(1.08, (y - 156) / 78));
            const nx = x + pose.lArm.dx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.lArm.dy * t;
            return [nx, ny];
        },
        pose.lArm.shade
    );

    // 4. Right Arm (smooth shoulder anchor at y=156)
    warpRegion(
        base, dst,
        (x, y) => x > 136 && y >= 152 && y <= 248,
        (x, y) => {
            const t = Math.max(0, Math.min(1.08, (y - 156) / 78));
            const nx = x + pose.rArm.dx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.rArm.dy * t;
            return [nx, ny];
        },
        pose.rArm.shade
    );

    // 5. Torso, Hoodie & Crossbody Bag drawn ON TOP of upper legs and inner arm seams
    const twistDx = (pose.rArm.dy - pose.lArm.dy) * 0.07;
    warpRegion(
        base, dst,
        (x, y) => x >= 46 && x <= 140 && y >= 148 && y <= 238,
        (x, y) => {
            const wy = (y - 148) / 90;
            const nx = x + twistDx * Math.sin(wy * Math.PI);
            const ny = torsoPivotY + (y - torsoPivotY) * pose.torsoScaleY + pose.torsoDy + pose.bobY;
            return [nx, ny];
        },
        1.0
    );

    // 6. Head & Spiky Brown Hair (y <= 154)
    warpRegion(
        base, dst,
        (x, y) => y <= 154,
        (x, y) => [x, y + pose.bobY + pose.torsoDy + pose.headDy],
        1.0
    );

    cleanConnectedComponents(dst, 20);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 20);
    return dst;
}

function generateBrunoNorth() {
    console.log('Loading and sanitizing Bruno North base reference...');
    const base = loadCleanBrunoUpRef();

    const walkImgs = [];
    const runImgs = [];

    // Generate 8 Walk Poses
    for (let i = 0; i < 8; i++) {
        const wImg = renderBrunoUpPose(base, WALK_POSES[i]);
        const outPath = path.join(OUT_DIR, `player_m_walk_up_${i}.png`);
        save(outPath, wImg);
        const assetPath = path.join(ASSETS_DIR, `player_m_walk_up_${i}.png`);
        save(assetPath, wImg);
        walkImgs.push(wImg);
        console.log(`Generated player_m_walk_up_${i}.png`);
    }

    // Generate 8 Run Poses
    for (let i = 0; i < 8; i++) {
        const rImg = renderBrunoUpPose(base, RUN_POSES[i]);
        const outPath = path.join(OUT_DIR, `player_m_run_up_${i}.png`);
        save(outPath, rImg);
        const assetPath = path.join(ASSETS_DIR, `player_m_run_up_${i}.png`);
        save(assetPath, rImg);
        runImgs.push(rImg);
        console.log(`Generated player_m_run_up_${i}.png`);
    }

    // Generate Legacy Compatibility Files
    save(path.join(OUT_DIR, 'player_m_up_0.png'), walkImgs[0]);
    save(path.join(ASSETS_DIR, 'player_m_up_0.png'), walkImgs[0]);
    save(path.join(OUT_DIR, 'player_m_up_1.png'), walkImgs[1]);
    save(path.join(ASSETS_DIR, 'player_m_up_1.png'), walkImgs[1]);
    save(path.join(OUT_DIR, 'player_m_up_2.png'), walkImgs[5]);
    save(path.join(ASSETS_DIR, 'player_m_up_2.png'), walkImgs[5]);

    save(path.join(OUT_DIR, 'player_m_run_up_1.png'), runImgs[1]);
    save(path.join(ASSETS_DIR, 'player_m_run_up_1.png'), runImgs[1]);
    save(path.join(OUT_DIR, 'player_m_run_up_2.png'), runImgs[5]);
    save(path.join(ASSETS_DIR, 'player_m_run_up_2.png'), runImgs[5]);

    console.log('Successfully generated all 16 Bruno North sprites + 5 legacy compatibility sprites in out/ and assets/sprites/!');
}

generateBrunoNorth();
