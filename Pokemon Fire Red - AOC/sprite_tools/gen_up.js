// North (up — Eixo N / Costas) 8-Pose Walk & 8-Pose Run Sprite Generator for Bruno (m) and Bianca (f)
const {
    createEmpty,
    cleanConnectedComponents,
    reinforceOutline,
    loadCleanRef,
    warpRegion,
    saveBoth
} = require('./shared_rig');

// 8 Walk Poses (walk_up_0..7): True bilateral alternation of both legs & arms
const WALK_POSES = [
    // Pose 0: Passing / Neutral 1 (Left foot starting lift, Right foot planted)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.94, dy: -4,  dx: 0, shade: 0.94 },
        rLeg: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.00 },
        lArm: { dy: +3, dx: 0, shade: 1.00 },
        rArm: { dy: -3, dx: 0, shade: 0.96 },
        ponytailDx: -1, ponytailDy: 0
    },
    // Pose 1: Contact / Stride 1 (Left leg advances forward/up, Right leg pushes down/back)
    {
        bobY: +2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.84, dy: -11, dx: +1, shade: 0.86 },
        rLeg: { scaleY: 1.04, dy: +4,  dx: 0,  shade: 1.03 },
        lArm: { dy: +7, dx: +1, shade: 1.02 },
        rArm: { dy: -7, dx: -1, shade: 0.92 },
        ponytailDx: -3, ponytailDy: +1
    },
    // Pose 2: Peak Stride 1
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.88, dy: -8,  dx: +1, shade: 0.90 },
        rLeg: { scaleY: 1.02, dy: +2,  dx: 0,  shade: 1.01 },
        lArm: { dy: +5, dx: 0, shade: 1.01 },
        rArm: { dy: -5, dx: 0, shade: 0.95 },
        ponytailDx: -2, ponytailDy: 0
    },
    // Pose 3: High Point / Transition 1
    {
        bobY: -2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.97, dy: -1,  dx: 0, shade: 0.98 },
        rLeg: { scaleY: 0.95, dy: -3,  dx: 0, shade: 0.95 },
        lArm: { dy: +1, dx: 0, shade: 0.99 },
        rArm: { dy: -1, dx: 0, shade: 0.98 },
        ponytailDx: 0, ponytailDy: -1
    },
    // Pose 4: Passing / Neutral 2 (Right foot starting lift, Left foot planted)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.01, dy: +1,  dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.94, dy: -4,  dx: 0, shade: 0.94 },
        lArm: { dy: -3, dx: 0, shade: 0.96 },
        rArm: { dy: +3, dx: 0, shade: 1.00 },
        ponytailDx: +1, ponytailDy: 0
    },
    // Pose 5: Contact / Stride 2 (Right leg advances forward/up, Left leg pushes down/back)
    {
        bobY: +2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.04, dy: +4,  dx: 0,  shade: 1.03 },
        rLeg: { scaleY: 0.84, dy: -11, dx: -1, shade: 0.86 },
        lArm: { dy: -7, dx: +1, shade: 0.92 },
        rArm: { dy: +7, dx: -1, shade: 1.02 },
        ponytailDx: +3, ponytailDy: +1
    },
    // Pose 6: Peak Stride 2
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.02, dy: +2,  dx: 0,  shade: 1.01 },
        rLeg: { scaleY: 0.88, dy: -8,  dx: -1, shade: 0.90 },
        lArm: { dy: -5, dx: 0, shade: 0.95 },
        rArm: { dy: +5, dx: 0, shade: 1.01 },
        ponytailDx: +2, ponytailDy: 0
    },
    // Pose 7: High Point / Transition 2
    {
        bobY: -2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.95, dy: -3,  dx: 0, shade: 0.95 },
        rLeg: { scaleY: 0.97, dy: -1,  dx: 0, shade: 0.98 },
        lArm: { dy: -1, dx: 0, shade: 0.98 },
        rArm: { dy: +1, dx: 0, shade: 0.99 },
        ponytailDx: 0, ponytailDy: -1
    }
];

