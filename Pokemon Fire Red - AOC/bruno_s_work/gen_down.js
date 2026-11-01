// Generate South (down — Sul / Frente) 8-Pose Walk & 8-Pose Run Sprites for Bruno (m) and Bianca (f)
const path = require('path');
const {
    OUT_DIR,
    createEmpty,
    cleanConnectedComponents,
    reinforceOutline,
    loadCleanRef,
    warpRegion,
    save
} = require('./shared_rig');

function isHead(x, y) {
    return y <= 118;
}

// Left Arm & Hand: includes hand inner outline at y=214..250 (x < 61) and sleeve at y=140..214 (x < 57)
function isLeftArm(x, y) {
    if (y < 138 || y > 252) return false;
    const xBound = (y >= 214) ? 61 : 57;
    return x < xBound;
}

// Right Arm & Hand: includes hand inner outline at y=214..250 (x > 140) and sleeve at y=140..214 (x > 144)
function isRightArm(x, y) {
    if (y < 138 || y > 252) return false;
    const xBound = (y >= 214) ? 140 : 144;
    return x > xBound;
}

function isTorso(x, y) {
    if (y < 115 || y > 228) return false;
    if (isLeftArm(x, y) || isRightArm(x, y)) return false;
    return x >= 55 && x <= 145;
}

function isLeftLeg(x, y) {
    if (y < 222 || isLeftArm(x, y)) return false;
    return x < 98;
}

function isRightLeg(x, y) {
    if (y < 222 || isRightArm(x, y)) return false;
    return x >= 98;
}

function renderPose(base, pose) {
    const dst = createEmpty(base.w, base.h);
    const baseOffsetY = -2;
    const {
        bobY = 0,
        headDy = 0,
        headDx = 0,
        torsoScaleY = 1.0,
        torsoDx = 0,
        leftArm = { scaleY: 1.0, dy: 0, dx: 0, shade: 1.0 },
        rightArm = { scaleY: 1.0, dy: 0, dx: 0, shade: 1.0 },
        leftLeg = { scaleY: 1.0, dy: 0, dx: 0, shade: 1.0 },
        rightLeg = { scaleY: 1.0, dy: 0, dx: 0, shade: 1.0 }
    } = pose;

    const totalBobY = bobY + baseOffsetY;

    const drawLeftLeg = () => {
        warpRegion(
            base, dst,
            (x, y) => isLeftLeg(x, y),
            (x, y) => {
                const pivotY = 226;
                const t = Math.max(0, (y - pivotY) / (314 - pivotY));
                const nx = x + (leftLeg.dx || 0) * t;
                const ny = pivotY + totalBobY + (y - pivotY) * leftLeg.scaleY + leftLeg.dy * t;
                return [nx, Math.min(314, ny)];
            },
            leftLeg.shade || 1.0
        );
    };

    const drawRightLeg = () => {
        warpRegion(
            base, dst,
            (x, y) => isRightLeg(x, y),
            (x, y) => {
                const pivotY = 226;
                const t = Math.max(0, (y - pivotY) / (314 - pivotY));
                const nx = x + (rightLeg.dx || 0) * t;
                const ny = pivotY + totalBobY + (y - pivotY) * rightLeg.scaleY + rightLeg.dy * t;
                return [nx, Math.min(314, ny)];
            },
            rightLeg.shade || 1.0
        );
    };

    const leftReach = (leftLeg.scaleY - 1.0) * 88 + leftLeg.dy;
    const rightReach = (rightLeg.scaleY - 1.0) * 88 + rightLeg.dy;
    if (leftReach <= rightReach) {
        drawLeftLeg();
        drawRightLeg();
    } else {
        drawRightLeg();
        drawLeftLeg();
    }

    const drawLeftArm = () => {
        warpRegion(
            base, dst,
            (x, y) => isLeftArm(x, y),
            (x, y) => {
                const pivotY = 142;
                const t = Math.max(0, Math.min(1, (y - pivotY) / (244 - pivotY)));
                const seamWeight = Math.max(0, Math.min(1, (58 - x) / 20));
                const nx = x + torsoDx + (leftArm.dx || 0) * t * seamWeight;
                const ny = pivotY + totalBobY + (y - pivotY) * leftArm.scaleY + leftArm.dy * t;
                return [nx, ny];
            },
            leftArm.shade || 1.0
        );
    };

    const drawRightArm = () => {
        warpRegion(
            base, dst,
            (x, y) => isRightArm(x, y),
            (x, y) => {
                const pivotY = 142;
                const t = Math.max(0, Math.min(1, (y - pivotY) / (244 - pivotY)));
                const seamWeight = Math.max(0, Math.min(1, (x - 142) / 20));
                const nx = x + torsoDx + (rightArm.dx || 0) * t * seamWeight;
                const ny = pivotY + totalBobY + (y - pivotY) * rightArm.scaleY + rightArm.dy * t;
                return [nx, ny];
            },
            rightArm.shade || 1.0
        );
    };

    // Draw Torso first so arms & hands stay cleanly whole on the sides without torso corner clipping
    warpRegion(
        base, dst,
        (x, y) => isTorso(x, y),
        (x, y) => {
            const pivotY = 118;
            const nx = x + torsoDx;
            const ny = pivotY + totalBobY + headDy * 0.4 + (y - pivotY) * torsoScaleY;
            return [nx, ny];
        },
        1.0
    );

    drawLeftArm();
    drawRightArm();

    // Draw Head, Hair & Face on top
    warpRegion(
        base, dst,
        (x, y) => isHead(x, y),
        (x, y) => [x + headDx, y + totalBobY + headDy],
        1.0
    );

    cleanConnectedComponents(dst, 25);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 25);
    return dst;
}

