// North (up — Costas) 8-Pose Walk & 8-Pose Run Sprite Generator for Bruno (m) and Bianca (f)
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

// 8 Walk Poses (walk_up_0..7)
const WALK_POSES = [
    // Half-cycle 1 (0..3 — Left leg stepping forward/lifting away, Right leg pushing/planted)
    // Pose 0 (Contact Left)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.93, dy: -4, dx: 0, shade: 0.94 },
        rLeg: { scaleY: 1.02, dy: +2, dx: 0, shade: 1.00 },
        lArm: { dy: +4, dx: 0, shade: 1.00 },
        rArm: { dy: -4, dx: 0, shade: 0.96 },
        ponytailDx: -1, ponytailDy: 0
    },
    // Pose 1 (Down Left / Peak Lift)
    {
        bobY: +3, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.85, dy: -10, dx: 0, shade: 0.88 },
        rLeg: { scaleY: 1.04, dy: +3, dx: 0, shade: 1.02 },
        lArm: { dy: +7, dx: +1, shade: 1.02 },
        rArm: { dy: -7, dx: -1, shade: 0.93 },
        ponytailDx: -3, ponytailDy: +1
    },
    // Pose 2 (Passing Left)
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.90, dy: -6, dx: 0, shade: 0.92 },
        rLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        lArm: { dy: +4, dx: 0, shade: 1.00 },
        rArm: { dy: -4, dx: 0, shade: 0.96 },
        ponytailDx: -2, ponytailDy: 0
    },
    // Pose 3 (High Point)
    {
        bobY: -3, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.97, dy: -1, dx: 0, shade: 0.97 },
        rLeg: { scaleY: 0.95, dy: -3, dx: 0, shade: 0.95 },
        lArm: { dy: +1, dx: 0, shade: 0.99 },
        rArm: { dy: -1, dx: 0, shade: 0.98 },
        ponytailDx: 0, ponytailDy: -1
    },
    // Half-cycle 2 (4..7 — Right leg stepping forward/lifting away, Left leg pushing/planted)
    // Pose 4 (Contact Right)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.02, dy: +2, dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.93, dy: -4, dx: 0, shade: 0.94 },
        lArm: { dy: -4, dx: 0, shade: 0.96 },
        rArm: { dy: +4, dx: 0, shade: 1.00 },
        ponytailDx: +1, ponytailDy: 0
    },
    // Pose 5 (Down Right / Peak Lift)
    {
        bobY: +3, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.04, dy: +3, dx: 0, shade: 1.02 },
        rLeg: { scaleY: 0.85, dy: -10, dx: 0, shade: 0.88 },
        lArm: { dy: -7, dx: +1, shade: 0.93 },
        rArm: { dy: +7, dx: -1, shade: 1.02 },
        ponytailDx: +3, ponytailDy: +1
    },
    // Pose 6 (Passing Right)
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.90, dy: -6, dx: 0, shade: 0.92 },
        lArm: { dy: -4, dx: 0, shade: 0.96 },
        rArm: { dy: +4, dx: 0, shade: 1.00 },
        ponytailDx: +2, ponytailDy: 0
    },
    // Pose 7 (High Point)
    {
        bobY: -3, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.95, dy: -3, dx: 0, shade: 0.95 },
        rLeg: { scaleY: 0.97, dy: -1, dx: 0, shade: 0.97 },
        lArm: { dy: -1, dx: 0, shade: 0.98 },
        rArm: { dy: +1, dx: 0, shade: 0.99 },
        ponytailDx: 0, ponytailDy: -1
    }
];

