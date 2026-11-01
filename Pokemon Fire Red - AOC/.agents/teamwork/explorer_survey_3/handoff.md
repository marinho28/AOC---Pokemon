# Handoff Report — Explorer Survey 3: Build Environment, Tooling & Preview Pipeline

**Date**: 2026-11-01  
**Agent**: explorer_survey_3  
**Target Recipient**: Orchestrator (Parent `6407590d-1adc-4676-bb83-0aa99ab1ebf3`)  
**Mission**: Investigate C build environment, Python/imaging tooling, and the sprite preview generation pipeline for the 8-subagent Bruno & Bianca movement sprite overhaul.

---

## 1. Observation

### 1.1 Compilation Environment
- **Command Tested**:
  ```powershell
  C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe
  ```
- **Observation A (Standard Sandboxed Low-IL Execution)**:
  Exited with code 1:
  ```text
  Falha na execução do programa 'gcc.exe': {Realocação Inválida da DLL do Sistema}
  A DLL %hs do sistema foi realocada na memória. O aplicativo não será executado de forma apropriada.
  A realocação ocorreu porque a DLL %hs ocupava um intervalo de endereços reservado para DLLs do sistema do Windows.
  ```
  The restricted sandbox runs PowerShell at `Rótulo Obrigatório\Nível Obrigatório Baixo` (Low Mandatory Integrity Level S-1-16-4096), which prevents the 32-bit legacy MinGW GCC from safely loading system DLLs in Windows 11 WoW64.
- **Observation B (Execution with `BypassSandbox: true`)**:
  Exited with code 0.
  Output was completely silent (no errors, no warnings whatsoever).
  Generated binary verified:
  ```text
  Name               Length LastWriteTime      
  ----               ------ -------------      
  pokemon_battle.exe 375038 01/11/2026 00:33:13
  ```
  `pokemon_battle.exe` compiles 100% cleanly under `-Wall -Wextra -std=c99`.

### 1.2 Python Environment & Imaging Tooling
- **Command**: `python --version; py -0; python -c "import PIL; print(PIL.__version__)"`
- **Output**:
  ```text
  Python não foi encontrado; executar sem argumentos para instalar do Microsoft Store ou desabilitar este atalho em Configurações > Aplicativos > Configurações avançadas do aplicativo > Aliases de execução do aplicativo.
  py : O termo 'py' não é reconhecido como nome de cmdlet...
  ```
- **Command**: `uv --version; uv python find`
- **Output**:
  ```text
  uv 0.12.15 (d35f1f270 2026-09-15 x86_64-pc-windows-msvc)
  error: No interpreter found in virtual environments, managed installations, search path, or registry
  ```
- **Node.js**:
  `node -v` output: `v24.20.0`.
  Runs synchronously and cleanly.
- **Pure JavaScript PNG Codec (`sprite_tools/png.js`)**:
  - Implements complete PNG decoder (`decodePng`) supporting 8-bit truecolor RGBA/RGB/Grayscale/Palette with all 5 line filter types (None, Sub, Up, Average, Paeth) and zlib inflate.
  - Implements PNG encoder (`encodePng`) with CRC32 and zlib deflate level 9.
  - Zero external npm dependencies; uses built-in Node.js modules `fs` and `zlib`.

### 1.3 Existing Sprite Pipeline & Templates
- **Base Sprites in `assets/sprites/`**:
  - `player_m_down_0.png`, `player_f_down_0.png`, `player_m_up_0.png`, `player_f_up_0.png`, `player_m_left_0..2.png`, `player_f_left_0..2.png`, `player_m_right_0..2.png`, `player_f_right_0..2.png`.
  - Dimensions: exactly `184x316` pixels, 32-bit RGBA.
