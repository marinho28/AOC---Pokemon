// Generator for Bianca (f) North / Up Direction: 8 Walk Poses + 8 Run Poses + Legacy Compatibility
const fs = require('fs');
const path = require('path');
const { decodePng, encodePng, save } = require('./png');
const {
    OUT_DIR,
    createEmpty,
    cloneImg,
    getPx,
    setPx,
    cleanConnectedComponents,
    reinforceOutline,
    warpRegion
} = require('./shared_rig');

const ASSETS_DIR = path.join(__dirname, '..', 'assets', 'sprites');

// 1. Sanitize base sprite: load player_f_up_0.png and remove all historical artifacts
function loadCleanBiancaUpRef() {
    const raw = decodePng(path.join(ASSETS_DIR, 'player_f_up_0.png'));
    const clean = cloneImg(raw);
    const w = clean.w, h = clean.h;

    // A. Erase entire old left leg below hip (x < 92, y >= 238) including all stray bars/artifacts
    for (let y = 238; y < h; y++) {
        for (let x = 0; x < 92; x++) {
            const i = (y * w + x) * 4;
            clean.data[i+3] = 0;
        }
    }

    // B. Reconstruct complete anatomical left leg by mirroring the right leg (x >= 92, y >= 238)
    // Symmetrical axis at center x = 92: right leg at rx -> left leg at lx = 184 - rx.
    for (let y = 238; y <= 312; y++) {
        for (let rx = 92; rx <= 144; rx++) {
            const ri = (y * w + rx) * 4;
            if (clean.data[ri+3] > 128) {
                const lx = 184 - rx;
                if (lx >= 0 && lx < 92) {
                    const li = (y * w + lx) * 4;
                    clean.data[li] = clean.data[ri];
                    clean.data[li+1] = clean.data[ri+1];
                    clean.data[li+2] = clean.data[ri+2];
                    clean.data[li+3] = 255;
                }
            }
        }
    }

    // C. Remove dangling vertical artifacts between legs (x: 89..95, y: 235..255)
    for (let y = 235; y <= 255; y++) {
        for (let x = 89; x <= 95; x++) {
            const i = (y * w + x) * 4;
            if (clean.data[i+3] > 128 && clean.data[i] < 35 && clean.data[i+1] < 35 && clean.data[i+2] < 35) {
                // If not part of jeans fabric, clear it
                let touchesJeans = false;
                for (let dy = -2; dy <= 2; dy++) {
                    for (let dx = -2; dx <= 2; dx++) {
                        const ni = ((y + dy) * w + (x + dx)) * 4;
                        if (clean.data[ni+2] > 60 && clean.data[ni+2] > clean.data[ni]) touchesJeans = true;
                    }
                }
                if (!touchesJeans) clean.data[i+3] = 0;
            }
        }
    }

    // D. Clean hand regions completely (peach skin tone, crisp outline, no noise/red spots)
    function sanitizeHand(minX, maxX, minY, maxY) {
        for (let y = minY; y <= maxY; y++) {
            for (let x = minX; x <= maxX; x++) {
                const i = (y * w + x) * 4;
                if (clean.data[i+3] < 128) continue;
                const r = clean.data[i], g = clean.data[i+1], b = clean.data[i+2];
                // Keep green hoodie cuff at upper wrist
                if (g > r && g > b && y <= 217) continue;

                let isBorder = false;
                const dirs = [[-1,0],[1,0],[0,-1],[0,1]];
                for (const [dx, dy] of dirs) {
                    const ni = ((y + dy) * w + (x + dx)) * 4;
                    if (clean.data[ni+3] < 128) { isBorder = true; break; }
                }

                if (isBorder) {
                    clean.data[i] = 16; clean.data[i+1] = 18; clean.data[i+2] = 24; clean.data[i+3] = 255;
                } else {
                    if (y > maxY - 4 || x === minX + 1 || x === maxX - 1) {
                        clean.data[i] = 214; clean.data[i+1] = 147; clean.data[i+2] = 110; clean.data[i+3] = 255;
                    } else {
                        clean.data[i] = 235; clean.data[i+1] = 176; clean.data[i+2] = 137; clean.data[i+3] = 255;
                    }
                }
            }
        }
    }
    // Erase stray pixel hooks below hands
    for (let y = 246; y <= 260; y++) {
        for (let x = 20; x <= 60; x++) clean.data[(y * w + x) * 4 + 3] = 0;
        for (let x = 130; x <= 170; x++) clean.data[(y * w + x) * 4 + 3] = 0;
    }
    sanitizeHand(28, 52, 214, 245);
    sanitizeHand(136, 162, 214, 245);

    // E. Ponytail and head background fix:
    // Fill solid chestnut hair (#4F2E1B) and green hoodie (#185A28) so zero transparent holes exist
    for (let y = 100; y <= 150; y++) {
        for (let x = 74; x <= 118; x++) {
            const i = (y * w + x) * 4;
            if (clean.data[i+3] < 200) {
                if (y <= 138) {
                    clean.data[i] = 79; clean.data[i+1] = 46; clean.data[i+2] = 27; clean.data[i+3] = 255;
                } else {
                    clean.data[i] = 24; clean.data[i+1] = 90; clean.data[i+2] = 40; clean.data[i+3] = 255;
                }
            }
        }
    }
    // Clean black patch on ponytail
    for (let y = 104; y <= 120; y++) {
        for (let x = 104; x <= 112; x++) {
            const i = (y * w + x) * 4;
            if (clean.data[i+3] > 128 && clean.data[i] < 30) {
                clean.data[i] = 79; clean.data[i+1] = 46; clean.data[i+2] = 27; clean.data[i+3] = 255;
            }
        }
    }

    cleanConnectedComponents(clean, 20);
    reinforceOutline(clean);
    return cleanConnectedComponents(clean, 20);
}

