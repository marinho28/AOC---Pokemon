// South (down — Eixo S / Frente) 8-Pose Walk & 8-Pose Run Sprite Generator for Bruno (m) and Bianca (f)
const {
    createEmpty,
    cleanConnectedComponents,
    reinforceOutline,
    loadCleanRef,
    warpRegion,
    saveBoth
} = require('./shared_rig');

function isHead(x, y) {
    return y <= 118;
}

function isLeftArm(x, y) {
    if (y < 138 || y > 252) return false;
    const xBound = (y >= 214) ? 61 : 57;
    return x < xBound;
}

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

// 8 Walk Poses (walk_down_0..7): Both legs actively alternate forward/down (+3px) and backward/up (-11px)
const WALK_POSES = [
    // Pose 0: Passing / Neutral 1
    {
        bobY: 0,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: 0, shade: 1.00 },
        rightLeg: { scaleY: 0.93, dy: -5,  dx: 0, shade: 0.93 },
        leftArm:  { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.95 },
        rightArm: { scaleY: 1.03, dy: +3,  dx: 0, shade: 1.02 }
    },
    // Pose 1: Contact / Stride 1 (Left leg advances forward/down, Right leg recedes up/back)
    {
        bobY: +2,
        leftLeg:  { scaleY: 1.03, dy: +2,  dx: 0, shade: 1.04 },
        rightLeg: { scaleY: 0.85, dy: -11, dx: 0, shade: 0.86 },
        leftArm:  { scaleY: 0.91, dy: -7,  dx: 0, shade: 0.91 },
        rightArm: { scaleY: 1.06, dy: +6,  dx: 0, shade: 1.04 }
    },
    // Pose 2: Peak Stride 1
    {
        bobY: +1,
        leftLeg:  { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.02 },
        rightLeg: { scaleY: 0.89, dy: -8,  dx: 0, shade: 0.90 },
        leftArm:  { scaleY: 0.94, dy: -4,  dx: 0, shade: 0.94 },
        rightArm: { scaleY: 1.04, dy: +4,  dx: 0, shade: 1.02 }
    },
    // Pose 3: High Point / Transition 1
    {
        bobY: -2,
        leftLeg:  { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.96 },
        rightLeg: { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 },
        leftArm:  { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.99 },
        rightArm: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.01 }
    },
    // Pose 4: Passing / Neutral 2
    {
        bobY: 0,
        leftLeg:  { scaleY: 0.93, dy: -5,  dx: 0, shade: 0.93 },
        rightLeg: { scaleY: 1.00, dy: 0,   dx: 0, shade: 1.00 },
        leftArm:  { scaleY: 1.03, dy: +3,  dx: 0, shade: 1.02 },
        rightArm: { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.95 }
    },
    // Pose 5: Contact / Stride 2 (Right leg advances forward/down, Left leg recedes up/back)
    {
        bobY: +2,
        leftLeg:  { scaleY: 0.85, dy: -11, dx: 0, shade: 0.86 },
        rightLeg: { scaleY: 1.03, dy: +2,  dx: 0, shade: 1.04 },
        leftArm:  { scaleY: 1.06, dy: +6,  dx: 0, shade: 1.04 },
        rightArm: { scaleY: 0.91, dy: -7,  dx: 0, shade: 0.91 }
    },
    // Pose 6: Peak Stride 2
    {
        bobY: +1,
        leftLeg:  { scaleY: 0.89, dy: -8,  dx: 0, shade: 0.90 },
        rightLeg: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.02 },
        leftArm:  { scaleY: 1.04, dy: +4,  dx: 0, shade: 1.02 },
        rightArm: { scaleY: 0.94, dy: -4,  dx: 0, shade: 0.94 }
    },
    // Pose 7: High Point / Transition 2
    {
        bobY: -2,
        leftLeg:  { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 },
        rightLeg: { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.96 },
        leftArm:  { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.01 },
        rightArm: { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.99 }
    }
];

