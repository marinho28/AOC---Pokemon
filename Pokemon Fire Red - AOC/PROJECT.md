# Project: Pokemon Fire Red AOC — Realistic Movement Sprites Overhaul

## Architecture
- **Locomotion Articulation System**: 8-frame walk and 8-frame run cycles per direction and gender (128 total frames at 184x316 32-bit ARGB PNG).
- **Tooling Engine**: Node.js zero-dependency PNG codec (`sprite_tools/png.js`), biomechanical articulation rig (`sprite_tools/shared_rig.js`), directional generators (`sprite_tools/gen_{down,up,left,right}.js`), and algorithmic verifier (`sprite_tools/verify_dir.js`).
- **Rendering & Game Integration**: Win32 GDI+ / stb_image pipeline in `gui_battle.c` loading 32-bit top-down DIB sections, premultiplied BGRA, and rendering via `AlphaBlend` (`msimg32.dll`) scaled to 40x60 overworld bounding box with contact shadow.
- **Verification & Preview Tier**: Contact sheets (`contact_sheet_<dir>.png`) and interactive HTML5 preview viewer (`preview_sprites.html`) for user inspection before game deployment.

## Feature Inventory
| # | Feature | Description | Milestone | Source |
|---|---------|-------------|-----------|--------|
| 1 | Survey & Architecture | Code, asset, and environment survey | M0 (Done) | ORIGINAL_REQUEST |
| 2 | Bruno N Sprites | Bruno North (Up) 8 walk + 8 run + legacy poses | M1 | R1 (Subagent 1) |
| 3 | Bruno S Sprites | Bruno South (Down) 8 walk + 8 run + legacy poses | M2 | R1 (Subagent 2) |
| 4 | Bruno O Sprites | Bruno West (Left) 8 walk + 8 run + legacy poses | M3 | R1 (Subagent 3) |
| 5 | Bruno L Sprites | Bruno East (Right) 8 walk + 8 run + legacy poses | M4 | R1 (Subagent 4) |
| 6 | Bianca N Sprites | Bianca North (Up) 8 walk + 8 run + legacy poses | M5 | R1 (Subagent 5) |
| 7 | Bianca S Sprites | Bianca South (Down) 8 walk + 8 run + legacy poses | M6 | R1 (Subagent 6) |
| 8 | Bianca O Sprites | Bianca West (Left) 8 walk + 8 run + legacy poses | M7 | R1 (Subagent 7) |
| 9 | Bianca L Sprites | Bianca East (Right) 8 walk + 8 run + legacy poses | M8 | R1 (Subagent 8) |
| 10 | Independent Visual Inspection | Algorithmic and anatomical audit of all 128 frames | M9 | R2 |
| 11 | Contact Sheets & Interactive HTML Preview | Generate organized previews for user inspection | M10 | R2 |
| 12 | Code Integration & Build Verification | Verify `gui_battle.c` mapping and MinGW gcc compile | M11 | R3 |
| 13 | Forensic Integrity Audit & Acceptance Gate | Zero-tolerance audit, Challenger checks, final gate | M12 | Audit / Gate |

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| M0 | Survey Phase | Map assets, code, and tooling | none | DONE |
| M1-M4 | Bruno Directional Sprites | 4 parallel subagents for Bruno N, S, W, E | M0 | IN_PROGRESS |
| M5-M8 | Bianca Directional Sprites | 4 parallel subagents for Bianca N, S, W, E | M0 | IN_PROGRESS |
| M9 | Visual & Biomechanical Audit | Anatomical audit of leg alternation & freedom from flaws | M1-M8 | PLANNED |
| M10 | Previews & Contact Sheets | HTML5 interactive viewer & contact sheets for user | M1-M8 | PLANNED |
| M11 | GUI Code Integration & Compile | Confirm `gui_battle.c` loading & MinGW clean build | M1-M8 | PLANNED |
| M12 | Challenger & Forensic Audit Gate | Independent verification & gate evaluation | M9-M11 | PLANNED |

## Interface Contracts
### Subagents ↔ Assets
- Output directory: `assets/sprites/`
- Dimensions: 184 x 316 pixels, 32-bit ARGB PNG (`Format32bppArgb`), true alpha channel (alpha 0 for background, no colorkey).
- Naming format:
  - Walk: `player_{m,f}_walk_{up,down,left,right}_{0..7}.png`
  - Run: `player_{m,f}_run_{up,down,left,right}_{0..7}.png`
  - Legacy: `player_{m,f}_{up,down,left,right}_{0..2}.png` and `player_{m,f}_run_{up,down,left,right}_{1..2}.png`
- UNIFESP Design: Dark forest green hoodie (#185A28, #167440) with UNIFESP logo and white drawstrings, dark messenger bag (right shoulder to left hip), dark jeans (#203258), dark sneakers (#232326).
  - Bruno: Spiky brown hair, hazel-green eyes.
  - Bianca: Chestnut hair in high ponytail with bangs, hazel-green eyes with eyelashes.
- Gait Mechanics:
  - Walk: 8-frame bilateral cycle across two tiles (frames 0..3 left stride, 4..7 right stride).
  - Run: 8-frame cycle with 10-15° forward lean, 90° bent pumping arms, Flight Phase (both feet airborne in frames 3 and 7).

### Assets ↔ Game Engine (`gui_battle.c`)
- Function: `init_resources()` loads `player_{m,f}_walk_{down,up,left,right}_{0..7}.png` and `player_{m,f}_run_{down,up,left,right}_{0..7}.png` into `player_walk_sprites[2][4][8]` and `player_run_sprites[2][4][8]`.
- Rendering: `draw_alpha_bitmap` scales 184x316 to 40x60 on overworld canvas with shadow.

## Code Layout
- `assets/sprites/`: 184x316 PNG sprite files.
- `sprite_tools/`:
  - `png.js`: PNG codec (decodePng, encodePng).
  - `shared_rig.js`: Biomechanical articulation engine.
  - `gen_down.js`, `gen_up.js`, `gen_left.js`, `gen_right.js`: Directional generator scripts.
  - `verify_dir.js`: Direction verification and contact sheet generator.
  - `preview_sprites.html`: Interactive user preview viewer.
- `gui_battle.c`: Overworld movement and sprite animation engine.
- `main.c`, `battle.c`, `pokemon.c`, `types.c`: Game core modules.
- `.agents/teamwork/`: Metadata, handoffs, and agent coordination files.
