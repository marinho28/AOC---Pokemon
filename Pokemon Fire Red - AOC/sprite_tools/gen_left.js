// West (left - Oeste) 8-Pose Walk & 8-Pose Run Sprite Generator for Bruno (m) & Bianca (f)
// Features:
// - Full-thickness bilateral 2-leg alternation (Near leg steps forward in 0..3; Far leg steps forward in 4..7)
// - Genuine leg crossing/overlapping at Passing poses (0 and 4) without squishing leg width
// - Seamless shoulder-pinned arm swing (Far arm swings behind chest in 0..3; Near arm swings in front in 4..7)
// - Dynamic ponytail inertia for Bianca (f)
const {
    createEmpty,
    cleanConnectedComponents,
    reinforceOutline,
    loadCleanRef,
    warpRegion,
    saveBoth
} = require('./shared_rig');

const WALK_POSES = [
    // 0: Passing 1 (Legs cross under hip at full thickness: Near leg passing forward, Far leg passing back)
    {
        bobY: 0, headDx: 0, torsoDx: 0, ponyDx: 0, ponyDy: 0,
        fwdFirst: false, // Back (Far) leg drawn first behind, Forward (Near) leg drawn second in front
        fwdScaleY: 0.99, fwdDy: 0, fwdDx: +11, fwdShade: 1.06,
        backScaleY: 0.94, backDy: -5, backDx: -11, backShade: 0.80,
        armBehindTorso: true, armExtendX: 0.52, armExtendY: 0.96, armDy: 1, armShade: 0.86
    },
    // 1: Contact / Stride 1 (Near leg reaches forward-left on ground, Far leg extends back-right)
    {
        bobY: 1, headDx: -1, torsoDx: -1, ponyDx: 1, ponyDy: 1,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 2, fwdDx: -2, fwdShade: 1.12,
        backScaleY: 0.91, backDy: -8, backDx: +2, backShade: 0.78,
        armBehindTorso: true, armExtendX: 0.84, armExtendY: 0.98, armDy: -3, armShade: 0.82
    },
    // 2: Down / Peak Plant 1 (Full weight on Near forward leg, Far heel lifts behind)
    {
        bobY: 2, headDx: -1, torsoDx: -1, ponyDx: 2, ponyDy: 2,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 2, fwdDx: -4, fwdShade: 1.14,
        backScaleY: 0.89, backDy: -11, backDx: +4, backShade: 0.76,
        armBehindTorso: true, armExtendX: 0.96, armExtendY: 1.00, armDy: -5, armShade: 0.80
    },
    // 3: Push-off 1 (Recovering toward center)
    {
        bobY: 1, headDx: 0, torsoDx: 0, ponyDx: 1, ponyDy: 0,
        fwdFirst: false,
        fwdScaleY: 0.98, fwdDy: -1, fwdDx: +4, fwdShade: 1.08,
        backScaleY: 0.93, backDy: -7, backDx: -4, backShade: 0.80,
        armBehindTorso: true, armExtendX: 0.68, armExtendY: 0.97, armDy: -1, armShade: 0.84
    },
    // 4: Passing 2 (Legs cross under hip at full thickness: Far leg passing forward, Near leg passing back)
    {
        bobY: 0, headDx: 0, torsoDx: 0, ponyDx: 0, ponyDy: 0,
        fwdFirst: true, // Forward (Far) leg drawn first behind, Back (Near) leg drawn second in front
        fwdScaleY: 0.94, fwdDy: -5, fwdDx: +11, fwdShade: 0.80,
        backScaleY: 1.00, backDy: 1, backDx: -11, backShade: 1.08,
        armBehindTorso: false, armExtendX: 0.56, armExtendY: 0.97, armDy: -1, armShade: 1.04
    },
    // 5: Contact / Stride 2 (Far leg reaches forward-left, Near leg extends back-right)
    {
        bobY: 1, headDx: -1, torsoDx: -1, ponyDx: 1, ponyDy: 1,
        fwdFirst: true,
        fwdScaleY: 0.90, fwdDy: -9, fwdDx: -2, fwdShade: 0.76,
        backScaleY: 1.02, backDy: 3, backDx: +2, backShade: 1.14,
        armBehindTorso: false, armExtendX: 0.88, armExtendY: 1.00, armDy: -5, armShade: 1.08
    },
    // 6: Down / Peak Plant 2 (Max stride opposite phase)
    {
        bobY: 2, headDx: -1, torsoDx: -1, ponyDx: 2, ponyDy: 2,
        fwdFirst: true,
        fwdScaleY: 0.88, fwdDy: -11, fwdDx: -4, fwdShade: 0.74,
        backScaleY: 1.02, backDy: 3, backDx: +4, backShade: 1.16,
        armBehindTorso: false, armExtendX: 1.00, armExtendY: 1.00, armDy: -7, armShade: 1.10
    },
    // 7: Push-off 2 (Returning to Passing 1)
    {
        bobY: 1, headDx: 0, torsoDx: 0, ponyDx: 1, ponyDy: 0,
        fwdFirst: true,
        fwdScaleY: 0.92, fwdDy: -7, fwdDx: +4, fwdShade: 0.78,
        backScaleY: 1.01, backDy: 2, backDx: -4, backShade: 1.12,
        armBehindTorso: false, armExtendX: 0.72, armExtendY: 0.98, armDy: -3, armShade: 1.06
    }
];

