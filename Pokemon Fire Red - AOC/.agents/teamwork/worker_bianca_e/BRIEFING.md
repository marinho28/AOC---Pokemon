# BRIEFING — 2026-11-01T03:45:00Z

## Mission
Generate, verify, and deliver high-fidelity East / Right facing sprites for Bianca (female protagonist) walking and running (8-frame walk, 8-frame run, plus legacy compatibility frames) adhering to 184x316 ARGB PNG format and UNIFESP visual design.

## 🔒 My Identity
- Archetype: worker
- Roles: implementer, qa, specialist
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bianca_e
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: Bianca East/Right Sprites (Walk & Run & Legacy)

## 🔒 Key Constraints
- Integrity Mandate: genuine implementation, no dummy files, no hardcoded cheating.
- Only own and write to assigned files:
  - `assets/sprites/player_f_walk_right_{0..7}.png`
  - `assets/sprites/player_f_run_right_{0..7}.png`
  - `assets/sprites/player_f_right_{0..2}.png`
  - `assets/sprites/player_f_run_right_{1..2}.png`
  - Workspace folder `.agents/teamwork/worker_bianca_e/*`
- Dimensions: exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha channel transparency.
- UNIFESP visual design for Bianca: profile facing right, ponytail trailing back, dark forest green hoodie with white UNIFESP logo/drawstrings visible, messenger bag strap, dark denim jeans, charcoal sneakers.
- Biomechanical locomotion:
  - 8-frame walk: Full lateral leg stride showing alternating contact, recoil, passing, and push-off phases.
  - 8-frame run: Dynamic forward lean (10-15°), 90° bent arms pumping, wide leg separation, airborne Flight Phase in frames 3 and 7.
- Maintain legacy compatibility frames consistent with new frames.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T03:45:00Z

## Task Summary
- **What to build**: 8 walk frames, 8 run frames, and 5 legacy frames for Bianca facing right (`f_right`).
- **Success criteria**: 184x316, 32-bit ARGB PNG, connected component, clean outlines, smooth animation cycles, passing verify_dir.js checks.
- **Interface contracts**: PROJECT.md
- **Code layout**: sprite_tools/, assets/sprites/

## Key Decisions Made
- [TBD]

## Artifact Index
- `.agents/teamwork/worker_bianca_e/DISPATCH.md` — assignment dispatch
- `.agents/teamwork/worker_bianca_e/BRIEFING.md` — situational awareness
- `.agents/teamwork/worker_bianca_e/progress.md` — liveness heartbeat
- `.agents/teamwork/worker_bianca_e/handoff.md` — final handoff report

## Change Tracker
- **Files modified**: None yet
- **Build status**: Pending
- **Pending issues**: None

## Quality Status
- **Build/test result**: Pending verification
- **Lint status**: N/A
- **Tests added/modified**: `node sprite_tools/verify_dir.js right` (or similar)

## Loaded Skills
- None
