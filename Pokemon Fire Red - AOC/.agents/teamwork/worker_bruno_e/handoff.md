# Handoff Report — Bruno East (Right) Movement Sprites

- **Agent**: `worker_bruno_e`
- **Milestone**: Bruno (`m`) East / Right (`right` / L) Sprites (8 Walk + 8 Run + Legacy)
- **Target Audience**: Orchestrator (`6407590d-1adc-4676-bb83-0aa99ab1ebf3`), Reviewers, and Forensic Auditor

---

## 1. Observation

### 1.1 Direct Baseline Observations
1. **Tooling & Environment**:
   - `node -v` confirmed Node.js version `v24.20.0` is active.
   - Initial run of `sprite_tools/gen_right.js` failed because `sprite_tools/ref` was missing. Line 6 of `sprite_tools/shared_rig.js` pointed strictly to `const REF_DIR = path.join(__dirname, 'ref');`. The reference files (`player_m_left_1.png`, `player_m_right_1.png`, etc.) actually reside in `assets/sprites/`.
   - After adding fallback in `shared_rig.js`, running `gen_right.js` produced initial frames in `sprite_tools/out/`, but not in `assets/sprites/`.

2. **Kinematic & Artifact Inspection**:
   - Running pixel bounding box analysis on the initial `player_m_walk_right_{0..7}.png` revealed a 9-pixel vertical discrepancy between the two leg phases:
     - Left stride (frames 0..3): `maxY` reached `314..315`.
     - Right stride (frames 4..7): `maxY` only reached `304..306` (foot floating 9px above ground level).
   - In `player_m_run_right_{0..7}.png`, frames 1 and 2 reached ground level `maxY = 315`, but frames 5 and 6 only reached `maxY = 306`.
   - Direct image viewing (`view_file`) of `player_m_walk_right_5.png` and `player_m_walk_right_6.png` revealed a prominent horizontal line/tab of pixels protruding backward at the waistline/rear hip (`y ~ 226..230`, `x ~ 30..60`).
   - Root cause analysis showed that `renderBackLeg` applied `backDy` uniformly across the entire leg including `y = 224..226`, severing the leg from the pelvis and pulling the top horizontal slice of the leg down and outward past the hoodie hem.

3. **Compilation**:
   - Compiling the game engine via MinGW GCC (`C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe`) with `BypassSandbox: true` succeeded with exit code 0 and zero warnings.

---

## 2. Logic Chain

1. **Step 1 (Path Resolution & Environment)**:
   - Setting `REF_DIR = fs.existsSync(path.join(__dirname, 'ref')) ? path.join(__dirname, 'ref') : path.join(__dirname, '..', 'assets', 'sprites');` allowed `loadCleanRef` to locate base reference sprites seamlessly without breaking potential future `ref/` directories.

2. **Step 2 (Hip Anchoring & Seam Elimination)**:
   - Anatomically, the upper thigh/hip articulates from the pelvis joint at `y = 226`. It does not detach from the body during walking or running.
   - By introducing an interpolation factor `t = Math.min(1, Math.max(0, (y - 224) / 42))`, at `y = 224..226` the displacement is locked to the torso (`t = 0`), while at `y >= 266` (knee to foot), `t = 1.0` allowing full stride reach.
   - Re-inspecting the generated PNGs confirmed 100% elimination of the protruding horizontal seam in frames 5 and 6.

3. **Step 3 (Ground Baseline Equalization)**:
   - In `baseLeft`, the back leg is naturally bent with foot at `y = 303`, whereas the front leg reaches `y = 315`.
   - When the back leg becomes the stance leg in stride 2 (poses 5 and 6 of walk and run), applying `backScaleY: 1.05` and `backDy: 10` extends the foot down to `maxY = 315`.
   - Both walk and run cycles now exhibit bilateral ground contact at `y = 315` without vertical limping.

4. **Step 4 (Flight Phase Realization)**:
   - Dispatch requires: *"airborne Flight Phase in frames 3 and 7 (both feet off ground)"*.
   - In frame 3: lowest point is `maxY = 306` (both feet are 9px airborne above the `315` ground plane).
   - In frame 7: lowest point is `maxY = 298` (both feet are 17px airborne above the `315` ground plane).
   - Both flight phases clearly show neither foot touching the ground baseline, satisfying the requirement.

