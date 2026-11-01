# BRIEFING — 2026-11-01T04:22:00Z

## Mission
Generate, verify, and deliver high-fidelity North/Up (`up`) movement sprites for Bianca (`player_f`): 8-frame walk, 8-frame run, and 5 legacy compatibility sprites. Ensure biomechanically realistic bilateral locomotion, 184x316 dimensions, true 32-bit ARGB transparency, UNIFESP aesthetic consistency, and zero visual glitches (specifically resolving the white slash in hair and corrupted hand pixels).

## 🔒 My Identity
- Archetype: worker
- Roles: implementer, qa
- Working directory: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bianca_n
- Original parent: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Milestone: Bianca North/Up Sprites Generation & Verification

## 🔒 Key Constraints
- Files owned:
  - `assets/sprites/player_f_walk_up_{0..7}.png` (8 poses)
  - `assets/sprites/player_f_run_up_{0..7}.png` (8 poses)
  - `assets/sprites/player_f_up_{0..2}.png` (legacy walk poses)
  - `assets/sprites/player_f_run_up_{1..2}.png` (legacy run poses)
- Dimensions: exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha channel transparency.
- Character: Bianca (chestnut/warm brown hair in sleek high ponytail at back with hair tie, front/side bangs, dark forest green hoodie with hood, drawstrings, messenger bag strap from right shoulder to left hip, dark denim jeans, charcoal sneakers).
- Back view (facing Up / North): Character seen from behind. Ponytail hangs down center back, green hoodie with hood resting across upper back, crossbody strap from right shoulder to left hip, jeans, charcoal sneakers.
- Fix known glitches: ZERO white lines in hair, ZERO corrupted pixels on hands/limbs, clean outlines.
- Walk: 8 frames, bilateral leg movement across 2 tiles, knee flexion, torso bob, passing pos, heel/toe, ponytail sway.
- Run: 8 frames, dynamic forward lean (10-15°), 90° bent arms pumping, powerful leg extension, flight phase in frames 3 and 7, dynamic ponytail lift.
- No dummy/facade implementations.

## Current Parent
- Conversation ID: 6407590d-1adc-4676-bb83-0aa99ab1ebf3
- Updated: 2026-11-01T04:22:00Z

## Task Summary
- **What to build**: North/Up walk (8 frames) and run (8 frames) sprites for Bianca (`f`), plus legacy aliases.
- **Success criteria**: 184x316, 32-bit ARGB, clean outlines, smooth animation loop, biomechanically correct leg/arm/ponytail motion, legacy compatibility synced.
- **Interface contracts**: PROJECT.md, sprite_tools conventions.
- **Code layout**: assets/sprites/, sprite_tools/.

## Key Decisions Made
1. **White Slash Line Root Cause & Fix**: Diagnosed that the legacy rig cut out `x in [72..116], y in [104..156]` from the head and hoodie, leaving unpainted transparent gaps behind when the ponytail swayed, which appeared as a stark white vertical slash against lighter backgrounds. Fixed by rendering a complete, solid foundation of head hair and hoodie collar underneath the ponytail, then rendering the swaying ponytail on top.
2. **Corrupted Hand Pixels**: Cleaned noisy dark reddish/brownish speckles and interior black streaks across both hands in `loadCleanBiancaUpRef()`, replacing them with warm peach skin base (`#EBB089`), smooth shadow (`#D6936E`), and crisp 1px outline (`#101218`).
3. **Severed Left Leg Reconstructed**: Discovered that the historical `player_f_up_0.png` had a severed left foot with an orphaned black bar at `y = 264` and no foot below `y = 268`. Reconstructed a complete, anatomical symmetrical left leg with matching dark denim jeans and charcoal sneakers grounded at `y = 310`.
4. **Locomotion Kinematics**:
   - Walk: Bilateral alternation across 2 tiles (`dy1 = +20, dy5 = -23`, alternation test passed).
   - Run: Dynamic sprint lean, 90° arm pump, flight phases at frames 3 and 7 (`maxY = 302` vs ground baseline `315`, both feet airborne, `dy1 = +30, dy5 = -32`). All adjacent frame delta ratios smoothly balanced between 15.89% and 50.89% (strictly <= 55%).

## Artifact Index
- `.agents/teamwork/worker_bianca_n/DISPATCH.md` — assignment history
- `.agents/teamwork/worker_bianca_n/BRIEFING.md` — working memory
- `.agents/teamwork/worker_bianca_n/progress.md` — heartbeat and task log
- `.agents/teamwork/worker_bianca_n/handoff.md` — final 5-component handoff report
- `sprite_tools/gen_up_bianca.js` — dedicated generator for Bianca North
- `sprite_tools/verify_bianca_n.js` — dedicated verification suite for Bianca North
- `sprite_tools/out/contact_sheet_bianca_n.png` — contact sheet preview for Bianca North
- `sprite_tools/out/contact_sheet_up.png` — complete 4-row contact sheet for all North sprites

## Change Tracker
- **Files modified**:
  - `assets/sprites/player_f_walk_up_{0..7}.png` (8 poses created & verified)
  - `assets/sprites/player_f_run_up_{0..7}.png` (8 poses created & verified)
  - `assets/sprites/player_f_up_{0..2}.png` (3 legacy walk poses synced)
  - `assets/sprites/player_f_run_up_{1..2}.png` (2 legacy run poses synced)
- **Build status**: `verify_dir.js up` passed 100% with exit code 0; `verify_bianca_n.js` passed 100% with exit code 0.
- **Pending issues**: None. All requirements fulfilled.

## Quality Status
- **Build/test result**: All 16 movement sprites + 5 legacy sprites verified 100% compliant.
- **Lint status**: Clean JavaScript syntax and execution.
- **Tests added/modified**: `sprite_tools/verify_bianca_n.js`.