const RUN_POSES = [
    // 0: Passing 1 (Legs cross tightly under torso at full thickness, Near knee driving forward)
    {
        bobY: 0, headDx: -5, torsoDx: -3, ponyDx: 3, ponyDy: 0,
        fwdFirst: false,
        fwdScaleY: 0.97, fwdDy: -1, fwdDx: +9, fwdShade: 1.08,
        backScaleY: 0.90, backDy: -8, backDx: -9, backShade: 0.80,
        armBehindTorso: true, armExtendX: 0.68, armExtendY: 0.96, armDy: -6, armShade: 0.84
    },
    // 1: Drive / Contact 1 (Near leg plants forward-left, Far leg kicks high back-right)
    {
        bobY: 1, headDx: -5, torsoDx: -3, ponyDx: 4, ponyDy: 1,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 2, fwdDx: -3, fwdShade: 1.14,
        backScaleY: 0.86, backDy: -13, backDx: +3, backShade: 0.75,
        armBehindTorso: true, armExtendX: 0.94, armExtendY: 0.96, armDy: -11, armShade: 0.80
    },
    // 2: Peak Extension 1 (Full drive thrust on Near leg, Far heel high behind)
    {
        bobY: 0, headDx: -5, torsoDx: -3, ponyDx: 4, ponyDy: 0,
        fwdFirst: false,
        fwdScaleY: 1.00, fwdDy: 1, fwdDx: -5, fwdShade: 1.16,
        backScaleY: 0.84, backDy: -16, backDx: +5, backShade: 0.74,
        armBehindTorso: true, armExtendX: 1.02, armExtendY: 0.96, armDy: -14, armShade: 0.78
    },
    // 3: Flight Phase 1 (Airborne float: BOTH feet off ground)
    {
        bobY: 0, headDx: -5, torsoDx: -3, ponyDx: 4, ponyDy: 0,
        fwdFirst: false,
        fwdScaleY: 0.91, fwdDy: -8, fwdDx: +2, fwdShade: 1.10,
        backScaleY: 0.85, backDy: -14, backDx: -2, backShade: 0.78,
        armBehindTorso: true, armExtendX: 0.84, armExtendY: 0.96, armDy: -9, armShade: 0.82
    },
    // 4: Passing 2 (Legs cross tightly under torso at full thickness, Far knee driving forward)
    {
        bobY: 0, headDx: -5, torsoDx: -3, ponyDx: 3, ponyDy: 0,
        fwdFirst: true,
        fwdScaleY: 0.89, fwdDy: -8, fwdDx: +9, fwdShade: 0.80,
        backScaleY: 1.00, backDy: 2, backDx: -9, backShade: 1.10,
        armBehindTorso: false, armExtendX: 0.68, armExtendY: 0.96, armDy: -7, armShade: 1.04
    },
    // 5: Drive / Contact 2 (Far leg plants forward-left, Near leg extends back-right)
    {
        bobY: 1, headDx: -5, torsoDx: -3, ponyDx: 4, ponyDy: 1,
        fwdFirst: true,
        fwdScaleY: 0.86, fwdDy: -13, fwdDx: -3, fwdShade: 0.74,
        backScaleY: 1.02, backDy: 3, backDx: +3, backShade: 1.16,
        armBehindTorso: false, armExtendX: 0.96, armExtendY: 0.98, armDy: -12, armShade: 1.08
    },
    // 6: Peak Extension 2 (Full drive thrust opposite phase)
    {
        bobY: 0, headDx: -5, torsoDx: -3, ponyDx: 4, ponyDy: 0,
        fwdFirst: true,
        fwdScaleY: 0.84, fwdDy: -16, fwdDx: -5, fwdShade: 0.72,
        backScaleY: 1.02, backDy: 2, backDx: +5, backShade: 1.18,
        armBehindTorso: false, armExtendX: 1.04, armExtendY: 0.98, armDy: -15, armShade: 1.10
    },
    // 7: Flight Phase 2 (Opposite airborne float: BOTH feet off ground)
    {
        bobY: 0, headDx: -5, torsoDx: -3, ponyDx: 4, ponyDy: 0,
        fwdFirst: true,
        fwdScaleY: 0.86, fwdDy: -13, fwdDx: +2, fwdShade: 0.76,
        backScaleY: 0.92, backDy: -7, backDx: -2, backShade: 1.12,
        armBehindTorso: false, armExtendX: 0.84, armExtendY: 0.96, armDy: -10, armShade: 1.06
    }
];

