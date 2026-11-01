// East (right - Leste) 8-Pose Walk & 8-Pose Run Sprite Generator for Bruno (m) & Bianca (f)
// Articulated from the clean West (left) rig and horizontally mirrored via flipHorizontal()
// Features:
// - True bilateral 2-leg alternation (Near leg steps forward in 0..3; Far leg steps forward in 4..7)
// - Genuine leg crossing at Passing poses (0 and 4)
// - 1x-per-cycle opposite-phase arm swing (Far arm swings forward behind chest in 0..3; Near arm swings forward in 4..7)
// - Dynamic ponytail inertia for Bianca (f)
const {
    flipHorizontal,
    loadCleanRef,
    saveBoth
} = require('./shared_rig');
const { renderLeftPose, WALK_POSES, RUN_POSES } = require('./gen_left');

function renderRightPose(baseLeft, p, gender = 'm') {
    return flipHorizontal(renderLeftPose(baseLeft, p, gender));
}

function generateAllRight(targetGender = null) {
    const genders = targetGender ? [targetGender] : ['m', 'f'];
    for (const gender of genders) {
        const baseLeft = loadCleanRef(gender, 'left');

        // Generate 8-pose Walk
        const walkImgs = [];
        for (let i = 0; i < 8; i++) {
            const img = renderRightPose(baseLeft, WALK_POSES[i], gender);
            walkImgs.push(img);
            saveBoth(`player_${gender}_walk_right_${i}.png`, img);
        }

        // Generate 8-pose Run
        const runImgs = [];
        for (let i = 0; i < 8; i++) {
            const img = renderRightPose(baseLeft, RUN_POSES[i], gender);
            runImgs.push(img);
            saveBoth(`player_${gender}_run_right_${i}.png`, img);
        }

        // Legacy compatibility walk files (player_{m,f}_right_{0,1,2}.png)
        saveBoth(`player_${gender}_right_0.png`, walkImgs[0]);
        saveBoth(`player_${gender}_right_1.png`, walkImgs[1]);
        saveBoth(`player_${gender}_right_2.png`, walkImgs[5]);

        // Legacy compatibility run files (player_{m,f}_run_right_{1,2}.png)
        saveBoth(`player_${gender}_run_right_1.png`, runImgs[1]);
        saveBoth(`player_${gender}_run_right_2.png`, runImgs[5]);
    }
    console.log(`Generated East (right - L) walk, run, and legacy sprites for: ${genders.join(', ')}.`);
}

if (require.main === module) {
    const targetGender = process.argv[2] || null;
    generateAllRight(targetGender);
}

module.exports = { generateAllRight, renderRightPose };