// 8 Walk Poses for Bianca North
// Symmetrical bilateral leg motion across 2 tiles
// Frames 0..3: Left leg drives forward (leftMaxY > rightMaxY)
// Frames 4..7: Right leg drives forward (rightMaxY > leftMaxY)
const WALK_POSES = [
    // Half-cycle 1 (0..3 — Left step/lift forward, Right support/push)
    // Pose 0 (Neutral Idle / Contact Left)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.95, dy: -3, dx: 0, shade: 0.95 },
        lArm: { dy: -3, dx: 0, shade: 0.97 },
        rArm: { dy: +3, dx: 0, shade: 1.00 },
        ponytailDx: -1, ponytailDy: 0
    },
    // Pose 1 (Peak Stride Left / Reach & Cushion) -> left leg reaches maximum extension
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.03, dy: +3, dx: 0, shade: 1.02 },
        rLeg: { scaleY: 0.84, dy: -10, dx: 0, shade: 0.88 },
        lArm: { dy: -6, dx: -1, shade: 0.94 },
        rArm: { dy: +6, dx: +1, shade: 1.02 },
        ponytailDx: -3, ponytailDy: +1
    },
    // Pose 2 (Passing Position Left)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        rLeg: { scaleY: 0.91, dy: -5, dx: 0, shade: 0.93 },
        lArm: { dy: -3, dx: 0, shade: 0.97 },
        rArm: { dy: +3, dx: 0, shade: 1.00 },
        ponytailDx: -2, ponytailDy: 0
    },
    // Pose 3 (High Point Recovery Left)
    {
        bobY: -2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.98, dy: -1, dx: 0, shade: 0.98 },
        rLeg: { scaleY: 0.96, dy: -2, dx: 0, shade: 0.96 },
        lArm: { dy: 0, dx: 0, shade: 0.99 },
        rArm: { dy: 0, dx: 0, shade: 0.99 },
        ponytailDx: 0, ponytailDy: -1
    },
    // Half-cycle 2 (4..7 — Right step/lift forward, Left support/push)
    // Pose 4 (Contact Right)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.95, dy: -3, dx: 0, shade: 0.95 },
        rLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        lArm: { dy: +3, dx: 0, shade: 1.00 },
        rArm: { dy: -3, dx: 0, shade: 0.97 },
        ponytailDx: +1, ponytailDy: 0
    },
    // Pose 5 (Peak Stride Right / Reach & Cushion) -> right leg reaches maximum extension
    {
        bobY: +1, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.84, dy: -10, dx: 0, shade: 0.88 },
        rLeg: { scaleY: 1.03, dy: +3, dx: 0, shade: 1.02 },
        lArm: { dy: +6, dx: +1, shade: 1.02 },
        rArm: { dy: -6, dx: -1, shade: 0.94 },
        ponytailDx: +3, ponytailDy: +1
    },
    // Pose 6 (Passing Position Right)
    {
        bobY: 0, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.91, dy: -5, dx: 0, shade: 0.93 },
        rLeg: { scaleY: 1.01, dy: +1, dx: 0, shade: 1.00 },
        lArm: { dy: +3, dx: 0, shade: 1.00 },
        rArm: { dy: -3, dx: 0, shade: 0.97 },
        ponytailDx: +2, ponytailDy: 0
    },
    // Pose 7 (High Point Recovery Right)
    {
        bobY: -2, torsoDy: 0, torsoScaleY: 1.0, headDy: 0,
        lLeg: { scaleY: 0.96, dy: -2, dx: 0, shade: 0.96 },
        rLeg: { scaleY: 0.98, dy: -1, dx: 0, shade: 0.98 },
        lArm: { dy: 0, dx: 0, shade: 0.99 },
        rArm: { dy: 0, dx: 0, shade: 0.99 },
        ponytailDx: 0, ponytailDy: -1
    }
];