// 8 Run Poses (run_up_0..7): Forward torso lean, energetic bilateral leg drive & heel kickback, aerial phase at 3 & 7
const RUN_POSES = [
    // Pose 0: Drive Entry Left
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.82, dy: -11, dx: +1, shade: 0.88 },
        rLeg: { scaleY: 1.04, dy: +3,  dx: 0,  shade: 1.02 },
        lArm: { dy: +8, dx: -2, shade: 1.02 },
        rArm: { dy: -8, dx: +2, shade: 0.92 },
        ponytailDx: -2, ponytailDy: 0
    },
    // Pose 1: Peak Heel Kickback Left / Full Drive Right
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.74, dy: -16, dx: +2, shade: 0.82 },
        rLeg: { scaleY: 1.06, dy: +5,  dx: 0,  shade: 1.04 },
        lArm: { dy: +12, dx: -3, shade: 1.04 },
        rArm: { dy: -12, dx: +3, shade: 0.88 },
        ponytailDx: -4, ponytailDy: +1
    },
    // Pose 2: Push-off Recovery Left
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.80, dy: -12, dx: +1, shade: 0.86 },
        rLeg: { scaleY: 1.03, dy: +2,  dx: 0,  shade: 1.01 },
        lArm: { dy: +8, dx: -2, shade: 1.01 },
        rArm: { dy: -8, dx: +2, shade: 0.92 },
        ponytailDx: -3, ponytailDy: 0
    },
    // Pose 3: Aerial Flight Phase 1 (both feet off ground)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.90, dy: -6,  dx: 0, shade: 0.95 },
        rLeg: { scaleY: 0.88, dy: -8,  dx: 0, shade: 0.92 },
        lArm: { dy: +2, dx: -1, shade: 0.98 },
        rArm: { dy: -2, dx: +1, shade: 0.96 },
        ponytailDx: -1, ponytailDy: -1
    },
    // Pose 4: Drive Entry Right
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.04, dy: +3,  dx: 0,  shade: 1.02 },
        rLeg: { scaleY: 0.82, dy: -11, dx: -1, shade: 0.88 },
        lArm: { dy: -8, dx: -2, shade: 0.92 },
        rArm: { dy: +8, dx: +2, shade: 1.02 },
        ponytailDx: +2, ponytailDy: 0
    },
    // Pose 5: Peak Heel Kickback Right / Full Drive Left
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.06, dy: +5,  dx: 0,  shade: 1.04 },
        rLeg: { scaleY: 0.74, dy: -16, dx: -2, shade: 0.82 },
        lArm: { dy: -12, dx: -3, shade: 0.88 },
        rArm: { dy: +12, dx: +3, shade: 1.04 },
        ponytailDx: +4, ponytailDy: +1
    },
    // Pose 6: Push-off Recovery Right
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.03, dy: +2,  dx: 0,  shade: 1.01 },
        rLeg: { scaleY: 0.80, dy: -12, dx: -1, shade: 0.86 },
        lArm: { dy: -8, dx: -2, shade: 0.92 },
        rArm: { dy: +8, dx: +2, shade: 1.01 },
        ponytailDx: +3, ponytailDy: 0
    },
    // Pose 7: Aerial Flight Phase 2 (both feet off ground)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.88, dy: -8,  dx: 0, shade: 0.92 },
        rLeg: { scaleY: 0.90, dy: -6,  dx: 0, shade: 0.95 },
        lArm: { dy: -2, dx: -1, shade: 0.96 },
        rArm: { dy: +2, dx: +1, shade: 0.98 },
        ponytailDx: +1, ponytailDy: -1
    }
];

