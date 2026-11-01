# Handoff Report — Explorer Survey 1: Sprite Asset & Cadence Survey

- **Agent**: `explorer_survey_1`
- **Milestone**: Sprite Asset Survey, UNIFESP Design Analysis & Animation Cadence Specification
- **Target Audience**: Orchestrator (`6407590d-1adc-4676-bb83-0aa99ab1ebf3`) and 8 Dedicated Sprite Subagents

---

## 1. Observation

### 1.1 Existing Sprite Asset Catalog in `assets/sprites/`
A survey of `assets/sprites/` was performed using PowerShell inspection and direct file viewing (`view_file`).

- **Protagonist Bruno (`m`) Sprite Inventory**:
  - **8-Frame Walk Sprites** (32 files, 184x316, 32bpp ARGB):
    - `player_m_walk_down_0.png` through `player_m_walk_down_7.png` (8 files)
    - `player_m_walk_up_0.png` through `player_m_walk_up_7.png` (8 files)
    - `player_m_walk_left_0.png` through `player_m_walk_left_7.png` (8 files)
    - `player_m_walk_right_0.png` through `player_m_walk_right_7.png` (8 files)
  - **8-Frame Run Sprites** (32 files, 184x316, 32bpp ARGB):
    - `player_m_run_down_0.png` through `player_m_run_down_7.png` (8 files)
    - `player_m_run_up_0.png` through `player_m_run_up_7.png` (8 files)
    - `player_m_run_left_0.png` through `player_m_run_left_7.png` (8 files)
    - `player_m_run_right_0.png` through `player_m_run_right_7.png` (8 files)
  - **Legacy Walk Sprites (3-frame)** (12 files, 184x316, 32bpp ARGB):
    - `player_m_down_0.png`, `player_m_down_1.png`, `player_m_down_2.png`
    - `player_m_up_0.png`, `player_m_up_1.png`, `player_m_up_2.png`
    - `player_m_left_0.png`, `player_m_left_1.png`, `player_m_left_2.png`
    - `player_m_right_0.png`, `player_m_right_1.png`, `player_m_right_2.png`
  - **Presentation Portrait**:
    - `portrait_m.png` (184x316, 32bpp ARGB, 87.3 KB)
  - **Battle Front Sprites**:
    - `player_battle_front.png` (57x108 px) and `player_battle_front_x4.png` (228x432 px)

- **Protagonist Bianca (`f`) Sprite Inventory**:
  - **8-Frame Walk Sprites** (32 files, 184x316, 32bpp ARGB):
    - `player_f_walk_down_0.png` through `player_f_walk_down_7.png` (8 files)
    - `player_f_walk_up_0.png` through `player_f_walk_up_7.png` (8 files)
    - `player_f_walk_left_0.png` through `player_f_walk_left_7.png` (8 files)
    - `player_f_walk_right_0.png` through `player_f_walk_right_7.png` (8 files)
  - **8-Frame Run Sprites** (32 files, 184x316, 32bpp ARGB):
    - `player_f_run_down_0.png` through `player_f_run_down_7.png` (8 files)
    - `player_f_run_up_0.png` through `player_f_run_up_7.png` (8 files)
    - `player_f_run_left_0.png` through `player_f_run_left_7.png` (8 files)
    - `player_f_run_right_0.png` through `player_f_run_right_7.png` (8 files)
  - **Legacy Walk Sprites (3-frame)** (12 files, 184x316, 32bpp ARGB):
    - `player_f_down_0.png`, `player_f_down_1.png`, `player_f_down_2.png`
    - `player_f_up_0.png`, `player_f_up_1.png`, `player_f_up_2.png`
    - `player_f_left_0.png`, `player_f_left_1.png`, `player_f_left_2.png`
    - `player_f_right_0.png`, `player_f_right_1.png`, `player_f_right_2.png`
  - **Presentation Portrait**:
    - `portrait_f.png` (184x316, 32bpp ARGB, 79.2 KB)

- **Obsolete / Low-Res Legacy Sprites**:
  - `player_down.png`, `player_up.png`, `player_left.png`, `player_right.png` (4 files, 48x72 px)
  - `player_walk/player_{down,up,left,right}_{0..3}.png` (16 files, 48x72 px)