// 8 Run Poses (run_up_0..7)
// Forward torso lean (head dy = +4 relative to torso, torso scaleY = 0.96), wider arm pump (dx = ±3px, dy = ±12px),
// smooth vertical bob across frames so adjacent frame diff < 55%, high heel kickback on lifted leg (scaleY = 0.76..0.84, dy = -15..-10px)
// vs planted drive leg (scaleY = 1.04..1.06, dy = +3..+5px).
const RUN_POSES = [
    // Half-cycle 1 (0..3 — Left leg kicked up, Right leg drive/planted)
    // Pose 0 (Drive Contact Left)
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.82, dy: -11, dx: +1, shade: 0.90 },
        rLeg: { scaleY: 1.04, dy: +3, dx: 0, shade: 1.02 },
        lArm: { dy: +8, dx: -2, shade: 1.02 },
        rArm: { dy: -8, dx: +2, shade: 0.92 },
        ponytailDx: -2, ponytailDy: 0
    },
    // Pose 1 (Peak Kickback Left / Deep Drive Right)
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.75, dy: -15, dx: +2, shade: 0.84 },
        rLeg: { scaleY: 1.06, dy: +4, dx: 0, shade: 1.04 },
        lArm: { dy: +12, dx: -3, shade: 1.04 },
        rArm: { dy: -12, dx: +3, shade: 0.88 },
        ponytailDx: -4, ponytailDy: +1
    },
    // Pose 2 (Push-off Recovery Left)
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.81, dy: -12, dx: +1, shade: 0.88 },
        rLeg: { scaleY: 1.03, dy: +2, dx: 0, shade: 1.01 },
        lArm: { dy: +8, dx: -2, shade: 1.01 },
        rArm: { dy: -8, dx: +2, shade: 0.92 },
        ponytailDx: -3, ponytailDy: 0
    },
    // Pose 3 (Flight / Airborne Suspension 1)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.93, dy: -4, dx: 0, shade: 0.95 },
        rLeg: { scaleY: 0.91, dy: -6, dx: 0, shade: 0.93 },
        lArm: { dy: +2, dx: -1, shade: 0.98 },
        rArm: { dy: -2, dx: +1, shade: 0.96 },
        ponytailDx: -1, ponytailDy: -1
    },
    // Half-cycle 2 (4..7 — Right leg kicked up, Left leg drive/planted)
    // Pose 4 (Drive Contact Right)
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.04, dy: +3, dx: 0, shade: 1.02 },
        rLeg: { scaleY: 0.82, dy: -11, dx: -1, shade: 0.90 },
        lArm: { dy: -8, dx: -2, shade: 0.92 },
        rArm: { dy: +8, dx: +2, shade: 1.02 },
        ponytailDx: +2, ponytailDy: 0
    },
    // Pose 5 (Peak Kickback Right / Deep Drive Left)
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.06, dy: +4, dx: 0, shade: 1.04 },
        rLeg: { scaleY: 0.75, dy: -15, dx: -2, shade: 0.84 },
        lArm: { dy: -12, dx: -3, shade: 0.88 },
        rArm: { dy: +12, dx: +3, shade: 1.04 },
        ponytailDx: +4, ponytailDy: +1
    },
    // Pose 6 (Push-off Recovery Right)
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 1.03, dy: +2, dx: 0, shade: 1.01 },
        rLeg: { scaleY: 0.81, dy: -12, dx: -1, shade: 0.88 },
        lArm: { dy: -8, dx: -2, shade: 0.92 },
        rArm: { dy: +8, dx: +2, shade: 1.01 },
        ponytailDx: +3, ponytailDy: 0
    },
    // Pose 7 (Flight / Airborne Suspension 2)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +4,
        lLeg: { scaleY: 0.91, dy: -6, dx: 0, shade: 0.93 },
        rLeg: { scaleY: 0.93, dy: -4, dx: 0, shade: 0.95 },
        lArm: { dy: -2, dx: -1, shade: 0.96 },
        rArm: { dy: +2, dx: +1, shade: 0.98 },
        ponytailDx: +1, ponytailDy: -1
    }
];

