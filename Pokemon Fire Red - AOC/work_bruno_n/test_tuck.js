const path = require('path');
const { decodePng, save } = require('../sprite_tools/png');

// Test rendering walk_up_1 with overlapping tuck
const base = decodePng(path.resolve('work_bruno_n/clean_base.png'));
const dst = { w: 184, h: 316, data: Buffer.alloc(184 * 316 * 4) };

function setPx(img, x, y, r, g, b, a = 255) {
    x = Math.round(x); y = Math.round(y);
    if (x < 0 || x >= img.w || y < 0 || y >= img.h) return;
    const i = (y * img.w + x) * 4;
    img.data[i] = r; img.data[i+1] = g; img.data[i+2] = b; img.data[i+3] = a;
}

function blendPx(dst, x, y, r, g, b, a = 255, shade = 1.0) {
    if (a < 128) return;
    const isOutline = (r < 28 && g < 32 && b < 42);
    const sr = isOutline ? r : Math.round(r * shade);
    const sg = isOutline ? g : Math.round(g * shade);
    const sb = isOutline ? b : Math.round(b * shade);
    setPx(dst, x, y, sr, sg, sb, 255);
}

function warpRegion(src, dst, filterFn, mapFn, shade = 1.0) {
    const w = src.w, h = src.h;
    for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
            const i = (y * w + x) * 4;
            if (src.data[i + 3] < 128) continue;
            if (!filterFn(x, y)) continue;
            const [nx, ny] = mapFn(x, y);
            const r = src.data[i], g = src.data[i+1], b = src.data[i+2];
            blendPx(dst, Math.round(nx), Math.round(ny), r, g, b, 255, shade);
            blendPx(dst, Math.floor(nx), Math.round(ny), r, g, b, 255, shade);
            blendPx(dst, Math.round(nx), Math.floor(ny), r, g, b, 255, shade);
            blendPx(dst, Math.ceil(nx), Math.round(ny), r, g, b, 255, shade);
            blendPx(dst, Math.round(nx), Math.ceil(ny), r, g, b, 255, shade);
        }
    }
}

const pose = {
    bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
    lLeg: { scaleY: 0.85, dy: -10, dx: 0, shade: 0.89 },
    rLeg: { scaleY: 1.03, dy: +3, dx: 0, shade: 1.02 },
    lArm: { dy: +6, dx: +1, shade: 1.02 },
    rArm: { dy: -6, dx: -1, shade: 0.94 }
};

const hipY = 238;
const torsoPivotY = 195;

// 1. Left Leg (tucks under hoodie)
warpRegion(base, dst, (x, y) => x < 93 && y >= 228, (x, y) => {
    const t = Math.max(0, (y - hipY) / 68);
    const nx = x + pose.lLeg.dx * t;
    const ny = hipY + (y - hipY) * pose.lLeg.scaleY + pose.lLeg.dy + pose.bobY;
    return [nx, ny];
}, pose.lLeg.shade);

// 2. Right Leg (tucks under hoodie)
warpRegion(base, dst, (x, y) => x >= 91 && y >= 228, (x, y) => {
    const t = Math.max(0, (y - hipY) / 68);
    const nx = x + pose.rLeg.dx * t;
    const ny = hipY + (y - hipY) * pose.rLeg.scaleY + pose.rLeg.dy + pose.bobY;
    return [nx, ny];
}, pose.rLeg.shade);

// 3. Left Arm
warpRegion(base, dst, (x, y) => x < 50 && y >= 152 && y <= 248, (x, y) => {
    const t = Math.max(0, Math.min(1.08, (y - 156) / 78));
    const nx = x + pose.lArm.dx * t;
    const ny = y + pose.bobY + pose.torsoDy + pose.lArm.dy * t;
    return [nx, ny];
}, pose.lArm.shade);

// 4. Right Arm
warpRegion(base, dst, (x, y) => x > 136 && y >= 152 && y <= 248, (x, y) => {
    const t = Math.max(0, Math.min(1.08, (y - 156) / 78));
    const nx = x + pose.rArm.dx * t;
    const ny = y + pose.bobY + pose.torsoDy + pose.rArm.dy * t;
    return [nx, ny];
}, pose.rArm.shade);

// 5. Torso & Hoodie drawn ON TOP of upper legs and inner arm joints
const twistDx = (pose.rArm.dy - pose.lArm.dy) * 0.07;
warpRegion(base, dst, (x, y) => x >= 46 && x <= 140 && y >= 148 && y <= 238, (x, y) => {
    const wy = (y - 148) / 90;
    const nx = x + twistDx * Math.sin(wy * Math.PI);
    const ny = torsoPivotY + (y - torsoPivotY) * pose.torsoScaleY + pose.torsoDy + pose.bobY;
    return [nx, ny];
}, 1.0);

// 6. Head on top
warpRegion(base, dst, (x, y) => y <= 152, (x, y) => [x, y + pose.bobY + pose.torsoDy + pose.headDy], 1.0);

save(path.resolve('work_bruno_n/test_tuck_walk_1.png'), dst);

// Check if any transparent pixels exist inside the character at y=230..245, x=120..140
let holes = 0;
for (let y = 230; y <= 242; y++) {
    for (let x = 120; x <= 140; x++) {
        const i = (y * dst.w + x) * 4;
        if (dst.data[i+3] < 128) holes++;
    }
}
console.log('Transparent hole pixels in right hip seam:', holes);