// 8 Run Poses for Bianca North (forward sprint lean, 90° arm pumps, Flight Phase at frames 3 and 7)
const RUN_POSES = [
    // Half-cycle 1 (0..3 — Left drive/kickback, ending in Flight Phase)
    // Pose 0 (Drive Contact Left)
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 1.03, dy: +2, dx: 0, shade: 1.02 },
        rLeg: { scaleY: 0.84, dy: -10, dx: 0, shade: 0.91 },
        lArm: { dy: -7, dx: -2, shade: 0.93 },
        rArm: { dy: +7, dx: +2, shade: 1.02 },
        ponytailDx: -2, ponytailDy: -1
    },
    // Pose 1 (Peak Stride Left / Kickback Right)
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 1.05, dy: +4, dx: 0, shade: 1.03 },
        rLeg: { scaleY: 0.77, dy: -14, dx: 0, shade: 0.86 },
        lArm: { dy: -10, dx: -3, shade: 0.90 },
        rArm: { dy: +10, dx: +3, shade: 1.03 },
        ponytailDx: -3, ponytailDy: 0
    },
    // Pose 2 (Push-off Left / Flight Transition)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 0.98, dy: -1, dx: 0, shade: 0.99 },
        rLeg: { scaleY: 0.86, dy: -8, dx: 0, shade: 0.92 },
        lArm: { dy: -5, dx: -2, shade: 0.95 },
        rArm: { dy: +5, dx: +2, shade: 1.00 },
        ponytailDx: -2, ponytailDy: -1
    },
    // Pose 3 (Airborne Flight Phase 1 — BOTH feet off ground!)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 0.91, dy: -6, dx: 0, shade: 0.94 },
        rLeg: { scaleY: 0.91, dy: -6, dx: 0, shade: 0.94 },
        lArm: { dy: -1, dx: -1, shade: 0.98 },
        rArm: { dy: +1, dx: +1, shade: 0.98 },
        ponytailDx: -1, ponytailDy: -2
    },
    // Half-cycle 2 (4..7 — Right drive/kickback, ending in Flight Phase)
    // Pose 4 (Drive Contact Right)
    {
        bobY: 0, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 0.84, dy: -10, dx: 0, shade: 0.91 },
        rLeg: { scaleY: 1.03, dy: +2, dx: 0, shade: 1.02 },
        lArm: { dy: +7, dx: -2, shade: 1.02 },
        rArm: { dy: -7, dx: +2, shade: 0.93 },
        ponytailDx: +2, ponytailDy: -1
    },
    // Pose 5 (Peak Stride Right / Kickback Left)
    {
        bobY: +1, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 0.77, dy: -14, dx: 0, shade: 0.86 },
        rLeg: { scaleY: 1.05, dy: +4, dx: 0, shade: 1.03 },
        lArm: { dy: +10, dx: -3, shade: 1.03 },
        rArm: { dy: -10, dx: +3, shade: 0.90 },
        ponytailDx: +3, ponytailDy: 0
    },
    // Pose 6 (Push-off Right / Flight Transition)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 0.86, dy: -8, dx: 0, shade: 0.92 },
        rLeg: { scaleY: 0.98, dy: -1, dx: 0, shade: 0.99 },
        lArm: { dy: +5, dx: -2, shade: 1.00 },
        rArm: { dy: -5, dx: +2, shade: 0.95 },
        ponytailDx: +2, ponytailDy: -1
    },
    // Pose 7 (Airborne Flight Phase 2 — BOTH feet off ground!)
    {
        bobY: -1, torsoDy: +2, torsoScaleY: 0.96, headDy: +3,
        lLeg: { scaleY: 0.91, dy: -6, dx: 0, shade: 0.94 },
        rLeg: { scaleY: 0.91, dy: -6, dx: 0, shade: 0.94 },
        lArm: { dy: +1, dx: -1, shade: 0.98 },
        rArm: { dy: -1, dx: +1, shade: 0.98 },
        ponytailDx: +1, ponytailDy: -2
    }
];

