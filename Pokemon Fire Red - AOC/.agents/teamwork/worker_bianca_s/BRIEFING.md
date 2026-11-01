# BRIEFING — 2026-11-01T03:45:00Z

## Mission
Generate and verify 8-frame walk and 8-frame run sprites for Bianca (`player_f`) facing South / Down (`down`), plus legacy compatibility sprites, with authentic UNIFESP visual design and realistic biomechanical locomotion.

## 🔒 My Identity
- Archetype: worker_sprite_generator
- Roles: implementer, qa
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bianca_s
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: Bianca South / Down Sprite Generation & Quality Assurance

## 🔒 Key Constraints
- Owned files exclusively:
  - `assets/sprites/player_f_walk_down_{0..7}.png`
  - `assets/sprites/player_f_run_down_{0..7}.png`
  - `assets/sprites/player_f_down_{0..2}.png`
  - `assets/sprites/player_f_run_down_{1..2}.png`
- Dimensions: exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha channel transparency.
- Character design (Bianca): Chestnut hair in high ponytail with bangs, hazel-green eyes with distinctive eyelashes, warm peach skin, dark forest green hoodie with white UNIFESP logo and drawstrings, diagonal messenger bag strap (right shoulder to left hip), dark denim jeans, charcoal sneakers.
- Biomechanical motion:
  - 8-frame walk: 2-tile cycle (frames 0..3 left stride, frames 4..7 right stride), knee flexion, vertical torso bob, passing position, heel/toe movement.
  - 8-frame run: 10-15° forward lean, 90° bent arms pumping, flight phase in frames 3 and 7 (both feet off ground).
- Integrity mandate: No shortcuts, no dummy facades, real procedural/rig logic and verification.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T03:45:00Z

## Task Summary
- **What to build**: 16 primary sprites (8 walk down, 8 run down) + 5 legacy sprites (down_0..2, run_down_1..2) for Bianca (`f`).
- **Success criteria**: 184x316, 32-bit ARGB, clean alpha, biomechanically sound alternating strides and airborne run flight phases, pass verify_dir.js checks.
- **Interface contracts**: `PROJECT.md` & `sprite_tools/verify_dir.js`.

## Key Decisions Made
- [TBD]

## Artifact Index
- DISPATCH.md
- progress.md
- BRIEFING.md
- handoff.md (pending)

## Change Tracker
- **Files modified**: None yet
- **Build status**: Pending initial run
- **Pending issues**: None

## Quality Status
- **Build/test result**: Pending
- **Lint status**: N/A
- **Tests added/modified**: None yet

## Loaded Skills
- None