function renderLeftPose(base, p, gender = 'm') {
    const dst = createEmpty(base.w, base.h);

    const splitLegX = (y) => (y <= 264) ? (90 + (y - 226) * 0.26) : (100 - (y - 264) * 0.35);
    const isFrontArm = (x, y) => x < 70 && y >= 170 && y <= 230;
    const isFwdLeg = (x, y) => y >= 224 && !isFrontArm(x, y) && x < splitLegX(y);
    const isBackLeg = (x, y) => y >= 224 && !isFrontArm(x, y) && x >= splitLegX(y);
    const isTorso = (x, y) => y >= 122 && y <= 230 && !isFrontArm(x, y);
    const isPonytail = (x, y) => (gender === 'f') && (x >= 106 && y >= 32 && y <= 130);
    const isHeadMain = (x, y) => (y <= 126) && !isPonytail(x, y);

    const renderFwdLeg = () => {
        warpRegion(
            base, dst,
            isFwdLeg,
            (x, y) => {
                const t = Math.min(1, Math.max(0, (y - 224) / 48));
                const nx = x + (p.fwdDx || 0) * t;
                const ny = 226 + (y - 226) * p.fwdScaleY + (p.fwdDy || 0) * t + p.bobY;
                return [nx, ny];
            },
            p.fwdShade
        );
    };

    const renderBackLeg = () => {
        warpRegion(
            base, dst,
            isBackLeg,
            (x, y) => {
                const t = Math.min(1, Math.max(0, (y - 224) / 48));
                const nx = x + (p.backDx || 0) * t;
                const ny = 226 + (y - 226) * p.backScaleY + (p.backDy || 0) * t + p.bobY;
                return [nx, ny];
            },
            p.backShade
        );
    };

    const renderArm = () => {
        warpRegion(
            base, dst,
            isFrontArm,
            (x, y) => {
                // Pivot right at x=71 so the sleeve never separates from the chest at x=70
                const nx = 71 + (x - 71) * p.armExtendX + p.torsoDx * 0.6;
                const ny = 170 + (y - 170) * p.armExtendY + p.armDy * ((y - 170) / 56) + p.bobY;
                return [nx, ny];
            },
            p.armShade
        );
    };

    const renderTorso = () => {
        warpRegion(
            base, dst,
            isTorso,
            (x, y) => {
                const t = Math.max(0, Math.min(1, (226 - y) / 100));
                const nx = x + p.torsoDx * t;
                const ny = y + p.bobY;
                return [nx, ny];
            },
            1.0
        );
    };

    // 1. Render background leg first, then foreground near leg second
    if (p.fwdFirst) {
        renderFwdLeg();
        renderBackLeg();
    } else {
        renderBackLeg();
        renderFwdLeg();
    }

    // 2. Render Arm & Torso in depth order (Far Arm behind torso in 0..3; Near Arm in front of torso in 4..7)
    if (p.armBehindTorso) {
        renderArm();
        renderTorso();
    } else {
        renderTorso();
        renderArm();
    }

    // 3. Render Head, Bangs & Face
    warpRegion(
        base, dst,
        isHeadMain,
        (x, y) => {
            const nx = x + p.headDx;
            const ny = y + p.bobY;
            return [nx, ny];
        },
        1.0
    );

    // 4. Render Bianca's Ponytail with dynamic inertia
    if (gender === 'f') {
        const ponyDx = p.ponyDx || 0;
        const ponyDy = p.ponyDy || 0;
        warpRegion(
            base, dst,
            isPonytail,
            (x, y) => {
                const t = Math.min(1, Math.max(0, (x - 106) / 36));
                const nx = x + p.headDx + ponyDx * t;
                const ny = y + p.bobY + ponyDy * t;
                return [nx, ny];
            },
            1.0
        );
    }

    cleanConnectedComponents(dst, 25);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 25);
    return dst;
}

function generateAllLeft(targetGender = null) {
    const genders = targetGender ? [targetGender] : ['m', 'f'];
    for (const gender of genders) {
        const base = loadCleanRef(gender, 'left');

        // Generate 8-pose Walk
        const walkImgs = [];
        for (let i = 0; i < 8; i++) {
            const img = renderLeftPose(base, WALK_POSES[i], gender);
            walkImgs.push(img);
            saveBoth(`player_${gender}_walk_left_${i}.png`, img);
        }

        // Generate 8-pose Run
        const runImgs = [];
        for (let i = 0; i < 8; i++) {
            const img = renderLeftPose(base, RUN_POSES[i], gender);
            runImgs.push(img);
            saveBoth(`player_${gender}_run_left_${i}.png`, img);
        }

        // Legacy compatibility walk files (player_{m,f}_left_{0,1,2}.png)
        saveBoth(`player_${gender}_left_0.png`, walkImgs[0]);
        saveBoth(`player_${gender}_left_1.png`, walkImgs[1]);
        saveBoth(`player_${gender}_left_2.png`, walkImgs[5]);

        // Legacy compatibility run files (player_{m,f}_run_left_{1,2}.png)
        saveBoth(`player_${gender}_run_left_1.png`, runImgs[1]);
        saveBoth(`player_${gender}_run_left_2.png`, runImgs[5]);
    }
    console.log(`Generated West (left - O) walk, run, and legacy sprites for: ${genders.join(', ')}.`);
}

if (require.main === module) {
    const targetGender = process.argv[2] || null;
    generateAllLeft(targetGender);
}

module.exports = { generateAllLeft, renderLeftPose, WALK_POSES, RUN_POSES };