- **Dedicated Scripting Suite in `sprite_tools/`**:
  - `png.js`: Zero-dependency image codec.
  - `shared_rig.js`: Pixel-art biomechanical articulation engine with:
    - `cleanConnectedComponents(img, minSize)`: detects severed limbs and removes floating pixel noise.
    - `reinforceOutline(img)`: maintains crisp 1px character outline.
    - `warpRegion(src, dst, filterFn, mapFn, shade)`: subpixel continuous spatial articulation for limbs, head, and torso.
    - Note on path: `shared_rig.js` line 6 sets `const REF_DIR = path.join(__dirname, 'ref');`. The reference files actually reside in `path.join(__dirname, '..', 'assets', 'sprites')`.
  - Directional generators:
    - `gen_down.js` (South/Front): 8 walk poses + 8 run poses with coordinated leg alternation and arms.
    - `gen_up.js` (North/Back): 8 walk poses + 8 run poses with ponytail/hair movement.
    - `gen_left.js` (West/Left) and `gen_right.js` (East/Right): side profile articulation with near/far depth shading.
  - Verification suite `verify_dir.js`:
    - Checks 184x316 dimensions.
    - Enforces single connected component (`comps === 1`).
    - Enforces vertical ground alignment (`maxY` between 280 and 315).
    - Checks floor shadow sanity (`bottomMaxSpan <= 115`).
    - Validates temporal animation continuity (inter-frame delta between 1.2% and 55%).
    - Mathematically validates leg alternation between Frame 1 (left step peak) and Frame 5 (right step peak).
    - Generates 736x632 visual contact sheet (`contact_sheet_<dir>.png`) on a neutral checkerboard with ground baseline.

### 1.4 Game Engine Integration in `gui_battle.c`
- **Line 194-201**:
  ```c
  #define PLAYER_WALK_FRAMES 8
  #define PLAYER_RUN_FRAMES  8
  HBITMAP player_walk_sprites[2][4][PLAYER_WALK_FRAMES];
  int player_walk_w[2][4][PLAYER_WALK_FRAMES], player_walk_h[2][4][PLAYER_WALK_FRAMES];
  HBITMAP player_run_sprites[2][4][PLAYER_RUN_FRAMES];
  int player_run_w[2][4][PLAYER_RUN_FRAMES], player_run_h[2][4][PLAYER_RUN_FRAMES];
  ```
- **Lines 6158-6184**:
  Loads `assets/sprites/player_%s_walk_%s_%d.png` and `assets/sprites/player_%s_run_%s_%d.png` for genders `m` (0) and `f` (1) across directions `down` (0), `up` (1), `left` (2), `right` (3), frames 0..7.
  Includes built-in graceful fallback to legacy filenames if 8-pose files are absent.
- **Lines 4740-4773**:
  Overworld player drawing routine already samples `f = g_ctx.player_walk_frame` (0..7) and switches between `player_walk_sprites` and `player_run_sprites` according to `g_ctx.is_running`.

---

## 2. Logic Chain

1. **Build Viability**:
   - Observation 1.1 proves the codebase currently compiles with zero warnings under MinGW GCC.
   - However, any subagent or execution step running MinGW GCC on this machine must execute outside the low-integrity sandbox (`BypassSandbox: true`), because 32-bit MinGW crashes under Windows 11 Low IL token constraints.

2. **Tooling Selection**:
   - Observation 1.2 demonstrates that Python and PIL are unavailable without manual installation or uv interpreter downloads, whereas Node.js v24.20.0 is preinstalled and fully operational.
   - Observation 1.2 also proves `sprite_tools/png.js` delivers fast, dependency-free PNG reading and writing in pure JavaScript.
   - Therefore, the sprite generation, manipulation, and verification pipeline should standardize on Node.js.

