// Dedicated Generator for Bianca South (Sul / Down / Frente) — Realistic Walk & Run Sprites
const fs = require('fs');
const path = require('path');
const {
    OUT_DIR,
    ASSETS_DIR,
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

// Left Arm & Hand: screen left (character's right arm)
function isLeftArm(x, y) {
    if (y < 138 || y > 252) return false;
    const xBound = (y >= 214) ? 61 : 57;
    return x < xBound;
}

// Right Arm & Hand: screen right (character's left arm)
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

// Continuous arm articulation
// side: 'left' or 'right'
// armParam: { angleDeg, dx, dy, shade, scaleY }
function getArmMapFn(side, armParam, totalBobY, torsoDx) {
    const isLeft = (side === 'left');
    const pivotY = 142;

    if (armParam.angleDeg !== undefined && armParam.angleDeg !== 0) {
        // Articulated bent arm with angle in degrees
        // angleDeg < 0 bends towards screen-right (inward for left arm, backward for right arm)
        // angleDeg > 0 bends towards screen-left (backward for left arm, inward for right arm)
        const rad = armParam.angleDeg * (Math.PI / 180);
        const elbowX = isLeft ? 40 : 146;
        const elbowY = 178 + totalBobY + (armParam.elbowDy || 0);

        // When angle is large (forward pump), forearm foreshortens
        const absDeg = Math.abs(armParam.angleDeg);
        const scale = 1.0 - 0.28 * Math.min(1.0, absDeg / 90.0);
        const cos = Math.cos(rad) * scale;
        const sin = Math.sin(rad) * scale;

        const extraDx = armParam.dx || 0;
        const extraDy = armParam.dy || 0;

        return (x, y) => {
            if (y <= 180) {
                // Upper arm connects from shoulder [pivotY=142] to elbow
                const t = Math.max(0, Math.min(1, (y - pivotY) / (180 - pivotY)));
                const nx = x + torsoDx + (isLeft ? -2 : 2) * t + extraDx * t;
                const ny = pivotY + totalBobY + (y - pivotY) * 0.96 + extraDy * t;
                return [nx, ny];
            } else {
                // Forearm rotates around elbow
                const refX = isLeft ? 42 : 148;
                const dx = x - refX;
                const dy = y - 180;
                const nx = elbowX + dx * cos - dy * sin + extraDx;
                const ny = elbowY + dx * sin + dy * cos + extraDy;
                return [nx, ny];
            }
        };
    } else {
        // Walk swing: subtle natural straight arm swing
        return (x, y) => {
            const t = Math.max(0, Math.min(1, (y - pivotY) / (244 - pivotY)));
            const seamWeight = isLeft ? Math.max(0, Math.min(1, (58 - x) / 20)) : Math.max(0, Math.min(1, (x - 142) / 20));
            const nx = x + torsoDx + (armParam.dx || 0) * t * seamWeight;
            const ny = pivotY + totalBobY + (y - pivotY) * (armParam.scaleY || 1.0) + (armParam.dy || 0) * t;
            return [nx, ny];
        };
    }
}

function renderPoseBianca(base, pose) {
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

    // Draw legs
    const drawLeftLeg = () => {
        warpRegion(
            base, dst,
            (x, y) => isLeftLeg(x, y),
            (x, y) => {
                const pivotY = 226;
                const t = Math.max(0, Math.min(1, (y - pivotY) / (314 - pivotY)));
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
                const t = Math.max(0, Math.min(1, (y - pivotY) / (304 - pivotY)));
                const nx = x + (rightLeg.dx || 0) * t;
                const ny = pivotY + totalBobY + (y - pivotY) * rightLeg.scaleY + rightLeg.dy * t;
                return [nx, Math.min(314, ny)];
            },
            rightLeg.shade || 1.0
        );
    };

    // Stride depth sorting (draw trailing leg behind stance leg)
    const leftReach = (leftLeg.scaleY - 1.0) * 88 + leftLeg.dy;
    const rightReach = (rightLeg.scaleY - 1.0) * 78 + rightLeg.dy;
    if (leftReach <= rightReach) {
        drawLeftLeg();
        drawRightLeg();
    } else {
        drawRightLeg();
        drawLeftLeg();
    }

    // Draw Torso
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

    // Draw Arms
    const drawLeftArm = () => {
        const mapFn = getArmMapFn('left', leftArm, totalBobY, torsoDx);
        warpRegion(base, dst, (x, y) => isLeftArm(x, y), mapFn, leftArm.shade || 1.0);
    };

    const drawRightArm = () => {
        const mapFn = getArmMapFn('right', rightArm, totalBobY, torsoDx);
        warpRegion(base, dst, (x, y) => isRightArm(x, y), mapFn, rightArm.shade || 1.0);
    };

    // Depth sort arms: back arm first, forward arm second
    const leftIsBack = (leftArm.angleDeg !== undefined && leftArm.angleDeg > -30) || (leftArm.shade < (rightArm.shade || 1.0));
    if (leftIsBack) {
        drawLeftArm();
        drawRightArm();
    } else {
        drawRightArm();
        drawLeftArm();
    }

    // Draw Head & Face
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

// 8-Pose Walk Cycle for Bianca South
const BIANCA_WALK_POSES = [
    // 0: Left heel contact / stance, Right foot trailing back
    {
        bobY: 0,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: 0, shade: 1.00 },
        rightLeg: { scaleY: 0.95, dy: -2,  dx: 0, shade: 0.94 },
        leftArm:  { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.96 },
        rightArm: { scaleY: 1.02, dy: +3,  dx: 0, shade: 1.02 }
    },
    // 1: Left recoil / cushion (knee flex, torso dips +2), Right foot lifting
    {
        bobY: +2,
        leftLeg:  { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.02 },
        rightLeg: { scaleY: 0.90, dy: -6,  dx: 0, shade: 0.88 },
        leftArm:  { scaleY: 0.93, dy: -5,  dx: 0, shade: 0.93 },
        rightArm: { scaleY: 1.04, dy: +5,  dx: 0, shade: 1.03 }
    },
    // 2: Passing position 1: Right leg swings forward past stance left leg, body rises (+1)
    {
        bobY: +1,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: 0, shade: 1.00 },
        rightLeg: { scaleY: 0.96, dy: +2,  dx: 0, shade: 0.92 },
        leftArm:  { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.96 },
        rightArm: { scaleY: 1.02, dy: +3,  dx: 0, shade: 1.02 }
    },
    // 3: Left push-off / high point (-2), Right foot reaching forward
    {
        bobY: -2,
        leftLeg:  { scaleY: 0.97, dy: -2,  dx: 0, shade: 0.97 },
        rightLeg: { scaleY: 1.00, dy: +6,  dx: 0, shade: 0.98 },
        leftArm:  { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 },
        rightArm: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.01 }
    },
    // 4: Right heel contact / stance (right foot grounded at 313), Left foot trailing back
    {
        bobY: 0,
        leftLeg:  { scaleY: 0.94, dy: -9,  dx: 0, shade: 0.94 },
        rightLeg: { scaleY: 1.01, dy: +9,  dx: 0, shade: 1.00 },
        leftArm:  { scaleY: 1.02, dy: +3,  dx: 0, shade: 1.02 },
        rightArm: { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.96 }
    },
    // 5: Right recoil / cushion (knee flex, torso dips +2), Left foot lifting
    {
        bobY: +2,
        leftLeg:  { scaleY: 0.88, dy: -14, dx: 0, shade: 0.88 },
        rightLeg: { scaleY: 1.02, dy: +10, dx: 0, shade: 1.02 },
        leftArm:  { scaleY: 1.04, dy: +5,  dx: 0, shade: 1.03 },
        rightArm: { scaleY: 0.93, dy: -5,  dx: 0, shade: 0.93 }
    },
    // 6: Passing position 2: Left leg swings forward past stance right leg, body rises (+1)
    {
        bobY: +1,
        leftLeg:  { scaleY: 0.94, dy: -5,  dx: 0, shade: 0.92 },
        rightLeg: { scaleY: 1.01, dy: +9,  dx: 0, shade: 1.00 },
        leftArm:  { scaleY: 1.02, dy: +3,  dx: 0, shade: 1.02 },
        rightArm: { scaleY: 0.96, dy: -3,  dx: 0, shade: 0.96 }
    },
    // 7: Right push-off / high point (-2), Left foot reaching forward
    {
        bobY: -2,
        leftLeg:  { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 },
        rightLeg: { scaleY: 0.98, dy: +5,  dx: 0, shade: 0.97 },
        leftArm:  { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.01 },
        rightArm: { scaleY: 0.98, dy: -1,  dx: 0, shade: 0.98 }
    }
];

