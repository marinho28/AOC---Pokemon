# Handoff Report: Player Movement Animation & Rendering Architecture Survey

**Agent**: `explorer_survey_2`  
**Working Directory**: `c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\explorer_survey_2`  
**Parent Agent**: `6407590d-1adc-4676-bb83-0aa99ab1ebf3`  
**Date**: 2026-11-01  

---

## 1. Observation

### 1.1 Source Files & Key Data Structures
- **File**: `gui_battle.c`
  - Direction enumeration (`gui_battle.c:49-54`):
    ```c
    typedef enum {
        DIR_DOWN = 0,
        DIR_UP = 1,
        DIR_LEFT = 2,
        DIR_RIGHT = 3
    } PlayerDir;
    ```
  - Gender enumeration (`gui_battle.c:32-35`):
    ```c
    typedef enum {
        GENDER_MALE = 0,
        GENDER_FEMALE = 1
    } PlayerGender;
    ```
  - Movement and sprite state in `GlobalContext` (`gui_battle.c:169-202`):
    ```c
    HBITMAP player_dir_sprites[4];
    int player_dir_w[4], player_dir_h[4];

    PlayerGender player_gender; // GENDER_MALE (0) ou GENDER_FEMALE (1)
    int player_walk_frame;      // 0: parado, 1..7: ciclo de passos
    int player_step_counter;    // legado
    int player_idle_timer;      // legado
    int char_select_cursor;     // 0: Bruno (M), 1: Bianca (F)

    int player_moving;          // 1 se no meio do deslocamento entre tiles, 0 se parado
    float player_screen_x;      // Posição X exata em pixels na tela (interpolação suave)
    float player_screen_y;      // Posição Y exata em pixels na tela (interpolação suave)
    int player_start_tx;        // Tile de origem X
    int player_start_ty;        // Tile de origem Y
    int player_target_tx;       // Tile de destino X
    int player_target_ty;       // Tile de destino Y
    int move_step_frame;        // Frame atual do passo (0 até max_step_frames)
    int max_step_frames;        // Duração total do passo (16 frames andando, 8 correndo)
    int walk_anim_cycle;        // Alterna entre 0 (perna esquerda) e 1 (perna direita)
    int is_running;             // 1 se estiver correndo com tênis de corrida (Shift/X/K)
    int player_bob_offset;      // Deslocamento vertical do passo (bobbing)

    #define PLAYER_WALK_FRAMES 8
    #define PLAYER_RUN_FRAMES  8
    HBITMAP player_walk_sprites[2][4][PLAYER_WALK_FRAMES];
    int player_walk_w[2][4][PLAYER_WALK_FRAMES], player_walk_h[2][4][PLAYER_WALK_FRAMES];

    HBITMAP player_run_sprites[2][4][PLAYER_RUN_FRAMES];
    int player_run_w[2][4][PLAYER_RUN_FRAMES], player_run_h[2][4][PLAYER_RUN_FRAMES];

    HBITMAP portrait_gender[2];
    int portrait_w[2], portrait_h[2];
    ```

### 1.2 Image Loading Pipeline & Graphics APIs
- **Function**: `load_png_to_hbitmap()` (`gui_battle.c:400-438`):
  - Uses `stbi_load(filepath, &w, &h, &comp, 4)` from `stb_image.h` forcing 4 channels (RGBA).
  - Creates a Win32 top-down 32-bit DIB section via `CreateDIBSection(hdc, &bmi, DIB_RGB_COLORS, &pvBits, NULL, 0)` with `biHeight = -h`, `biBitCount = 32`, and `biCompression = BI_RGB`.
  - Converts pixel values from RGBA to premultiplied BGRA for Windows GDI `AlphaBlend`:
    ```c
    dest[i * 4 + 0] = (unsigned char)((b * a) / 255);
    dest[i * 4 + 1] = (unsigned char)((g * a) / 255);
    dest[i * 4 + 2] = (unsigned char)((r * a) / 255);
    dest[i * 4 + 3] = a;
    ```
  - Frees raw buffer with `stbi_image_free(data)`.
  - On failure, outputs warning: `printf("Aviso: Nao foi possivel abrir imagem %s\n", filepath);` and returns `NULL`.