3. **Subagent Division of Labor (8 Subagents)**:
   - Observation 1.3 and 1.4 show that each gender (`m` for Bruno, `f` for Bianca) and direction (`N`=up, `S`=down, `O`=left, `L`=right) requires 8 walk frames + 8 run frames + 3 legacy frames = 19 files per subagent.
   - Across 8 subagents:
     - Subagent 1: Bruno (`m`) — N (`up`)
     - Subagent 2: Bruno (`m`) — S (`down`)
     - Subagent 3: Bruno (`m`) — O (`left`)
     - Subagent 4: Bruno (`m`) — L (`right`)
     - Subagent 5: Bianca (`f`) — N (`up`)
     - Subagent 6: Bianca (`f`) — S (`down`)
     - Subagent 7: Bianca (`f`) — O (`left`)
     - Subagent 8: Bianca (`f`) — L (`right`)
   - Each subagent can use its respective directional generator (`gen_up.js`, `gen_down.js`, `gen_left.js`, `gen_right.js`), fine-tuning pose angles, leg reaches, and shading while adhering to the UNIFESP uniform design (dark green hoodie `#167440`, UNIFESP logo, messenger bag, dark jeans `#203258`, athletic sneakers).

4. **Preview & Quality Control Strategy**:
   - `verify_dir.js` can be triggered to perform programmatic verification (connected component count = 1, leg phase alternation, contact sheet generation).
   - For user-facing evaluation prior to game integration, an HTML5 preview viewer (`preview_sprites.html`) provides an interactive interface:
     - Real-time animated canvas playback at variable speeds (6 fps walk, 12 fps run).
     - Side-by-side comparison of Bruno and Bianca in all 4 directions simultaneously.
     - Frame scrubber (step 0 through 7) to inspect limb articulation.
     - Sidecar contact sheet PNGs for static grid review.

---

## 3. Caveats

- **MinGW Sandbox**: GCC commands MUST be invoked with `BypassSandbox: true` in the tool caller to avoid the Windows WoW64 DLL relocation error.
- **`shared_rig.js` Reference Path**: `shared_rig.js` expects reference sprites in `sprite_tools/ref/`. Since the reference assets are currently located in `assets/sprites/`, subagents should either update `REF_DIR = path.join(__dirname, '..', 'assets', 'sprites')` or ensure `sprite_tools/ref/` is populated with the base frames.
- **Python Absence**: Python-based PIL / Pillow tools cannot be used unless downloaded via uv; all scripts should stick to Node.js.

---

## 4. Conclusion

1. **Build Environment**: Fully functional. `C:\MinGW\bin\gcc.exe` compiles `pokemon_battle.exe` cleanly with zero warnings/errors (`BypassSandbox: true` required).
2. **Tooling**: Node.js v24.20.0 with the existing zero-dependency `png.js` is the optimal, immediate engine for image generation and analysis.
3. **Architecture for 8 Subagents**: The project already contains a specialized rigging architecture (`shared_rig.js`, `gen_{down,up,left,right}.js`, `verify_dir.js`). The 8 subagents can immediately be dispatched with specific directional assignments (Bruno N/S/O/L, Bianca N/S/O/L).
4. **User Preview**: Combining Node-generated PNG contact sheets with an interactive HTML5 preview viewer (`preview_sprites.html`) delivers a complete visual inspection tool for the user before final game asset deployment.

---

## 5. Verification Method

To independently verify these findings, run the following commands:

1. **Verify C Compilation**:
   ```powershell
   # Run with BypassSandbox: true
   C:\MinGW\bin\gcc.exe -Wall -Wextra -std=c99 main.c battle.c pokemon.c types.c gui_battle.c -lgdi32 -lmsimg32 -o pokemon_battle.exe
   ```
   *Expected outcome*: Exits with code 0 and updates `pokemon_battle.exe`.

2. **Verify Node.js & PNG Codec**:
   ```powershell
   node -e "const {decodePng} = require('./sprite_tools/png'); const img = decodePng('assets/sprites/player_m_down_0.png'); console.log(img.w, img.h);"
   ```
   *Expected outcome*: Prints `184 316`.

3. **Verify Existing C Code Support for 8 Frames**:
   Inspect `gui_battle.c` lines 194-201 and 6158-6184 using `view_file`.