// 8-Pose Run Cycle for Bianca South
// Dynamic forward lean (headDy +3, torsoScaleY 0.96)
// Coordinated 90-degree bent arms pumping smoothly
// Flight phase in frames 3 and 7 (both feet off ground!)
const BIANCA_RUN_POSES = [
    // 0: Left foot landing / contact (312), Right knee flexing up behind (280)
    // Arms: Right arm swinging forward (+65 deg), Left arm swinging backward (-10 deg)
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.96, torsoDx: 0,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: -1, shade: 1.01 },
        rightLeg: { scaleY: 0.88, dy: -10, dx: +2, shade: 0.85 },
        leftArm:  { angleDeg: -10, shade: 0.92 },
        rightArm: { angleDeg: 65,  shade: 1.02 }
    },
    // 1: Left leg drive & compression (stance plant at 314), Right leg high knee lift (275)
    // Arms: Right arm peak high forward pump (+92 deg), Left arm peak backward pump (-16 deg)
    {
        bobY: +1, headDy: +3, headDx: 0, torsoScaleY: 0.96, torsoDx: 0,
        leftLeg:  { scaleY: 1.01, dy: +1,  dx: -1, shade: 1.03 },
        rightLeg: { scaleY: 0.82, dy: -17, dx: +2, shade: 0.82 },
        leftArm:  { angleDeg: -16, shade: 0.88 },
        rightArm: { angleDeg: 92,  shade: 1.05 }
    },
    // 2: Left leg push-off / extension (313), Right knee driving forward (288)
    // Arms: Right arm returning forward/down (+75 deg), Left arm swinging forward (-12 deg)
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.96, torsoDx: 0,
        leftLeg:  { scaleY: 1.00, dy: 0,   dx: 0,  shade: 1.01 },
        rightLeg: { scaleY: 0.90, dy: -3,  dx: +2, shade: 0.90 },
        leftArm:  { angleDeg: -12, shade: 0.92 },
        rightArm: { angleDeg: 75,  shade: 1.02 }
    },
    // 3: FLIGHT PHASE 1: BOTH FEET AIRBORNE! (left at 301, right at 287, maxY = 301)
    // Arms: Right arm passing mid (+45 deg), Left arm passing mid (-38 deg)
    {
        bobY: -1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.96, dy: -2,  dx: 0,  shade: 0.97 },
        rightLeg: { scaleY: 0.94, dy: +2,  dx: +1, shade: 0.95 },
        leftArm:  { angleDeg: -38, shade: 0.98 },
        rightArm: { angleDeg: 45,  shade: 0.98 }
    },
    // 4: Right foot landing / contact (312), Left knee flexing up behind (280)
    // Arms: Left arm swinging forward (-65 deg), Right arm swinging backward (+10 deg)
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.96, torsoDx: 0,
        leftLeg:  { scaleY: 0.86, dy: -17, dx: -2, shade: 0.85 },
        rightLeg: { scaleY: 1.02, dy: +9,  dx: +1, shade: 1.01 },
        leftArm:  { angleDeg: -65, shade: 1.02 },
        rightArm: { angleDeg: 10,  shade: 0.92 }
    },
    // 5: Right leg drive & compression (stance plant at 314), Left leg high knee lift (275)
    // Arms: Left arm peak high forward pump (-92 deg), Right arm peak backward pump (+16 deg)
    {
        bobY: +1, headDy: +3, headDx: 0, torsoScaleY: 0.96, torsoDx: 0,
        leftLeg:  { scaleY: 0.80, dy: -24, dx: -2, shade: 0.82 },
        rightLeg: { scaleY: 1.03, dy: +10, dx: +1, shade: 1.03 },
        leftArm:  { angleDeg: -92, shade: 1.05 },
        rightArm: { angleDeg: 16,  shade: 0.88 }
    },
    // 6: Right leg push-off / extension (313), Left knee driving forward (288)
    // Arms: Left arm returning forward/down (-75 deg), Right arm swinging forward (+12 deg)
    {
        bobY: 0, headDy: +3, headDx: 0, torsoScaleY: 0.96, torsoDx: 0,
        leftLeg:  { scaleY: 0.90, dy: -10, dx: -2, shade: 0.90 },
        rightLeg: { scaleY: 1.01, dy: +9,  dx: 0,  shade: 1.01 },
        leftArm:  { angleDeg: -75, shade: 1.02 },
        rightArm: { angleDeg: 12,  shade: 0.92 }
    },
    // 7: FLIGHT PHASE 2: BOTH FEET AIRBORNE! (right at 301, left at 287, maxY = 301)
    // Arms: Left arm passing mid (-45 deg), Right arm passing mid (+38 deg)
    {
        bobY: -1, headDy: +3, headDx: 0, torsoScaleY: 0.97, torsoDx: 0,
        leftLeg:  { scaleY: 0.94, dy: -6,  dx: -1, shade: 0.95 },
        rightLeg: { scaleY: 0.96, dy: +5,  dx: 0,  shade: 0.97 },
        leftArm:  { angleDeg: -45, shade: 0.98 },
        rightArm: { angleDeg: 38,  shade: 0.98 }
    }
];

