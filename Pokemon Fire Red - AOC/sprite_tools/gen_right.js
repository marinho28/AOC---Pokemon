// East (right - Leste) 8-Pose Walk & 8-Pose Run Sprite Generator for Bruno (m) & Bianca (f)
const fs = require('fs');
const path = require('path');
const {
    OUT_DIR,
    createEmpty,
    flipHorizontal,
    cleanConnectedComponents,
    reinforceOutline,
    loadCleanRef,
    warpRegion,
    save
} = require('./shared_rig');

// 8-frame Walk Cycle parameters articulated in base left coordinates, then mirrored via flipHorizontal() to face East (right)
// Half-cycle 1 (0..3): Near leg steps FORWARD-right (lit, planted low), Far leg pushes BACKWARD-left (shaded, lifted)
// Half-cycle 2 (4..7): Far leg steps FORWARD-right (shaded, lifted approach), Near leg pushes BACKWARD-left (lit, planted low)
const WALK_POSES = [
    // 0: Neutral / Passing 1 (Near leg starting forward, Far leg starting back)
    {
        bobY: 0, headDx: 0, torsoDx: 0,
        stride: 0.45,
        fwdFirst: false, // Back leg first (behind), Forward leg second (in front)
        fwdScaleY: 0.99, fwdDy: 0, fwdDx: -2, fwdShade: 1.05,
        backScaleY: 0.95, backDy: -4, backDx: 2, backShade: 0.84,
        armExtendX: 0.42, armExtendY: 0.96, armDy: 2, armShade: 0.96
    },
    // 1: Contact / Stride 1 (Near leg reaches forward-right, Far leg pushes back-left)
    {
        bobY: 1, headDx: 0, torsoDx: 0,
        stride: 0.86,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 1, fwdDx: -2, fwdShade: 1.08,
        backScaleY: 0.92, backDy: -8, backDx: 2, backShade: 0.80,
        armExtendX: 0.78, armExtendY: 0.98, armDy: -2, armShade: 0.90
    },
    // 2: Down / Peak Plant 1 (Full weight on Near forward leg, Far leg kicks up behind)
    {
        bobY: 2, headDx: -1, torsoDx: -1,
        stride: 1.00,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 1, fwdDx: -2, fwdShade: 1.10,
        backScaleY: 0.90, backDy: -11, backDx: 2, backShade: 0.78,
        armExtendX: 0.96, armExtendY: 1.00, armDy: -5, armShade: 0.88
    },
    // 3: Push-off 1 (Recovering toward center)
    {
        bobY: 1, headDx: 0, torsoDx: 0,
        stride: 0.72,
        fwdFirst: false,
        fwdScaleY: 0.98, fwdDy: -2, fwdDx: -1, fwdShade: 1.06,
        backScaleY: 0.93, backDy: -7, backDx: 1, backShade: 0.82,
        armExtendX: 0.66, armExtendY: 0.97, armDy: -1, armShade: 0.92
    },
    // 4: Neutral / Passing 2 (Far leg passing forward, Near leg passing back)
    {
        bobY: 0, headDx: 0, torsoDx: 0,
        stride: 0.46,
        fwdFirst: true, // Forward leg first (behind), Back leg second (in front)
        fwdScaleY: 0.94, fwdDy: -5, fwdDx: -2, fwdShade: 0.82,
        backScaleY: 0.99, backDy: 1, backDx: 2, backShade: 1.08,
        armExtendX: 0.48, armExtendY: 0.97, armDy: 0, armShade: 1.04
    },
    // 5: Contact / Stride 2 (Far leg reaches forward-right, Near leg pushes back-left)
    {
        bobY: 1, headDx: 0, torsoDx: 0,
        stride: 0.86,
        fwdFirst: true,
        fwdScaleY: 0.90, fwdDy: -9, fwdDx: -2, fwdShade: 0.78,
        backScaleY: 1.02, backDy: 3, backDx: 2, backShade: 1.14,
        armExtendX: 0.84, armExtendY: 1.00, armDy: -4, armShade: 1.06
    },
    // 6: Down / Peak Plant 2 (Max stride opposite phase)
    {
        bobY: 2, headDx: -1, torsoDx: -1,
        stride: 1.00,
        fwdFirst: true,
        fwdScaleY: 0.89, fwdDy: -11, fwdDx: -2, fwdShade: 0.76,
        backScaleY: 1.02, backDy: 3, backDx: 2, backShade: 1.15,
        armExtendX: 1.02, armExtendY: 1.00, armDy: -7, armShade: 1.08
    },
    // 7: Push-off 2 (Returning to Passing 1)
    {
        bobY: 1, headDx: 0, torsoDx: 0,
        stride: 0.72,
        fwdFirst: true,
        fwdScaleY: 0.93, fwdDy: -6, fwdDx: -1, fwdShade: 0.80,
        backScaleY: 1.00, backDy: 1, backDx: 1, backShade: 1.10,
        armExtendX: 0.68, armExtendY: 0.98, armDy: -3, armShade: 1.05
    }
];