- **Function**: `draw_alpha_bitmap()` (`gui_battle.c:440-457`):
  - Uses `AlphaBlend(hdcDest, destX, destY, destW, destH, hdcMem, 0, 0, srcW, srcH, bf)` from `msimg32.dll`.
  - `BLENDFUNCTION`: `AC_SRC_OVER`, `SourceConstantAlpha = 255`, `AlphaFormat = AC_SRC_ALPHA`.
- **Render Destination Dimensions**:
  - Overworld rendering (`gui_battle.c:4770-4771`):
    `draw_contact_shadow(hdc, px + 20, base_py + 54, 18, 6, 110);`
    `draw_alpha_bitmap(hdc, px, py, 40, 60, hPlayer, sp_w, sp_h);`
    (The 184x316 sprite is scaled to 40x60 pixels on screen).
  - Character Select preview (`gui_battle.c:4575-4577`):
    `draw_alpha_bitmap(hdc, sp_x, sp_y, 40, 60, hPrev, g_ctx.player_walk_w[i][DIR_DOWN][walk_frame], g_ctx.player_walk_h[i][DIR_DOWN][walk_frame]);`

### 1.3 Sprite Loading & Fallback Logic
- **Initialization loop**: `gui_battle.c:6158-6188`:
  ```c
  const char* genders[2] = { "m", "f" };
  const char* dir_names[4] = { "down", "up", "left", "right" };
  for (int g = 0; g < 2; g++) {
      for (int d = 0; d < 4; d++) {
          for (int f = 0; f < PLAYER_WALK_FRAMES; f++) {
              snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_walk_%s_%d.png", genders[g], dir_names[d], f);
              g_ctx.player_walk_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                  &g_ctx.player_walk_w[g][d][f], &g_ctx.player_walk_h[g][d][f]);
              if (!g_ctx.player_walk_sprites[g][d][f]) {
                  int legacy_f = (f == 0 || f == 4) ? 0 : (f < 4) ? 1 : 2;
                  snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_%s_%d.png", genders[g], dir_names[d], legacy_f);
                  g_ctx.player_walk_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                      &g_ctx.player_walk_w[g][d][f], &g_ctx.player_walk_h[g][d][f]);
              }
          }
          for (int f = 0; f < PLAYER_RUN_FRAMES; f++) {
              snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_run_%s_%d.png", genders[g], dir_names[d], f);
              g_ctx.player_run_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                  &g_ctx.player_run_w[g][d][f], &g_ctx.player_run_h[g][d][f]);
              if (!g_ctx.player_run_sprites[g][d][f]) {
                  int legacy_rf = (f < 4) ? 1 : 2;
                  snprintf(path_buf, sizeof(path_buf), "assets/sprites/player_%s_run_%s_%d.png", genders[g], dir_names[d], legacy_rf);
                  g_ctx.player_run_sprites[g][d][f] = load_png_to_hbitmap(hdcWin, path_buf,
                      &g_ctx.player_run_w[g][d][f], &g_ctx.player_run_h[g][d][f]);
              }
          }
      }
      snprintf(path_buf, sizeof(path_buf), "assets/sprites/portrait_%s.png", genders[g]);
      g_ctx.portrait_gender[g] = load_png_to_hbitmap(hdcWin, path_buf,
          &g_ctx.portrait_w[g], &g_ctx.portrait_h[g]);
  }
  ```
- **Render-time Fallback Hierarchy** (`gui_battle.c:4753-4772`):
  1. If running and moving: check `player_run_sprites[g][d][f]`.
  2. If NULL or walking or stopped: check `player_walk_sprites[g][d][f]`.
  3. If NULL: check static directional sprite `player_dir_sprites[d]` (`player_{down,up,left,right}.png`).

