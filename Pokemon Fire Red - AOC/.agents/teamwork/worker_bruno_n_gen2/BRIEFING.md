# BRIEFING — 2026-11-01T03:57:00Z

## Mission
Generate high quality, biomechanically authentic 8-frame walk and run animations for Bruno facing North/Up (`up`), plus legacy compatibility frames, adhering strictly to UNIFESP visual design and 184x316 ARGB PNG specs.

## 🔒 My Identity
- Archetype: worker
- Roles: implementer, qa
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bruno_n_gen2
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: Bruno North Gen 2 Sprint

## 🔒 Key Constraints
- Exclusively own:
  - `assets/sprites/player_m_walk_up_{0..7}.png`
  - `assets/sprites/player_m_run_up_{0..7}.png`
  - `assets/sprites/player_m_up_{0..2}.png`
  - `assets/sprites/player_m_run_up_{1..2}.png`
- Dimensions: exactly 184 x 316, 32-bit ARGB PNG, true alpha transparency.
- UNIFESP visual design for Bruno North (rear view): spiky brown hair, dark forest green hoodie with hood and white drawstrings, messenger bag strap from right shoulder diagonally down to left hip with bag visible at left hip/back, dark denim jeans, charcoal sneakers.
- Biomechanics:
  - Walk: 8 frames, coordinated bilateral leg motion across 2 tiles (0..3 left stride, 4..7 right stride), knee flexion, torso bob, passing position, heel/toe movement.
  - Run: 8 frames, dynamic forward lean (10-15°), 90° bent arms pumping, powerful leg extension, airborne flight phase frames 3 & 7 (both feet off ground).
- Integrity mandate: genuine implementation, no cheating or facades.
- Verification: dimensions, single connected component, no stray pixels/white lines, alternating leg movement.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T03:57:00Z

## Task Summary
- **What to build**: 16 primary 8-frame sprites (`walk_up_0..7`, `run_up_0..7`) + 5 legacy sprites (`up_0..2`, `run_up_1..2`).
- **Success criteria**: Verification passes `sprite_tools/verify_dir.js up`, visual check confirms accurate rear view UNIFESP Bruno, proper flight phases, no artifact lines.
- **Interface contracts**: PROJECT.md
- **Code layout**: `assets/sprites/` and `sprite_tools/`

## Key Decisions Made
- [TBD]

## Artifact Index
- [TBD]

## Change Tracker
- **Files modified**: None yet
- **Build status**: Untested
- **Pending issues**: Initial investigation in progress

## Quality Status
- **Build/test result**: Pending
- **Lint status**: N/A
- **Tests added/modified**: sprite_tools/verify_dir.js verification