function renderBiancaUpPose(base, pose) {
    const dst = createEmpty(base.w, base.h);
    const hipY = 238;
    const torsoPivotY = 195;

    // 1. Left Leg & Shoe (x < 92, y >= 230)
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

    // 3. Left Arm (x < 52, y = 152..244) anchored at shoulder y=156
    warpRegion(
        base, dst,
        (x, y) => x < 52 && y >= 152 && y <= 244,
        (x, y) => {
            const t = Math.max(0, Math.min(1.10, (y - 156) / 76));
            const nx = x + pose.lArm.dx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.lArm.dy * t;
            return [nx, ny];
        },
        pose.lArm.shade
    );

    // 4. Right Arm (x > 132, y = 152..244) anchored at shoulder y=156
    warpRegion(
        base, dst,
        (x, y) => x > 132 && y >= 152 && y <= 244,
        (x, y) => {
            const t = Math.max(0, Math.min(1.10, (y - 156) / 76));
            const nx = x + pose.rArm.dx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.rArm.dy * t;
            return [nx, ny];
        },
        pose.rArm.shade
    );

    // 5. Torso, Hoodie & Crossbody Bag (x = 46..138, y = 148..238)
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

    // 6. Head & Hair Base (SOLID foundation under ponytail — no cutout!)
    warpRegion(
        base, dst,
        (x, y) => y <= 156,
        (x, y) => [x, y + pose.bobY + pose.torsoDy + pose.headDy],
        1.0
    );

    // 7. Bianca's Ponytail (Rendered ON TOP with smooth sway anchored at hair tie y=98)
    warpRegion(
        base, dst,
        (x, y) => x >= 76 && x <= 116 && y >= 96 && y <= 145,
        (x, y) => {
            const t = Math.max(0, Math.min(1.0, (y - 98) / 44));
            const nx = x + pose.ponytailDx * t;
            const ny = y + pose.bobY + pose.torsoDy + pose.headDy + pose.ponytailDy * t;
            return [nx, ny];
        },
        1.0
    );

    // 8. Clean up and outline reinforcement
    cleanConnectedComponents(dst, 20);
    reinforceOutline(dst);
    cleanConnectedComponents(dst, 20);

    return dst;
}

function generateBiancaNorth() {
    console.log('Loading and sanitizing Bianca North base reference...');
    const base = loadCleanBiancaUpRef();

    const walkImgs = [];
    const runImgs = [];

    // Generate Walk 0..7
    for (let i = 0; i < 8; i++) {
        const img = renderBiancaUpPose(base, WALK_POSES[i]);
        walkImgs.push(img);
        save(path.join(ASSETS_DIR, `player_f_walk_up_${i}.png`), img);
        save(path.join(OUT_DIR, `player_f_walk_up_${i}.png`), img);
        console.log(`  Saved player_f_walk_up_${i}.png`);
    }

    // Generate Run 0..7
    for (let i = 0; i < 8; i++) {
        const img = renderBiancaUpPose(base, RUN_POSES[i]);
        runImgs.push(img);
        save(path.join(ASSETS_DIR, `player_f_run_up_${i}.png`), img);
        save(path.join(OUT_DIR, `player_f_run_up_${i}.png`), img);
        console.log(`  Saved player_f_run_up_${i}.png`);
    }

    // Legacy compatibility frames
    save(path.join(ASSETS_DIR, 'player_f_up_0.png'), walkImgs[0]);
    save(path.join(OUT_DIR, 'player_f_up_0.png'), walkImgs[0]);
    save(path.join(ASSETS_DIR, 'player_f_up_1.png'), walkImgs[1]);
    save(path.join(OUT_DIR, 'player_f_up_1.png'), walkImgs[1]);
    save(path.join(ASSETS_DIR, 'player_f_up_2.png'), walkImgs[5]);
    save(path.join(OUT_DIR, 'player_f_up_2.png'), walkImgs[5]);

    save(path.join(ASSETS_DIR, 'player_f_run_up_1.png'), runImgs[1]);
    save(path.join(OUT_DIR, 'player_f_run_up_1.png'), runImgs[1]);
    save(path.join(ASSETS_DIR, 'player_f_run_up_2.png'), runImgs[5]);
    save(path.join(OUT_DIR, 'player_f_run_up_2.png'), runImgs[5]);

    console.log('Successfully generated all 16 movement frames + 5 legacy compatibility frames for Bianca North!');
}

generateBiancaNorth();