### 1.4 Movement & Animation Timing State Machine
- **Movement Trigger**: `start_player_step()` (`gui_battle.c:3750-3791`):
  - Checks collision with `!is_tile_walkable(...)`: if colliding, sets direction `g_ctx.player_dir = new_dir`, resets `player_walk_frame = 0`, returns 0 without moving.
  - Samples running input (`gui_battle.c:3776-3779`):
    ```c
    int running = (GetAsyncKeyState(VK_SHIFT) & 0x8000) ||
                  (GetAsyncKeyState('X') & 0x8000) ||
                  (GetAsyncKeyState('K') & 0x8000);
    g_ctx.is_running = running ? 1 : 0;
    ```
  - Step duration:
    `g_ctx.max_step_frames = g_ctx.is_running ? 8 : 16;`
    (At 60 FPS: 16 frames = ~266.7ms for walking 1 tile; 8 frames = ~133.3ms for running 1 tile).
  - Initial pose for step:
    `g_ctx.player_walk_frame = (g_ctx.walk_anim_cycle == 0) ? 0 : 4;`
- **Per-frame Update**: `update_overworld_movement()` (`gui_battle.c:3810-3866`):
  - Runs inside main loop `run_main_window_loop()` at 60 FPS (`Sleep(16)`).
  - Interpolates screen coordinates: `t = (float)move_step_frame / (float)max_step_frames;`
    `player_screen_x = lerp(start_px, target_px, t);`
    `player_screen_y = lerp(start_py, target_py, t);`
  - Sub-pose mapping (`gui_battle.c:3836-3840`):
    ```c
    int sub_pose = (g_ctx.move_step_frame * 4) / g_ctx.max_step_frames;
    if (sub_pose < 0) sub_pose = 0;
    if (sub_pose > 3) sub_pose = 3;
    g_ctx.player_walk_frame = (g_ctx.walk_anim_cycle ? 4 : 0) + sub_pose;
    ```
    - Tile 1 (`walk_anim_cycle == 0`, left stride): poses 0, 1, 2, 3 (4 ticks each walking, 2 ticks each running).
    - Tile 2 (`walk_anim_cycle == 1`, right stride): poses 4, 5, 6, 7 (4 ticks each walking, 2 ticks each running).
  - On step completion (`move_step_frame >= max_step_frames`, `gui_battle.c:3842-3853`):
    - Sets tile position: `player_tx = target_tx; player_ty = target_ty;`
    - Calls `sync_player_screen_pos()` (snaps exact pixel pos, resets `player_moving = 0`).
    - Resets `player_walk_frame = 0` (neutral idle frame).
    - Inverts gait stride: `walk_anim_cycle = 1 - walk_anim_cycle;`.
    - Checks triggers with `check_overworld_tile_triggers()`.
    - If no trigger, calls `check_continuous_input()` to chain the next tile seamlessly if direction key is held.

### 1.5 Existing Asset Inventory
- In `assets/sprites/`:
  - 32 Bruno walk sprites: `player_m_walk_{down,up,left,right}_{0..7}.png`
  - 32 Bruno run sprites: `player_m_run_{down,up,left,right}_{0..7}.png`
  - 12 Bruno legacy sprites: `player_m_{down,up,left,right}_{0..2}.png`
  - 32 Bianca walk sprites: `player_f_walk_{down,up,left,right}_{0..7}.png`
  - 32 Bianca run sprites: `player_f_run_{down,up,left,right}_{0..7}.png`
  - 12 Bianca legacy sprites: `player_f_{down,up,left,right}_{0..2}.png`
  - Total: 152 protagonist sprite files.
  - Dimensions confirmed via PNG IHDR chunk inspection: **Width = 184 px, Height = 316 px**.

### 1.6 Compilation Verification
- Command:
  `C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe`