const WALK_POSES = [
    // Half-cycle 1 (0..3 — Left leg stepping forward/down, Right leg lifting/receding):
    {
        bobY: 0,
        leftLeg:  { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.00 },
        rightLeg: { scaleY: 0.92, dy: -6,  dx: 0, shade: 0.92 },
        leftArm:  { scaleY: 0.94, dy: -4,  dx: 0, shade: 0.95 },
        rightArm: { scaleY: 1.04, dy: +4,  dx: 0, shade: 1.02 }
    },
    {
        bobY: +2,
        leftLeg:  { scaleY: 1.02, dy: +2,  dx: 0, shade: 1.02 },
        rightLeg: { scaleY: 0.84, dy: -12, dx: 0, shade: 0.86 },
        leftArm:  { scaleY: 0.90, dy: -7,  dx: 0, shade: 0.92 },
        rightArm: { scaleY: 1.06, dy: +6,  dx: 0, shade: 1.04 }
    },
    {
        bobY: 0,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: 0, shade: 1.00 },
        rightLeg: { scaleY: 0.88, dy: -8,  dx: 0, shade: 0.90 },
        leftArm:  { scaleY: 0.95, dy: -3,  dx: 0, shade: 0.96 },
        rightArm: { scaleY: 1.03, dy: +3,  dx: 0, shade: 1.02 }
    },
    {
        bobY: -2,
        leftLeg:  { scaleY: 0.95, dy: -4,  dx: 0, shade: 0.96 },
        rightLeg: { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 },
        leftArm:  { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.99 },
        rightArm: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.01 }
    },
    // Half-cycle 2 (4..7 — Right leg stepping forward/down, Left leg lifting/receding):
    {
        bobY: 0,
        leftLeg:  { scaleY: 0.92, dy: -6,  dx: 0, shade: 0.92 },
        rightLeg: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.00 },
        leftArm:  { scaleY: 1.04, dy: +4,  dx: 0, shade: 1.02 },
        rightArm: { scaleY: 0.94, dy: -4,  dx: 0, shade: 0.95 }
    },
    {
        bobY: +2,
        leftLeg:  { scaleY: 0.84, dy: -12, dx: 0, shade: 0.86 },
        rightLeg: { scaleY: 1.02, dy: +2,  dx: 0, shade: 1.02 },
        leftArm:  { scaleY: 1.06, dy: +6,  dx: 0, shade: 1.04 },
        rightArm: { scaleY: 0.90, dy: -7,  dx: 0, shade: 0.92 }
    },
    {
        bobY: 0,
        leftLeg:  { scaleY: 0.88, dy: -8,  dx: 0, shade: 0.90 },
        rightLeg: { scaleY: 1.00, dy: 0,   dx: 0, shade: 1.00 },
        leftArm:  { scaleY: 1.03, dy: +3,  dx: 0, shade: 1.02 },
        rightArm: { scaleY: 0.95, dy: -3,  dx: 0, shade: 0.96 }
    },
    {
        bobY: -2,
        leftLeg:  { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 },
        rightLeg: { scaleY: 0.95, dy: -4,  dx: 0, shade: 0.96 },
        leftArm:  { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.01 },
        rightArm: { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.99 }
    }
];

