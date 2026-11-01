# BRIEFING — 2026-11-01T03:45:00Z

## Mission
Generate, articulate, verify, and deliver realistic movement sprites for Bruno South / Down (8 walk poses, 8 run poses, plus legacy compatibility poses) adhering to UNIFESP visual design and bilateral biomechanics.

## 🔒 My Identity
- Archetype: worker_subagent
- Roles: implementer, qa, specialist
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bruno_s
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: M2 - Bruno South Sprites

## 🔒 Key Constraints
- Exclusively responsible for Bruno (`m`) South / Down (`down` / S):
  - `assets/sprites/player_m_walk_down_{0..7}.png` (8 poses)
  - `assets/sprites/player_m_run_down_{0..7}.png` (8 poses)
  - `assets/sprites/player_m_down_{0..2}.png` (legacy walk poses)
  - `assets/sprites/player_m_run_down_{1..2}.png` (legacy run poses)
- Dimensions must be exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha transparency.
- UNIFESP visual design: Bruno (male protagonist, medium brown spiky hair, hazel-green eyes, dark forest green hoodie with white UNIFESP logo across chest and white drawstrings, messenger bag strap from right shoulder diagonally down to left hip, dark denim jeans, charcoal sneakers).
- Biomechanical locomotion:
  - 8-frame walk: Coordinated bilateral leg motion across 2 tiles (frames 0..3 left stride, frames 4..7 right stride) with knee flexion, torso bob, passing position, and heel/toe movement.
  - 8-frame run: Dynamic forward lean (10-15°), 90° bent arms pumping, powerful leg extension, and airborne Flight Phase in frames 3 and 7 (both feet off ground).
- Integrity: DO NOT CHEAT, do not fabricate results or hardcode fake tests. Maintain real state and real behavior.
- Write progress updates to `progress.md` and final handoff to `handoff.md`.
- Communicate completion to parent via send_message.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T03:45:00Z

## Task Summary
- **What to build**: 8 walk frames and 8 run frames for Bruno South + legacy files.
- **Success criteria**: 184x316 PNG, 32bpp ARGB, verified bilateral leg motion, no stray pixels, single connected component, contact sheet generated, verify_dir passes for down.
- **Interface contracts**: PROJECT.md § Interface Contracts
- **Code layout**: PROJECT.md § Code Layout

## Key Decisions Made
- Use Node.js engine and `sprite_tools/gen_down.js` / `shared_rig.js` / `png.js` pipeline.
- Verify reference paths and ensure high quality visual output.

## Artifact Index
- `assets/sprites/player_m_walk_down_{0..7}.png`
- `assets/sprites/player_m_run_down_{0..7}.png`
- `assets/sprites/player_m_down_{0..2}.png`
- `assets/sprites/player_m_run_down_{1..2}.png`
- `progress.md`
- `handoff.md`

## Change Tracker
- **Files modified**: None yet
- **Build status**: Pending
- **Pending issues**: Inspect sprite_tools and existing files

## Quality Status
- **Build/test result**: Pending
- **Lint status**: N/A
- **Tests added/modified**: sprite_tools/verify_dir.js validation

## Loaded Skills
- None explicitly requested to dump.