// 8-frame Run Cycle parameters for East (right)
// Forward aerodynamic lean, smooth vertical bob, wider stride, higher foot kick & arm pump
const RUN_POSES = [
    // 0: Airborne / Passing 1
    {
        bobY: 0, headDx: -4, torsoDx: -3,
        stride: 0.52,
        fwdFirst: false,
        fwdScaleY: 0.96, fwdDy: -3, fwdDx: -3, fwdShade: 1.06,
        backScaleY: 0.90, backDy: -8, backDx: 2, backShade: 0.82,
        armExtendX: 0.52, armExtendY: 0.95, armDy: -6, armShade: 0.92
    },
    // 1: Drive / Contact 1 (Near leg drives forward-right, Far leg kicks high back-left)
    {
        bobY: 1, headDx: -5, torsoDx: -3,
        stride: 0.94,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 2, fwdDx: -3, fwdShade: 1.10,
        backScaleY: 0.86, backDy: -13, backDx: 2, backShade: 0.76,
        armExtendX: 0.92, armExtendY: 0.96, armDy: -11, armShade: 0.88
    },
    // 2: Peak Extension 1
    {
        bobY: 2, headDx: -5, torsoDx: -4,
        stride: 1.08,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 1, fwdDx: -3, fwdShade: 1.12,
        backScaleY: 0.84, backDy: -16, backDx: 3, backShade: 0.75,
        armExtendX: 1.08, armExtendY: 0.96, armDy: -15, armShade: 0.86
    },
    // 3: Recovery / Launch 1
    {
        bobY: 1, headDx: -5, torsoDx: -3,
        stride: 0.78,
        fwdFirst: false,
        fwdScaleY: 0.96, fwdDy: -4, fwdDx: -2, fwdShade: 1.08,
        backScaleY: 0.88, backDy: -11, backDx: 2, backShade: 0.80,
        armExtendX: 0.76, armExtendY: 0.95, armDy: -9, armShade: 0.90
    },
    // 4: Airborne / Passing 2
    {
        bobY: 0, headDx: -4, torsoDx: -3,
        stride: 0.54,
        fwdFirst: true,
        fwdScaleY: 0.88, fwdDy: -9, fwdDx: -3, fwdShade: 0.80,
        backScaleY: 0.98, backDy: 0, backDx: 2, backShade: 1.10,
        armExtendX: 0.60, armExtendY: 0.96, armDy: -8, armShade: 1.04
    },
    // 5: Drive / Contact 2 (Far leg drives forward-right, Near leg plants/pushes back-left)
    {
        bobY: 1, headDx: -5, torsoDx: -3,
        stride: 0.94,
        fwdFirst: true,
        fwdScaleY: 0.85, fwdDy: -13, fwdDx: -3, fwdShade: 0.75,
        backScaleY: 1.02, backDy: 4, backDx: 2, backShade: 1.16,
        armExtendX: 0.96, armExtendY: 0.96, armDy: -13, armShade: 1.08
    },
    // 6: Peak Extension 2
    {
        bobY: 2, headDx: -5, torsoDx: -4,
        stride: 1.08,
        fwdFirst: true,
        fwdScaleY: 0.84, fwdDy: -16, fwdDx: -3, fwdShade: 0.74,
        backScaleY: 1.02, backDy: 3, backDx: 3, backShade: 1.18,
        armExtendX: 1.12, armExtendY: 0.96, armDy: -16, armShade: 1.10
    },
    // 7: Recovery / Launch 2
    {
        bobY: 1, headDx: -5, torsoDx: -3,
        stride: 0.78,
        fwdFirst: true,
        fwdScaleY: 0.88, fwdDy: -11, fwdDx: -2, fwdShade: 0.78,
        backScaleY: 1.00, backDy: 0, backDx: 2, backShade: 1.12,
        armExtendX: 0.78, armExtendY: 0.96, armDy: -10, armShade: 1.06
    }
];

