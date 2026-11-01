# BRIEFING — 2026-11-01T04:05:00Z

## Mission
Generate, articulate, verify, and synchronize realistic 8-frame walk and run movement sprites for Bianca (female protagonist) facing South / Down (`player_f_*_down_*`).

## 🔒 My Identity
- Archetype: worker
- Roles: implementer, qa, specialist
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bianca_s_gen2
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: M6 (Bianca South Sprites)

## 🔒 Key Constraints
- Exclusively responsible for Bianca (`f`) in direction South / Down (`down` / S).
- Dimensions: exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha channel transparency.
- UNIFESP visual design: Bianca (chestnut hair in high ponytail with front/side bangs, hazel-green eyes with distinctive eyelashes, warm peach skin, dark forest green hoodie with white UNIFESP logo and drawstrings, messenger bag strap from right shoulder diagonally down to left hip, dark denim jeans, charcoal sneakers).
- Biomechanical locomotion: 8-frame walk with bilateral leg motion across 2 tiles (frames 0..3 left stride, frames 4..7 right stride) with knee flexion, torso bob, passing position, and heel/toe movement. 8-frame run with dynamic forward lean (10-15°), 90° bent arms pumping, powerful leg extension, and airborne Flight Phase in frames 3 and 7 (both feet off ground).
- Maintain legacy compatibility files (`player_f_down_{0..2}.png` and `player_f_run_down_{1..2}.png`) consistent with new frames.
- Low-integrity permissions have been granted via icacls.
- Zero cheating / genuine implementation mandate: Maintain real state and real behavior.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T04:05:00Z

## Task Summary
- **What to build**: 
  - `assets/sprites/player_f_walk_down_{0..7}.png` (8 poses)
  - `assets/sprites/player_f_run_down_{0..7}.png` (8 poses)
  - `assets/sprites/player_f_down_{0..2}.png` (3 poses)
  - `assets/sprites/player_f_run_down_{1..2}.png` (2 poses)
- **Success criteria**:
  - Exactly 184x316, 32-bit ARGB with true alpha.
  - Single connected component, clean outlines, no stray pixels/artifacts.
  - Alternating leg movement across 8 walk frames and 8 run frames.
  - Biomechanical realism (flight phase in run frames 3 and 7, torso bob and knee flexion in walk).
  - Passing `sprite_tools/verify_dir.js down`.
- **Interface contracts**: PROJECT.md § Interface Contracts
- **Code layout**: PROJECT.md § Code Layout

## Key Decisions Made
- Use pure Node.js pipeline with `sprite_tools/png.js` and `sprite_tools/shared_rig.js` / `sprite_tools/gen_down.js`.
- Inspect existing `gen_down.js` to ensure Bianca parameters accurately reflect female ponytail, UNIFESP green hoodie, diagonal strap, jeans, and shoes.
- Generate and verify with `sprite_tools/verify_dir.js down`.

## Artifact Index
- `progress.md`: Liveness heartbeat and progress tracker.
- `DISPATCH.md`: Incoming dispatch message history.
- `handoff.md`: Final 5-component handoff report.

## Change Tracker
- **Files modified**: None yet
- **Build status**: Pending sprite generation
- **Pending issues**: None

## Quality Status
- **Build/test result**: Not run yet
- **Lint status**: N/A
- **Tests added/modified**: Verification script execution

## Loaded Skills
- None
