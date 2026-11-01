# BRIEFING — 2026-11-01T03:44:00Z

## Mission
Generate and verify 16 biomechanically accurate high-resolution animation frames and legacy compatibility frames for Bianca (player_f) walking and running facing West / Left (left).

## 🔒 My Identity
- Archetype: worker
- Roles: implementer, qa
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bianca_w
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: M2 - Locomotion Engine Assets (Bianca Left / West)

## 🔒 Key Constraints
- Exclusively own Bianca (`f`) West / Left files:
  - `assets/sprites/player_f_walk_left_{0..7}.png`
  - `assets/sprites/player_f_run_left_{0..7}.png`
  - `assets/sprites/player_f_left_{0..2}.png`
  - `assets/sprites/player_f_run_left_{1..2}.png`
- Dimensions: exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha channel transparency.
- UNIFESP visual design: Bianca (female protagonist profile facing left, ponytail trailing back, dark forest green hoodie with white UNIFESP logo/drawstrings visible, messenger bag strap, dark denim jeans, charcoal sneakers).
- Biomechanical locomotion:
  - 8-frame walk: Full lateral leg stride showing alternating contact, recoil, passing, and push-off phases.
  - 8-frame run: Dynamic forward lean (10-15°), 90° bent arms pumping, wide leg separation, and airborne Flight Phase in frames 3 and 7 (both feet off ground).
- Integrity mandate: genuine implementation, real state and rendering logic, no fake/hardcoded outputs.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T03:44:00Z

## Task Summary
- **What to build**: 8 walk frames, 8 run frames, and legacy compatibility frames for Bianca facing left.
- **Success criteria**: All frames pass 184x316 dimension check, 32-bit ARGB PNG, single connected component, clean outlines, no sliding artifacts, alternating leg movement, flight phase in frames 3 & 7 of run, legacy frames aligned.
- **Interface contracts**: PROJECT.md, sprite_tools conventions.
- **Code layout**: assets/sprites/, sprite_tools/.

## Change Tracker
- **Files modified**: None yet.
- **Build status**: Untested.
- **Pending issues**: Need to inspect codebase and tools.

## Quality Status
- **Build/test result**: Not run yet.
- **Lint status**: N/A.
- **Tests added/modified**: sprite_tools/verify_dir.js left verification.

## Loaded Skills
- None.

## Key Decisions Made
- Initializing subagent environment and studying existing sprite_tools.

## Artifact Index
- DISPATCH.md — Assignment details
- BRIEFING.md — Subagent status and memory
- progress.md — Liveness heartbeat and step tracker
- handoff.md — Final completion report