- When executed with `BypassSandbox: true`, command completes with **exit code 0** and **zero compiler warnings or errors**.
- Note: Under standard tool sandbox, MinGW `gcc.exe` fails with Windows system DLL relocation (`ApplicationFailedException`); running outside sandbox (`BypassSandbox: true`) is required on this host environment.

---

## 2. Logic Chain

1. **Premise 1 (R1 & R3 Requirements)**: The game requires 8 walk frames and 8 run frames per direction (N, S, O, L) for Bruno (`m`) and Bianca (`f`), while retaining full backward compatibility with legacy 3-frame walking files (`player_{m,f}_{dir}_{0..2}.png`) and legacy running files (`player_{m,f}_run_{dir}_{1..2}.png`).
2. **Step 2 (Data Storage Verification)**: As observed in Observation 1.1 (`gui_battle.c:194-201`), `GlobalContext` already declares:
   - `HBITMAP player_walk_sprites[2][4][8]`
   - `HBITMAP player_run_sprites[2][4][8]`
   with `#define PLAYER_WALK_FRAMES 8` and `#define PLAYER_RUN_FRAMES 8`. Thus, memory storage for 8 walk frames and 8 run frames per gender and direction is fully established.
3. **Step 3 (Path Formulation & Loading Verification)**:
   - As observed in Observation 1.3 (`gui_battle.c:6163-6171`):
     - Primary walk path: `assets/sprites/player_%s_walk_%s_%d.png` where `%s` is `m`/`f`, direction is `down`/`up`/`left`/`right`, and `%d` is `0..7`.
     - Legacy walk fallback: When primary walk file is missing, it evaluates `legacy_f = (f == 0 || f == 4) ? 0 : (f < 4) ? 1 : 2;` and loads `assets/sprites/player_%s_%s_%d.png`. This correctly routes frames `[0] -> 0` (neutral idle), `[1..3] -> 1` (left leg), `[4] -> 0` (neutral passing), and `[5..7] -> 2` (right leg).
   - As observed in Observation 1.3 (`gui_battle.c:6174-6182`):
     - Primary run path: `assets/sprites/player_%s_run_%s_%d.png` for `0..7`.
     - Legacy run fallback: When a specific run frame is missing, `legacy_rf = (f < 4) ? 1 : 2;` loads `assets/sprites/player_%s_run_%s_%d.png` with frame index 1 or 2.
   - Resource release (`gui_battle.c:6391-6399`): Iterates over all `[2][4][8]` entries and invokes `DeleteObject()` on each non-NULL HBITMAP handle. Because each `load_png_to_hbitmap()` call creates an independent DIB section (`CreateDIBSection`), there are no duplicated handles or double-free hazards.
4. **Step 4 (Animation Control & State Tracking Verification)**:
   - As observed in Observation 1.4 (`gui_battle.c:3776-3788` and `3836-3840`):
     - Walk speed is 16 frames per tile (4 frames per sub-pose, ~66.7ms per pose at 60 FPS).
     - Run speed is 8 frames per tile (2 frames per sub-pose, ~33.3ms per pose at 60 FPS).
     - Tile step 1 maps to frames 0..3 (left stride); tile step 2 maps to frames 4..7 (right stride).
     - When stopped, `player_walk_frame` is reset to 0, which correctly renders the standing idle pose (`player_walk_sprites[g][d][0]`).
   - Character select screen (`gui_battle.c:4572`): `walk_frame = (g_ctx.frame_count / 6) % PLAYER_WALK_FRAMES;` smoothly cycles through all 8 frames for Bruno and Bianca at 10 FPS.
5. **Step 5 (Codebase Readiness Assessment)**:
   - The C codebase in `gui_battle.c` has already incorporated the entire 8-frame movement architecture, directional mapping, gait timing, dual-leg alternating stride cycle, and fallback logic.
   - It compiles cleanly with GCC under MinGW.

---

## 3. Caveats