// 8 Run Poses (run_down_0..7): Dynamic forward lean, pumping arms, high knee lift & aerial flight at 3 & 7
const RUN_POSES = [
    // Pose 0: Left Drive Entry
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 1.02, dy: +1,  dx: -1, shade: 1.02 },
        rightLeg: { scaleY: 0.83, dy: -11, dx: +2, shade: 0.86 },
        leftArm:  { scaleY: 0.90, dy: -8,  dx: -2, shade: 0.92 },
        rightArm: { scaleY: 1.05, dy: +5,  dx: +2, shade: 1.04 }
    },
    // Pose 1: Left Full Drive / Right High Knee Peak
    {
        bobY: +1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 1.03, dy: +2,  dx: -1, shade: 1.04 },
        rightLeg: { scaleY: 0.75, dy: -16, dx: +2, shade: 0.82 },
        leftArm:  { scaleY: 0.86, dy: -11, dx: -3, shade: 0.88 },
        rightArm: { scaleY: 1.07, dy: +7,  dx: +3, shade: 1.06 }
    },
    // Pose 2: Left Push-Off
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: 0,  shade: 1.01 },
        rightLeg: { scaleY: 0.81, dy: -12, dx: +2, shade: 0.87 },
        leftArm:  { scaleY: 0.91, dy: -7,  dx: -2, shade: 0.93 },
        rightArm: { scaleY: 1.04, dy: +4,  dx: +2, shade: 1.03 }
    },
    // Pose 3: Aerial Flight Phase 1 (both feet off ground)
    {
        bobY: -1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.90, dy: -7,  dx: 0,  shade: 0.94 },
        rightLeg: { scaleY: 0.93, dy: -5,  dx: +1, shade: 0.96 },
        leftArm:  { scaleY: 0.97, dy: -2,  dx: -1, shade: 0.97 },
        rightArm: { scaleY: 1.01, dy: +1,  dx: +1, shade: 1.00 }
    },
    // Pose 4: Right Drive Entry
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.83, dy: -11, dx: -2, shade: 0.86 },
        rightLeg: { scaleY: 1.02, dy: +1,  dx: +1, shade: 1.02 },
        leftArm:  { scaleY: 1.05, dy: +5,  dx: -2, shade: 1.04 },
        rightArm: { scaleY: 0.90, dy: -8,  dx: +2, shade: 0.92 }
    },
    // Pose 5: Right Full Drive / Left High Knee Peak
    {
        bobY: +1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.75, dy: -16, dx: -2, shade: 0.82 },
        rightLeg: { scaleY: 1.03, dy: +2,  dx: +1, shade: 1.04 },
        leftArm:  { scaleY: 1.07, dy: +7,  dx: -3, shade: 1.06 },
        rightArm: { scaleY: 0.86, dy: -11, dx: +3, shade: 0.88 }
    },
    // Pose 6: Right Push-Off
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.81, dy: -12, dx: -2, shade: 0.87 },
        rightLeg: { scaleY: 1.00, dy: 0,   dx: 0,  shade: 1.01 },
        leftArm:  { scaleY: 1.04, dy: +4,  dx: -2, shade: 1.03 },
        rightArm: { scaleY: 0.91, dy: -7,  dx: +2, shade: 0.93 }
    },
    // Pose 7: Aerial Flight Phase 2 (both feet off ground)
    {
        bobY: -1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.93, dy: -5,  dx: -1, shade: 0.96 },
        rightLeg: { scaleY: 0.90, dy: -7,  dx: 0,  shade: 0.94 },
        leftArm:  { scaleY: 1.01, dy: +1,  dx: -1, shade: 1.00 },
        rightArm: { scaleY: 0.97, dy: -2,  dx: +1, shade: 0.97 }
    }
];

function generateDownAll() {
    for (const gender of ['m', 'f']) {
        const base = loadCleanRef(gender, 'down');

        const walkFrames = [];
        for (let i = 0; i < 8; i++) {
            const img = renderPose(base, WALK_POSES[i]);
            saveBoth(`player_${gender}_walk_down_${i}.png`, img);
            walkFrames.push(img);
        }

        const runFrames = [];
        for (let i = 0; i < 8; i++) {
            const img = renderPose(base, RUN_POSES[i]);
            saveBoth(`player_${gender}_run_down_${i}.png`, img);
            runFrames.push(img);
        }

        saveBoth(`player_${gender}_down_0.png`, walkFrames[0]);
        saveBoth(`player_${gender}_down_1.png`, walkFrames[1]);
        saveBoth(`player_${gender}_down_2.png`, walkFrames[5]);
        saveBoth(`player_${gender}_run_down_1.png`, runFrames[1]);
        saveBoth(`player_${gender}_run_down_2.png`, runFrames[5]);
    }
    console.log('[GEN_DOWN] Generated 32 8-pose walk/run down sprites + legacy down sprites for m and f.');
}

if (require.main === module) {
    generateDownAll();
}

module.exports = { generateDownAll };