function generateBiancaDown() {
    const base = loadCleanRef('f', 'down');
    const walkFrames = [];
    const runFrames = [];

    // Generate Walk
    for (let i = 0; i < 8; i++) {
        const img = renderPoseBianca(base, BIANCA_WALK_POSES[i]);
        walkFrames.push(img);
        save(path.join(OUT_DIR, `player_f_walk_down_${i}.png`), img);
        save(path.join(ASSETS_DIR, `player_f_walk_down_${i}.png`), img);
    }

    // Generate Run
    for (let i = 0; i < 8; i++) {
        const img = renderPoseBianca(base, BIANCA_RUN_POSES[i]);
        runFrames.push(img);
        save(path.join(OUT_DIR, `player_f_run_down_${i}.png`), img);
        save(path.join(ASSETS_DIR, `player_f_run_down_${i}.png`), img);
    }

    // Synchronize legacy compatibility files (both in OUT_DIR and ASSETS_DIR)
    // Walk legacy: 0 = idle/stance (walk 0), 1 = left step (walk 1), 2 = right step (walk 5)
    save(path.join(OUT_DIR, 'player_f_down_0.png'), walkFrames[0]);
    save(path.join(ASSETS_DIR, 'player_f_down_0.png'), walkFrames[0]);

    save(path.join(OUT_DIR, 'player_f_down_1.png'), walkFrames[1]);
    save(path.join(ASSETS_DIR, 'player_f_down_1.png'), walkFrames[1]);

    save(path.join(OUT_DIR, 'player_f_down_2.png'), walkFrames[5]);
    save(path.join(ASSETS_DIR, 'player_f_down_2.png'), walkFrames[5]);

    // Run legacy: 1 = left sprint stride (run 1), 2 = right sprint stride (run 5)
    save(path.join(OUT_DIR, 'player_f_run_down_1.png'), runFrames[1]);
    save(path.join(ASSETS_DIR, 'player_f_run_down_1.png'), runFrames[1]);

    save(path.join(OUT_DIR, 'player_f_run_down_2.png'), runFrames[5]);
    save(path.join(ASSETS_DIR, 'player_f_run_down_2.png'), runFrames[5]);

    console.log('[GEN_BIANCA_DOWN] Successfully generated and synchronized 16 Bianca South frames + 5 legacy compatibility frames in OUT_DIR and ASSETS_DIR.');
}

if (require.main === module) {
    generateBiancaDown();
}

module.exports = {
    generateBiancaDown,
    renderPoseBianca,
    BIANCA_WALK_POSES,
    BIANCA_RUN_POSES
};