function renderUpPose(base, gender, pose) {
    const dst = createEmpty(base.w, base.h);
    const hipY = 238;
    const torsoPivotY = 195;

    // 1. Left Leg & Shoe (x < 92, y >= 230 so upper leg tucks cleanly under torso)
    warpRegion(
        base, dst,
        (x, y) => x < 92 && y >= 230,
        (x, y) => {
            const t = Math.max(0, (y - hipY) / 68);
            const nx = x + pose.lLeg.dx * t;
            const ny = hipY + (y - hipY) * pose.lLeg.scaleY + pose.lLeg.dy + pose.bobY;
            return [nx, ny];
        },
        pose.lLeg.shade
    );

    // 2. Right Leg & Shoe (x >= 92, y >= 230)
    warpRegion(
        base, dst,
        (x, y) => x >= 92 && y >= 230,
        (x, y) => {
            const t = Math.max(0, (y - hipY) / 68);
            const nx = x + pose.rLeg.dx * t;
            const ny = hipY + (y - hipY) * pose.rLeg.scaleY + pose.rLeg.dy + pose.bobY;
            return [nx, ny];
        },
        pose.rLeg.shade
    );

    // 3. Left Arm (x < 52, y = 152..244) — smoothly anchored at shoulder y=156
    warpRegion(
        base, dst,
        (x, y) => x < 52 && y >= 152 && y <= 244,
        (x, y) => {
            const t = Math.max(0, Math.min(1.15, (y - 156) / 76));
            const nx = x + pose.lArm.dx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.lArm.dy * t;
            return [nx, ny];
        },
        pose.lArm.shade
    );

    // 4. Right Arm (x > 132, y = 152..244) — smoothly anchored at shoulder y=156
    warpRegion(
        base, dst,
        (x, y) => x > 132 && y >= 152 && y <= 244,
        (x, y) => {
            const t = Math.max(0, Math.min(1.15, (y - 156) / 76));
            const nx = x + pose.rArm.dx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.rArm.dy * t;
            return [nx, ny];
        },
        pose.rArm.shade
    );

    // 5. Torso, Hoodie & Crossbody Bag (x = 46..138, y = 148..238)
    // Slight contralateral torso twist (dx) with arm swing for natural 3D back motion
    const twistDx = (pose.rArm.dy - pose.lArm.dy) * 0.08;
    warpRegion(
        base, dst,
        (x, y) => x >= 46 && x <= 138 && y >= 148 && y <= 238,
        (x, y) => {
            const wy = (y - 148) / 90;
            const nx = x + twistDx * Math.sin(wy * Math.PI);
            const ny = torsoPivotY + (y - torsoPivotY) * pose.torsoScaleY + pose.torsoDy + pose.bobY;
            return [nx, ny];
        },
        1.0
    );

    // 6. Head & Cap/Hair base (y <= 156)
    warpRegion(
        base, dst,
        (x, y) => {
            if (y > 156) return false;
            // For Bianca (f), separate the lower ponytail tail so we can sway it dynamically on top
            if (gender === 'f' && x >= 72 && x <= 116 && y >= 104 && y <= 156) return false;
            return true;
        },
        (x, y) => [x, y + pose.bobY + pose.torsoDy + pose.headDy],
        1.0
    );

    // 7. Bianca's Ponytail sway (x = 72..116, y = 96..156) anchored at hair tie (y = 98)
    if (gender === 'f') {
        warpRegion(
            base, dst,
            (x, y) => x >= 72 && x <= 116 && y >= 96 && y <= 156,
            (x, y) => {
                const t = Math.max(0, (y - 98) / 54);
                const nx = x + pose.ponytailDx * t;
                const ny = y + pose.bobY + pose.torsoDy + pose.headDy + pose.ponytailDy * t;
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

function generateAllUp() {
    for (const gender of ['m', 'f']) {
        const base = loadCleanRef(gender, 'up');
        const walkImgs = [];
        const runImgs = [];

        for (let i = 0; i < 8; i++) {
            const wImg = renderUpPose(base, gender, WALK_POSES[i]);
            const wPath = path.join(OUT_DIR, `player_${gender}_walk_up_${i}.png`);
            save(wPath, wImg);
            walkImgs.push(wImg);

            const rImg = renderUpPose(base, gender, RUN_POSES[i]);
            const rPath = path.join(OUT_DIR, `player_${gender}_run_up_${i}.png`);
            save(rPath, rImg);
            runImgs.push(rImg);
        }

        // Legacy compatibility files in out/
        save(path.join(OUT_DIR, `player_${gender}_up_0.png`), walkImgs[0]);
        save(path.join(OUT_DIR, `player_${gender}_up_1.png`), walkImgs[1]);
        save(path.join(OUT_DIR, `player_${gender}_up_2.png`), walkImgs[5]);
        save(path.join(OUT_DIR, `player_${gender}_run_up_1.png`), runImgs[1]);
        save(path.join(OUT_DIR, `player_${gender}_run_up_2.png`), runImgs[5]);
    }
    console.log('Generated all 32 North (up) walk/run sprites + 10 legacy sprites in out/');
}

generateAllUp();
