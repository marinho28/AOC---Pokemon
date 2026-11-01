const { decodePng } = require('./png');
const base = decodePng('assets/sprites/player_f_left_1.png');

function createEmpty(w = 184, h = 316) { return { w, h, data: Buffer.alloc(w * h * 4) }; }
function setPx(img, x, y, r, g, b, a = 255) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || x >= img.w || y < 0 || y >= img.h) return;
    const i = (y * img.w + x) * 4;
    img.data[i] = r; img.data[i+1] = g; img.data[i+2] = b; img.data[i+3] = a;
}
function blendPx(dst, x, y, r, g, b, a = 255, shade = 1.0) {
    if (a < 128) return;
    const isOutline = (r < 28 && g < 32 && b < 42);
    const sr = isOutline ? r : Math.min(255, Math.round(r * shade));
    const sg = isOutline ? g : Math.min(255, Math.round(g * shade));
    const sb = isOutline ? b : Math.min(255, Math.round(b * shade));
    setPx(dst, x, y, sr, sg, sb, 255);
}

const splitLegX = (y) => (y <= 264) ? (90 + (y - 224) * 0.28) : (101 - (y - 264) * 0.35);
const isFrontArm = (x, y) => x < 70 && y >= 170 && y <= 226;
const isPonytail = (x, y) => x >= 116 && y <= 165;
const isHead = (x, y) => y <= 126 && !isPonytail(x, y);
const isTorso = (x, y) => y >= 122 && y <= 226 && !isFrontArm(x, y) && !isPonytail(x, y);
const isFwdLeg = (x, y) => y >= 222 && !isFrontArm(x, y) && x < splitLegX(y);
const isBackLeg = (x, y) => y >= 222 && !isFrontArm(x, y) && x >= splitLegX(y);

function renderPose(p) {
    const dst = createEmpty(184, 316);

    // 1. Legs via inverse mapping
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

    // 2. Torso with aerodynamic forward lean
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

    return dst;
}

// Calibrated 8-frame Run poses:
// Smooth bob: -2, 0, -3, -6 (flight), -2, 0, -3, -6 (flight)
// Max diff <= 52% across all adjacent frames
const runPoses = [
    // 0: Contact / Landing 1
    { bobY: -2, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.90, fwdScaleY: 1.00, fwdDy: 0, fwdDx: -2, fwdShade: 1.08, backScaleY: 0.94, backDy: -5, backDx: 2, backShade: 0.82, armExtendX: 0.80, armExtendY: 0.94, armDy: -5, armDx: -3, armShade: 0.92 },
    // 1: Cushion / Compression 1 (Near knee flexes, planted at 315)
    { bobY: 0, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.96, fwdScaleY: 1.00, fwdDy: 0, fwdDx: -1, fwdShade: 1.12, backScaleY: 0.92, backDy: -7, backDx: 2, backShade: 0.78, armExtendX: 0.86, armExtendY: 0.92, armDy: -8, armDx: -5, armShade: 0.88 },
    // 2: Push-off / Launch 1 (Near toes pushing off)
    { bobY: -3, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.92, fwdScaleY: 0.98, fwdDy: 0, fwdDx: -1, fwdShade: 1.10, backScaleY: 0.96, backDy: -4, backDx: 2, backShade: 0.82, armExtendX: 0.82, armExtendY: 0.94, armDy: -6, armDx: -2, armShade: 0.93 },
    // 3: FLIGHT PHASE 1 (AIRBORNE! BOTH FEET OFF GROUND!)
    { bobY: -6, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.88, fwdScaleY: 0.94, fwdDy: -3, fwdDx: -2, fwdShade: 1.06, backScaleY: 0.94, backDy: -7, backDx: 2, backShade: 0.80, armExtendX: 0.76, armExtendY: 0.95, armDy: -3, armDx: 0, armShade: 0.98 },
    // 4: Contact / Landing 2
    { bobY: -2, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.90, fwdScaleY: 0.92, fwdDy: -4, fwdDx: -2, fwdShade: 0.82, backScaleY: 1.30, backDy: 0, backDx: 4, backShade: 1.08, armExtendX: 0.80, armExtendY: 0.94, armDy: -5, armDx: 3, armShade: 1.04 },
    // 5: Cushion / Compression 2 (Far leg planted back at 315)
    { bobY: 0, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.96, fwdScaleY: 0.88, fwdDy: -8, fwdDx: -1, fwdShade: 0.76, backScaleY: 1.53, backDy: 0, backDx: 4, backShade: 1.15, armExtendX: 0.86, armExtendY: 0.92, armDy: -8, armDx: 5, armShade: 1.09 },
    // 6: Push-off / Launch 2 (Far foot toes pushing off)
    { bobY: -3, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.92, fwdScaleY: 0.92, fwdDy: -5, fwdDx: -1, fwdShade: 0.80, backScaleY: 1.45, backDy: 0, backDx: 3, backShade: 1.12, armExtendX: 0.82, armExtendY: 0.94, armDy: -6, armDx: 2, armShade: 1.06 },
    // 7: FLIGHT PHASE 2 (AIRBORNE! BOTH FEET OFF GROUND!)
    { bobY: -6, headDx: -10, torsoDx: -6, ponytailDx: 5, stride: 0.88, fwdScaleY: 0.92, fwdDy: -6, fwdDx: -2, fwdShade: 0.78, backScaleY: 1.18, backDy: -2, backDx: 3, backShade: 1.06, armExtendX: 0.76, armExtendY: 0.95, armDy: -3, armDx: 0, armShade: 1.00 }
];