// 8 Run Poses (run_down_0..7) with 10-15° forward lean, 90° bent arms pumping, and airborne Flight Phase (frames 3 and 7)
const RUN_POSES = [
    // Half-cycle 1 (0..3 — Left leg drive, Right leg high knee lift, Flight Phase at 3)
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 1.01, dy: +1,  dx: -1, shade: 1.02 },
        rightLeg: { scaleY: 0.82, dy: -12, dx: +2, shade: 0.88 },
        leftArm:  { scaleY: 0.88, dy: -10, dx: -2, shade: 0.92 },
        rightArm: { scaleY: 1.06, dy: +6,  dx: +2, shade: 1.04 }
    },
    {
        bobY: +1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 1.02, dy: +1,  dx: -1, shade: 1.04 },
        rightLeg: { scaleY: 0.76, dy: -15, dx: +2, shade: 0.84 },
        leftArm:  { scaleY: 0.84, dy: -12, dx: -3, shade: 0.88 },
        rightArm: { scaleY: 1.08, dy: +8,  dx: +3, shade: 1.06 }
    },
    {
        bobY: -1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.96, dy: -4,  dx: 0,  shade: 0.98 },
        rightLeg: { scaleY: 0.82, dy: -11, dx: +2, shade: 0.88 },
        leftArm:  { scaleY: 0.90, dy: -7,  dx: -2, shade: 0.93 },
        rightArm: { scaleY: 1.03, dy: +4,  dx: +2, shade: 1.03 }
    },
    // Frame 3: AIRBORNE FLIGHT PHASE (Both feet off ground!)
    {
        bobY: -3, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.88, dy: -8,  dx: 0,  shade: 0.93 },
        rightLeg: { scaleY: 0.84, dy: -11, dx: +1, shade: 0.95 },
        leftArm:  { scaleY: 0.95, dy: -3,  dx: -1, shade: 0.96 },
        rightArm: { scaleY: 1.01, dy: +2,  dx: +1, shade: 1.00 }
    },
    // Half-cycle 2 (4..7 — Right leg drive, Left leg high knee lift, Flight Phase at 7)
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.82, dy: -12, dx: -2, shade: 0.88 },
        rightLeg: { scaleY: 1.01, dy: +1,  dx: +1, shade: 1.02 },
        leftArm:  { scaleY: 1.06, dy: +6,  dx: -2, shade: 1.04 },
        rightArm: { scaleY: 0.88, dy: -10, dx: +2, shade: 0.92 }
    },
    {
        bobY: +1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.76, dy: -15, dx: -2, shade: 0.84 },
        rightLeg: { scaleY: 1.02, dy: +1,  dx: +1, shade: 1.04 },
        leftArm:  { scaleY: 1.08, dy: +8,  dx: -3, shade: 1.06 },
        rightArm: { scaleY: 0.84, dy: -12, dx: +3, shade: 0.88 }
    },
    {
        bobY: -1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.82, dy: -11, dx: -2, shade: 0.88 },
        rightLeg: { scaleY: 0.96, dy: -4,  dx: 0,  shade: 0.98 },
        leftArm:  { scaleY: 1.03, dy: +4,  dx: -2, shade: 1.03 },
        rightArm: { scaleY: 0.90, dy: -7,  dx: +2, shade: 0.93 }
    },
    // Frame 7: AIRBORNE FLIGHT PHASE (Both feet off ground!)
    {
        bobY: -3, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.84, dy: -11, dx: -1, shade: 0.95 },
        rightLeg: { scaleY: 0.88, dy: -8,  dx: 0,  shade: 0.93 },
        leftArm:  { scaleY: 1.01, dy: +2,  dx: -1, shade: 1.00 },
        rightArm: { scaleY: 0.95, dy: -3,  dx: +1, shade: 0.96 }
    }
];

function generateDownAll() {
    for (const gender of ['m', 'f']) {
        const base = loadCleanRef(gender, 'down');

        const walkFrames = [];
        for (let i = 0; i < 8; i++) {
            const img = renderPose(base, WALK_POSES[i]);
            const fname = `player_${gender}_walk_down_${i}.png`;
            save(path.join(OUT_DIR, fname), img);
            walkFrames.push(img);
        }

        const runFrames = [];
        for (let i = 0; i < 8; i++) {
            const img = renderPose(base, RUN_POSES[i]);
            const fname = `player_${gender}_run_down_${i}.png`;
            save(path.join(OUT_DIR, fname), img);
            runFrames.push(img);
        }

        // Legacy compatibility files in out/:
        save(path.join(OUT_DIR, `player_${gender}_down_0.png`), walkFrames[0]);
        save(path.join(OUT_DIR, `player_${gender}_down_1.png`), walkFrames[1]);
        save(path.join(OUT_DIR, `player_${gender}_down_2.png`), walkFrames[5]);
        save(path.join(OUT_DIR, `player_${gender}_run_down_1.png`), runFrames[1]);
        save(path.join(OUT_DIR, `player_${gender}_run_down_2.png`), runFrames[5]);
    }
    console.log('[GEN_DOWN] Generated 32 8-pose walk/run down sprites + legacy down sprites for m and f.');
}

if (require.main === module) {
    generateDownAll();
}

module.exports = { generateDownAll, renderPose };