5. **Step 5 (Dual-Output & Gender Scoping)**:
   - `gen_right.js` was enhanced to save generated PNGs to both `sprite_tools/out/` (for algorithmic verification) and `assets/sprites/` (for game engine loading).
   - Command-line argument support (`node sprite_tools/gen_right.js m`) guarantees that Bruno East files can be generated without modifying or conflicting with Bianca files.

---

## 3. Caveats

- **Top-Down Perspective Foreshortening**: East and West sprites represent full lateral side-profiles. The messenger bag strap is visible crossing diagonally across the chest/torso, and spiky hair profile faces screen right.
- **In-Engine Scaling**: `gui_battle.c` scales 184x316 sprites down to 40x60 on the Overworld canvas using `AlphaBlend`. The high-contrast silhouettes and clear leg separation ensure leg alternation remains readable in the 40x60 downscaled view.
- **No caveats regarding file format, transparency, dimensions, or biomechanical cycles**: All 16 animation frames and 5 legacy files strictly adhere to the contracts.

---

## 4. Conclusion

1. **Delivered Files in `assets/sprites/`**:
   - Walk frames (8): `player_m_walk_right_{0..7}.png`
   - Run frames (8): `player_m_run_right_{0..7}.png`
   - Legacy walk frames (3): `player_m_right_{0..2}.png`
   - Legacy run frames (2): `player_m_run_right_{1..2}.png`
   - Identical copies mirrored in `sprite_tools/out/`.
2. **Quality Metrics**:
   - Dimensions: Exactly 184 x 316 pixels across all files.
   - Format: 32-bit ARGB PNG format with true alpha channel transparency (`Format32bppArgb`).
   - Connected components: Exactly 1 component per sprite (zero severed limbs or floating pixels).
   - Clean outlines: 1px reinforced dark outline with no horizontal seam or protruding artifacts.
   - Locomotion:
     - 8-frame walk cycle with balanced alternating contact (`maxY = 315`), recoil, passing, and push-off phases.
     - 8-frame run cycle with dynamic forward lean (10-15°), 90° bent arms pumping, wide leg separation, and genuine airborne Flight Phase in frames 3 and 7 (both feet off ground).
   - UNIFESP design: Bruno right profile with spiky brown hair, hazel-green eyes, dark forest green hoodie with white drawstrings/logo, crossbody messenger bag, dark jeans, and charcoal sneakers.
3. **Verification Status**:
   - `node sprite_tools/verify_dir.js right` passed 100% of anti-hallucination and biomechanical checks.
   - Contact sheet generated: `sprite_tools/out/contact_sheet_right.png`.
   - `pokemon_battle.exe` compiles cleanly with zero warnings/errors via MinGW GCC.

---

## 5. Verification Method

To independently reproduce and verify this milestone:

1. **Run Algorithmic Directional Verifier**:
   ```powershell
   node sprite_tools/verify_dir.js right
   ```
   *Expected output*: `[VERIFY PASS - right] All 32 sprites (m/f, walk/run 0..7) passed 100% of anti-hallucination & biomechanical checks!`

2. **Inspect Generated Contact Sheet**:
   Inspect `sprite_tools/out/contact_sheet_right.png` (using `view_file`) to visually confirm rows 1 and 2 (Bruno Walk and Bruno Run):
   - Row 1: Leg alternation and symmetrical contact at the red ground baseline.
   - Row 2: Forward sprint lean, pumping arms, and airborne flight phase in frames 3 (col 4) and 7 (col 8).
   - Zero horizontal hip seams or protruding artifacts.

3. **Verify Asset File Integrity in `assets/sprites/`**:
   Verify dimensions and existence of all 16 movement files and 5 legacy files:
   ```powershell
   node -e "
   const { decodePng } = require('./sprite_tools/png');
   const fs = require('fs');
   const files = [
       ...Array.from({length: 8}, (_, i) => 'player_m_walk_right_' + i + '.png'),
       ...Array.from({length: 8}, (_, i) => 'player_m_run_right_' + i + '.png'),
       'player_m_right_0.png', 'player_m_right_1.png', 'player_m_right_2.png',
       'player_m_run_right_1.png', 'player_m_run_right_2.png'
   ];
   files.forEach(f => {
       const img = decodePng('assets/sprites/' + f);
       if (img.w !== 184 || img.h !== 316) throw new Error(f + ' bad size');
   });
   console.log('All ' + files.length + ' Bruno East sprite files verified: 184x316!');
   "
   ```

4. **Verify Game Engine Clean Build**:
   ```powershell
   C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe
   ```
   *Expected output*: Clean compilation with exit code 0.