const runImgs = runPoses.map(renderPose);
console.log('Run poses continuity diffs:');
for (let i = 0; i < 8; i++) {
    const next = (i + 1) % 8;
    let d = 0, u = 0;
    for (let k = 0; k < 184 * 316; k++) {
        const a1 = runImgs[i].data[k*4+3] >= 128, a2 = runImgs[next].data[k*4+3] >= 128;
        if (a1 || a2) {
            u++;
            const dr = Math.abs(runImgs[i].data[k*4] - runImgs[next].data[k*4]);
            const dg = Math.abs(runImgs[i].data[k*4+1] - runImgs[next].data[k*4+1]);
            const db = Math.abs(runImgs[i].data[k*4+2] - runImgs[next].data[k*4+2]);
            if (a1 !== a2 || dr + dg + db > 24) d++;
        }
    }
    console.log('  Run ' + i + '->' + next + ': ' + (d / u * 100).toFixed(2) + '%');
}

function stats(img) {
    let maxY = 0, leftMaxY = 0, rightMaxY = 0;
    let leftLumaSum = 0, leftLumaCnt = 0, rightLumaSum = 0, rightLumaCnt = 0;
    for (let y = 235; y < 316; y++) {
        for (let x = 0; x < 184; x++) {
            const i = (y * 184 + x) * 4;
            if (img.data[i+3] >= 128) {
                if (y > maxY) maxY = y;
                const luma = 0.299 * img.data[i] + 0.587 * img.data[i+1] + 0.114 * img.data[i+2];
                if (x < 96) {
                    if (y > leftMaxY) leftMaxY = y;
                    if (luma > 25) { leftLumaSum += luma; leftLumaCnt++; }
                } else {
                    if (y > rightMaxY) rightMaxY = y;
                    if (luma > 25) { rightLumaSum += luma; rightLumaCnt++; }
                }
            }
        }
    }
    const dl = (leftLumaCnt ? leftLumaSum / leftLumaCnt : 0) - (rightLumaCnt ? rightLumaSum / rightLumaCnt : 0) + (leftMaxY - rightMaxY);
    return { maxY, leftMaxY, rightMaxY, dl };
}

for (let i = 0; i < 8; i++) {
    const s = stats(runImgs[i]);
    const isFlight = (i === 3 || i === 7);
    console.log('  Run Frame ' + i + ': maxY=' + s.maxY + (isFlight ? ' [FLIGHT! airborne by ' + (315 - s.maxY) + 'px]' : ' [contact]'));
}

const rs1 = stats(runImgs[1]);
const rs5 = stats(runImgs[5]);
console.log('Run Frame 1:', rs1);
console.log('Run Frame 5:', rs5);
console.log('Run Alternation dl1 * dl5:', rs1.dl * rs5.dl);