function renderUpPose(base, gender, pose) {
    const dst = createEmpty(base.w, base.h);
    const hipY = 238;
    const torsoPivotY = 195;

    warpRegion(
        base, dst,
        (x, y) => x >= 52 && x < 92 && y >= 230,
        (x, y) => {
            const t = Math.max(0, (y - hipY) / 68);
            const nx = x + pose.lLeg.dx * t;
            const ny = hipY + (y - hipY) * pose.lLeg.scaleY + pose.lLeg.dy + pose.bobY;
            return [nx, ny];
        },
        pose.lLeg.shade
    );

    warpRegion(
        base, dst,
        (x, y) => x >= 92 && x <= 132 && y >= 230,
        (x, y) => {
            const t = Math.max(0, (y - hipY) / 68);
            const nx = x + pose.rLeg.dx * t;
            const ny = hipY + (y - hipY) * pose.rLeg.scaleY + pose.rLeg.dy + pose.bobY;
            return [nx, ny];
        },
        pose.rLeg.shade
    );

    const twistDx = (pose.rArm.dy - pose.lArm.dy) * 0.08;
    warpRegion(
        base, dst,
        (x, y) => x >= 50 && x <= 134 && y >= 148 && y <= 238,
        (x, y) => {
            const wy = (y - 148) / 90;
            const nx = x + twistDx * Math.sin(wy * Math.PI);
            const ny = torsoPivotY + (y - torsoPivotY) * pose.torsoScaleY + pose.torsoDy + pose.bobY;
            return [nx, ny];
        },
        1.0
    );

    warpRegion(
        base, dst,
        (x, y) => x < 52 && y >= 152 && y <= 258,
        (x, y) => {
            const nx = x;
            const ny = 156 + (y - 156) * (1 + pose.lArm.dy / 84) + pose.bobY + pose.torsoDy;
            return [nx, ny];
        },
        pose.lArm.shade
    );

    warpRegion(
        base, dst,
        (x, y) => x > 132 && y >= 152 && y <= 258,
        (x, y) => {
            const nx = x;
            const ny = 156 + (y - 156) * (1 + pose.rArm.dy / 84) + pose.bobY + pose.torsoDy;
            return [nx, ny];
        },
        pose.rArm.shade
    );

    warpRegion(
        base, dst,
        (x, y) => y <= 156,
        (x, y) => {
            let nx = x;
            let ny = y + pose.bobY + pose.torsoDy + pose.headDy;
            if (gender === 'f' && x >= 60 && x <= 124 && y >= 96 && y <= 156) {
                const wx = Math.sin(Math.PI * (x - 60) / 64);
                const wy = Math.max(0, (y - 96) / 56);
                nx += pose.ponytailDx * wx * wy;
                ny += pose.ponytailDy * wx * wy;
            }
            return [nx, ny];
        },
        1.0
    );

    cleanConnectedComponents(dst, 25);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 25);
    return dst;
}

function generateAllUp() {
    for (const gender of ['m', 'f']) {
        const base = loadCleanRef(gender, 'up');
        const walkImgs = [];
        const runImgs = [];

        for (let i = 0; i < 8; i++) {
            const wImg = renderUpPose(base, gender, WALK_POSES[i]);
            saveBoth(`player_${gender}_walk_up_${i}.png`, wImg);
            walkImgs.push(wImg);

            const rImg = renderUpPose(base, gender, RUN_POSES[i]);
            saveBoth(`player_${gender}_run_up_${i}.png`, rImg);
            runImgs.push(rImg);
        }

        saveBoth(`player_${gender}_up_0.png`, walkImgs[0]);
        saveBoth(`player_${gender}_up_1.png`, walkImgs[1]);
        saveBoth(`player_${gender}_up_2.png`, walkImgs[5]);
        saveBoth(`player_${gender}_run_up_1.png`, runImgs[1]);
        saveBoth(`player_${gender}_run_up_2.png`, runImgs[5]);
    }
    console.log('[GEN_UP] Generated all 32 North (up) walk/run sprites + 10 legacy sprites in out/ and assets/sprites/.');
}

if (require.main === module) {
    generateAllUp();
}

module.exports = { generateAllUp };