### 1.2 Pixel Dimensions, Format, Transparency & In-Game Scaling
From `gui_battle.c:400-457` and image analysis:
- **Dimensions**: Exactly **184 x 316 pixels** (aspect ratio 1 : 1.717).
- **Pixel Format**: True 32-bit ARGB PNG (`Format32bppArgb`), 8 bits per channel.
- **Transparency**: True Alpha Channel transparency (Alpha = 0 for background, Alpha = 255 for opaque pixels). **NO magenta (#FF00FF) colorkey is used.**
- **C Engine Loading**: In `gui_battle.c` (lines 400-438):
  ```c
  static HBITMAP load_png_to_hbitmap(HDC hdc, const char* filepath, int* out_w, int* out_h) {
      int w = 0, h = 0, comp = 0;
      unsigned char* data = stbi_load(filepath, &w, &h, &comp, 4);
      ...
      // Formato BGRA premultiplied para AlphaBlend
      dest[i * 4 + 0] = (unsigned char)((b * a) / 255);
      dest[i * 4 + 1] = (unsigned char)((g * a) / 255);
      dest[i * 4 + 2] = (unsigned char)((r * a) / 255);
      dest[i * 4 + 3] = a;
  }
  ```
- **In-Game Rendering & Scale**: In `gui_battle.c` (lines 4770-4772):
  ```c
  draw_contact_shadow(hdc, px + 20, base_py + 54, 18, 6, 110);
  draw_alpha_bitmap(hdc, px, py, 40, 60, hPlayer, sp_w, sp_h);
  ```
  The 184x316 sprite is drawn into a **40 x 60** pixel bounding box on the Overworld canvas with a soft elliptical contact shadow at `(px + 20, base_py + 54, 18, 6)`.

### 1.3 UNIFESP Visual Design Details
Visual analysis of `portrait_m.png`, `portrait_f.png`, `player_m_walk_down_0.png`, and `player_f_walk_down_0.png`:
- **Bruno (`m`)**:
  - **Gender / Role**: Male undergraduate student protagonist.
  - **Hair**: Medium brown (#563A29 to #3D2619), messy/spiky anime cut.
  - **Eyes**: Large hazel-green anime eyes (#3B5945) with crisp white highlight dots.
  - **Skin Tone**: Peach / light Caucasian (#F2BD99, shade #E0A07B).
  - **Hoodie (UNIFESP Official)**: Dark forest green (base #185A28, highlights #2E7D32, shadow #0D3813). Prominent white drawstrings at collar. Bold white printed lettering **"UNIFESP"** across the upper chest. Large kangaroo pocket across the lower front.
  - **Messenger Bag**: Dark moss-slate strap (#3D5A54 to #283933) worn crossbody from the **right shoulder** diagonally down across the chest to the **left hip**. From the rear view (`walk_up`), the bag flap is visibly slung across the lower left back/hip.
  - **Pants**: Classic dark denim blue jeans (#26354A, shadow #1A2536).
  - **Footwear**: Charcoal-black sneakers with dark soles (#232326 to #18181A).
- **Bianca (`f`)**:
  - **Gender / Role**: Female undergraduate student protagonist.
  - **Hair**: Chestnut/warm brown (#613C25 to #422616), styled into a sleek high **ponytail** held with a hair tie at the back of head, with soft front/side bangs framing her face and cheeks.
  - **Eyes**: Hazel-green (#385642), large anime eyes with distinct black upper eyelashes.
  - **Skin Tone**: Warm peach (#EBB089, shade #D6936E).
  - **Hoodie (UNIFESP Official)**: Identical dark forest green hoodie with white drawstrings, white printed **"UNIFESP"** lettering, and kangaroo pocket.
  - **Messenger Bag**: Same dark moss-slate crossbody strap worn from the **right shoulder** down to the **left hip**.
  - **Pants**: Dark denim blue jeans (#26354A).
  - **Footwear**: Charcoal-black sneakers with dark sole and lighter grey sole trim.

### 1.4 Animation Cadence and Movement System in Engine
Inspection of `gui_battle.c` lines 3770-3860 and 6158-6184:
- **Frame Rate**: Loop ticks at ~60 FPS.
- **Tile Step Duration**:
  - Walk: `g_ctx.max_step_frames = 16` (~266 ms per tile -> 4 engine ticks per sub-pose).
  - Run: `g_ctx.max_step_frames = 8` (~133 ms per tile -> 2 engine ticks per sub-pose).
- **Sub-pose Mapping per Tile (4 Poses per Step)**:
  ```c
  int sub_pose = (g_ctx.move_step_frame * 4) / g_ctx.max_step_frames;
  if (sub_pose < 0) sub_pose = 0;
  if (sub_pose > 3) sub_pose = 3;
  g_ctx.player_walk_frame = (g_ctx.walk_anim_cycle ? 4 : 0) + sub_pose;
  ```
- **Bilateral Leg Coordination across Two Tiles (8 Poses Total)**:
  - When moving across the 1st tile (`walk_anim_cycle == 0`): poses `0, 1, 2, 3` (Left leg driving).
  - At tile arrival: `walk_anim_cycle = 1 - walk_anim_cycle`.
  - When moving across the 2nd tile (`walk_anim_cycle == 1`): poses `4, 5, 6, 7` (Right leg driving).
  - When stationary/idle: `player_walk_frame = 0` (pose 0 doubles as the neutral idle stance).
- **Legacy Fallback Mapping in `gui_battle.c:6167-6181`**:
  - Walk: `int legacy_f = (f == 0 || f == 4) ? 0 : (f < 4) ? 1 : 2;`
    - Pose 0 and 4 -> Frame `0` (idle/neutral)
    - Poses 1, 2, 3 -> Frame `1` (left step)
    - Poses 5, 6, 7 -> Frame `2` (right step)
  - Run: `int legacy_rf = (f < 4) ? 1 : 2;`
    - Poses 0..3 -> Frame `1`
    - Poses 4..7 -> Frame `2`

### 1.5 Directly Observed Flaws in Existing Sprites
Direct visual inspection of existing PNG assets revealed severe defects:
1. **Walk Cycles Lack Articulation & Weight Transfer**:
   - In `player_m_walk_down_{0..7}.png`, the character's feet barely shuffle 1-2 pixels; the knees do not flex, the torso does not bounce or drop, and the arms remain statically stiff at the sides.
2. **Run Cycles Are Merely Clones of Walk Frames**:
   - In `player_m_run_down_{0..7}.png` and `player_f_run_down_{0..7}.png`, the characters stand 100% upright with no forward sprint lean, no arm flexion (elbows should be bent ~90° pumping), and no flight phase (where both feet leave the ground). The sprites appear as a walking character moving unnaturally fast.
3. **Severe Visual Glitches and Stray Pixels**:
   - In `player_f_run_up_2.png`: A prominent vertical white slash/line cuts through the ponytail and into the hoodie; black and white pixel corruptions are visible across the right hand.
   - In `player_m_run_left_*.png` and `player_m_walk_left_*.png`: Foot placement appears to slide along the ground rather than exhibiting proper heel-strike, roll, and toe-off phases.

---

## 2. Logic Chain

1. **Premise 1 (Engine Architecture)**:
   - `gui_battle.c` natively allocates arrays of size `[2][4][8]` for both `player_walk_sprites` and `player_run_sprites`.
   - The engine progresses through 4 sub-poses per tile traversed, requiring 2 tiles to complete the full 8-frame cycle (`walk_anim_cycle` toggles between 0 and 1).
   - Therefore, a complete animation cycle consists of exactly 8 frames (frames 0..3 for one leg, frames 4..7 for the contralateral leg).

2. **Premise 2 (Locomotion Biomechanics)**:
   - Real human walking consists of 4 distinct kinematic phases per leg step:
     - *Contact / Heel Strike* (initial ground touch)
     - *Down / Recoil / Cushion* (knee bends, center of mass dips)
     - *Passing / Mid-stance* (swing leg moves past stance leg, center of mass rises)
     - *High Point / Push-off* (calf extends, heel lifts, reaching forward)
   - Real human running differs fundamentally from walking:
     - Torso leans forward (~10° to 15°) to propel center of mass.
     - Arms are bent at the elbows (~80° to 90°) and pump in opposition to legs.
     - An *airborne flight phase* occurs after push-off where neither foot touches the ground.
   - The existing sprite files lack these dynamics, resulting in what the user described as "bizarrices" and lack of realism.

3. **Premise 3 (Technical & Visual Compatibility)**:
   - All files must be saved as 184x316 PNG with 32-bit ARGB (alpha channel) in `assets/sprites/`.
   - Legacy files `player_{m,f}_{down,up,left,right}_{0..2}.png` and `player_{m,f}_run_{down,up,left,right}_{1..2}.png` must remain present and synchronized.
   - The UNIFESP visual identity (forest green hoodie, white UNIFESP logo, drawstrings, messenger bag, jeans, sneakers, hair/skin traits) must be strictly maintained across all 128 new frames.

4. **Deduction & Task Division**:
   - The generation of 128 sprites (8 directions x 16 frames: 8 walk + 8 run) is divided into 8 dedicated subagents:
     - Subagent 1: Bruno (`m`) North / Up (8 walk + 8 run)
     - Subagent 2: Bruno (`m`) South / Down (8 walk + 8 run)
     - Subagent 3: Bruno (`m`) West / Left (8 walk + 8 run)
     - Subagent 4: Bruno (`m`) East / Right (8 walk + 8 run)
     - Subagent 5: Bianca (`f`) North / Up (8 walk + 8 run)
     - Subagent 6: Bianca (`f`) South / Down (8 walk + 8 run)
     - Subagent 7: Bianca (`f`) West / Left (8 walk + 8 run)
     - Subagent 8: Bianca (`f`) East / Right (8 walk + 8 run)

---

## 3. Caveats

1. **Engine In-Game Scaling**:
   - The sprites are authored at high-resolution 184x316 pixels, but the Overworld engine renders them at `40 x 60` pixels using Win32 `AlphaBlend`. Subtle pixel details under 2-3 pixels may become anti-aliased in the downscale; high-contrast silhouettes, distinct leg separation, and clear arm pumping are paramount.
2. **Camera Perspective**:
   - The game uses a 3/4 top-down perspective (GBA style). In North (Up) and South (Down) views, forward/backward leg motion appears as vertical foreshortening and foot placement; in West (Left) and East (Right) views, the full lateral stride is visible.
3. **Legacy Synchronization**:
   - Frame 0 of walk is used by `gui_battle.c` as the stationary idle pose when the player stops moving. Therefore, Frame 0 must be stable and balanced.

---

## 4. Conclusion

1. **Asset Dimensions & Format Confirmed**:
   - Exactly **184 x 316 pixels**, 32-bit ARGB PNG (`Format32bppArgb`), Alpha transparency (NO magenta).
2. **File Naming & Total Count**:
   - 8-frame walk: `player_{m,f}_walk_{down,up,left,right}_{0..7}.png` (64 files)
   - 8-frame run: `player_{m,f}_run_{down,up,left,right}_{0..7}.png` (64 files)
   - Legacy walk: `player_{m,f}_{down,up,left,right}_{0..2}.png` (24 files)
   - Legacy run: `player_{m,f}_run_{down,up,left,right}_{1..2}.png` (16 files)
   - Portraits: `portrait_{m,f}.png` (2 files)
3. **Motion Kinematics Specification for the 8 Subagents**:
   - **8-Frame Walk Cycle**:
     - `Frame 0`: Left foot contact / heel strike, right foot back in push-off. (Stationary idle compatible).
     - `Frame 1`: Left foot recoil / cushion, knee flexes, torso dips 2px.
     - `Frame 2`: Right leg passing position, knees flexed, body rises.
     - `Frame 3`: Left foot high push-off / heel rise, body at highest point, right foot reaches forward.
     - `Frame 4`: Right foot contact / heel strike, left foot back in push-off.
     - `Frame 5`: Right foot recoil / cushion, knee flexes, torso dips 2px.
     - `Frame 6`: Left leg passing position, knees flexed, body rises.
     - `Frame 7`: Right foot high push-off / heel rise, body at highest point, left foot reaches forward.
   - **8-Frame Run Cycle**:
     - Posture: Dynamic forward lean (10-15°), arms bent at 90° pumping with clenched fists, pronounced leg stride.
     - `Frame 0`: Left foot landing / contact on ball of foot. Right arm back, left arm forward.
     - `Frame 1`: Left leg compression / drive (deep knee bend, spring loaded).
     - `Frame 2`: Left foot push-off / full extension (explosive forward thrust).
     - `Frame 3`: Flight Phase / High Float (BOTH feet airborne! Right knee drives forward, left leg trails back).
     - `Frame 4`: Right foot landing / contact on ball of foot. Left arm back, right arm forward.
     - `Frame 5`: Right leg compression / drive (deep knee bend, spring loaded).
     - `Frame 6`: Right foot push-off / full extension.
     - `Frame 7`: Opposite Flight Phase / High Float (BOTH feet airborne! Left knee drives forward, right leg trails back).
4. **Visual Design Baseline**:
   - Bruno: Brown spiky hair, hazel-green eyes, peach skin, dark green UNIFESP hoodie with white "UNIFESP" text and drawstrings, crossbody messenger bag (strap right to left hip), dark jeans, charcoal sneakers.
   - Bianca: Chestnut hair in high ponytail with front/side bangs, hazel-green eyes with eyelashes, warm peach skin, identical UNIFESP hoodie and messenger bag, dark jeans, charcoal sneakers.

---

## 5. Verification Method

### 5.1 Verification Commands
1. **Verify Asset Dimensions & Format**:
   Run PowerShell to verify that any generated file is 184x316 with 32-bit ARGB:
   ```powershell
   Add-Type -AssemblyName System.Drawing
   $b = [System.Drawing.Bitmap]::FromFile("assets/sprites/player_m_walk_down_0.png")
   Write-Output "Dimensions: $($b.Width)x$($b.Height), Format: $($b.PixelFormat)"
   $b.Dispose()
   ```
   *Expected Result*: `Dimensions: 184x316, Format: Format32bppArgb`

2. **Verify Engine Compilation**:
   Verify that `gui_battle.c` compiles cleanly with the MinGW toolchain:
   ```powershell
   C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe
   ```
   *Expected Result*: Compilation exits with code 0 without errors.

3. **Verify Visual Artifacts & Leg Coordination**:
   Inspect contact sheets or individual PNGs to confirm:
   - Alternating bilateral leg motion across frames 0..3 and 4..7.
   - Absence of graphical glitches (such as the white slash in `player_f_run_up_2.png`).
   - Distinctive running posture (forward lean, bent pumping arms, flight phase) compared to walking.