function renderRightPose(baseLeft, p) {
    const dst = createEmpty(baseLeft.w, baseLeft.h);

    const splitLegX = (y) => (y <= 264) ? (90 + (y - 226) * 0.26) : (100 - (y - 264) * 0.35);
    const isFrontArm = (x, y) => x < 70 && y >= 170 && y <= 230;
    const isFwdLeg = (x, y) => y >= 224 && !isFrontArm(x, y) && x < splitLegX(y);
    const isBackLeg = (x, y) => y >= 224 && !isFrontArm(x, y) && x >= splitLegX(y);
    const isTorso = (x, y) => y >= 122 && y <= 230 && !isFrontArm(x, y);
    const isHead = (x, y) => y <= 126;

    const renderFwdLeg = () => {
        warpRegion(
            baseLeft, dst,
            isFwdLeg,
            (x, y) => {
                const nx = 100 + (x - 100) * p.stride + p.fwdDx;
                const ny = 226 + (y - 226) * p.fwdScaleY + p.fwdDy + p.bobY;
                return [nx, ny];
            },
            p.fwdShade
        );
    };

    const renderBackLeg = () => {
        warpRegion(
            baseLeft, dst,
            isBackLeg,
            (x, y) => {
                const nx = 100 + (x - 100) * p.stride + p.backDx;
                const ny = 226 + (y - 226) * p.backScaleY + p.backDy + p.bobY;
                return [nx, ny];
            },
            p.backShade
        );
    };

    // 1. Render background leg first, then foreground leg second (overlapping at hip)
    if (p.fwdFirst) {
        renderFwdLeg();
        renderBackLeg();
    } else {
        renderBackLeg();
        renderFwdLeg();
    }

    // 2. Render Torso, Hoodie & Back Bag
    warpRegion(
        baseLeft, dst,
        isTorso,
        (x, y) => {
            const t = Math.max(0, Math.min(1, (226 - y) / 100));
            const nx = x + p.torsoDx * t;
            const ny = y + p.bobY;
            return [nx, ny];
        },
        1.0
    );

    // 3. Render Front-swinging Arm & Hand smoothly pivoted at shoulder (76, 170)
    warpRegion(
        baseLeft, dst,
        isFrontArm,
        (x, y) => {
            const nx = 76 + (x - 76) * p.armExtendX + p.torsoDx * 0.6;
            const ny = 170 + (y - 170) * p.armExtendY + p.armDy * ((y - 170) / 56) + p.bobY;
            return [nx, ny];
        },
        p.armShade
    );

    // 4. Render Head & Hair
    warpRegion(
        baseLeft, dst,
        isHead,
        (x, y) => {
            const nx = x + p.headDx;
            const ny = y + p.bobY;
            return [nx, ny];
        },
        1.0
    );

    cleanConnectedComponents(dst, 25);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 25);
    return flipHorizontal(dst);
}

function generateAllRight() {
    for (const gender of ['m', 'f']) {
        const baseLeft = loadCleanRef(gender, 'left');

        // Generate 8-pose Walk
        const walkImgs = [];
        for (let i = 0; i < 8; i++) {
            const img = renderRightPose(baseLeft, WALK_POSES[i]);
            walkImgs.push(img);
            save(path.join(OUT_DIR, `player_${gender}_walk_right_${i}.png`), img);
        }

        // Generate 8-pose Run (note: player_{gender}_run_right_{1,2}.png are part of 0..7)
        const runImgs = [];
        for (let i = 0; i < 8; i++) {
            const img = renderRightPose(baseLeft, RUN_POSES[i]);
            runImgs.push(img);
            save(path.join(OUT_DIR, `player_${gender}_run_right_${i}.png`), img);
        }

        // Legacy compatibility files (player_{m,f}_right_{0,1,2}.png)
        save(path.join(OUT_DIR, `player_${gender}_right_0.png`), walkImgs[0]);
        save(path.join(OUT_DIR, `player_${gender}_right_1.png`), walkImgs[1]);
        save(path.join(OUT_DIR, `player_${gender}_right_2.png`), walkImgs[5]);
    }
    console.log('Generated all East (right) walk, run, and legacy sprites for m and f.');
}

if (require.main === module) {
    generateAllRight();
}

module.exports = { generateAllRight };