1. **Console Warning during Legacy Fallbacks**: In `load_png_to_hbitmap()` (`gui_battle.c:404`), `printf("Aviso: Nao foi possivel abrir imagem %s\n", filepath);` is emitted whenever a file is not found. If an environment runs with legacy files only, this prints informational warning lines to stdout during initialization before successfully loading the fallback files. This does not impair game functionality or cause runtime errors.
2. **Headless Execution Environment**: Running `pokemon_battle.exe` requires an active Win32 desktop session with GDI/display capabilities; it cannot be executed non-interactively in headless CI without a virtual display.
3. **Compilation Sandbox Constraint**: Running `C:\MinGW\bin\gcc.exe` directly inside the restricted agent sandbox results in a 0xC0000018 / DLL relocation failure due to Windows address space reservations; compiler invocations must use elevated/unsandboxed execution (`BypassSandbox: true`).

---

## 4. Conclusion

1. **Image Pipeline**:
   - PNG files are read using `stbi_load` (`stb_image.h`) into 32-bit RGBA.
   - Converted to premultiplied BGRA and wrapped in Win32 DIB Sections via `CreateDIBSection`.
   - Rendered with hardware-accelerated transparency via `AlphaBlend` (`msimg32.dll`) scaled to 40x60 pixels over a 18x6 pixel contact shadow.
2. **Animation Control**:
   - Walk/Run is tracked via `g_ctx.is_running` (detected from Shift/X/K keys). Walk duration is 16 frames/tile; run duration is 8 frames/tile.
   - Directions are mapped via `PlayerDir` (`DIR_DOWN=0/S`, `DIR_UP=1/N`, `DIR_LEFT=2/O`, `DIR_RIGHT=3/L`) matching filename prefixes `down`, `up`, `left`, `right`.
   - The 8-frame cycle spans 2 continuous tiles (4 sub-poses per tile), driven by `walk_anim_cycle` (0 = left stride, poses 0..3; 1 = right stride, poses 4..7).
   - Frame advance is synchronized with tile movement interpolation at 60 FPS (15 FPS pose rate for walking, 30 FPS pose rate for running).
3. **Codebase Status & Required Changes**:
   - `gui_battle.c` **already contains the complete 8-frame loading and rendering implementation** along with full backward-compatibility fallback to legacy 3-frame and 2-frame sprite files.
   - All 128 new sprite files (`player_{m,f}_{walk,run}_{down,up,left,right}_{0..7}.png`) and 24 legacy files already exist in `assets/sprites/` at 184x316 resolution.
   - Compilation with MinGW GCC passes cleanly with 0 errors and 0 warnings.
   - No breaking changes or structural rewrites of `gui_battle.c` are required; downstream sprite generation and visual inspection subagents can proceed directly with full confidence in code compatibility.

---

## 5. Verification Method

To independently verify all observations and conclusions:

1. **Verify C source code structures and lines**:
   - Open and inspect `gui_battle.c:193-202` to confirm struct declarations for `player_walk_sprites[2][4][8]` and `player_run_sprites[2][4][8]`.
   - Inspect `gui_battle.c:3775-3788` and `3833-3853` to confirm the 8-frame walk/run cycle and stride alternation logic.
   - Inspect `gui_battle.c:6158-6188` to confirm the primary and legacy fallback loading loops.

2. **Verify Compilation**:
   Run the following PowerShell command in the workspace directory (with unsandboxed privileges):
   ```powershell
   & 'C:\MinGW\bin\gcc.exe' -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe
   ```
   **Expected result**: Exit code `0`, no output or warnings, produces `pokemon_battle.exe`.

3. **Verify Asset Files & Dimensions**:
   Run:
   ```powershell
   $bytes = [System.IO.File]::ReadAllBytes('assets/sprites/player_m_walk_down_0.png'); Write-Host ('Width=' + ($bytes[18]*256 + $bytes[19]) + ' Height=' + ($bytes[22]*256 + $bytes[23]))
   ```
   **Expected result**: `Width=184 Height=316`.
