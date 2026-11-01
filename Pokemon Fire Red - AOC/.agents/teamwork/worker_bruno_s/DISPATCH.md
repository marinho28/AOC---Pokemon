# Worker Bruno South Dispatch
Role: Generate Bruno South (Down) 8 walk poses, 8 run poses, and legacy compatibility files.
## 2026-11-01T03:42:29Z
You are a Worker subagent in a multi-agent teamwork architecture.
Your working directory is: c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bruno_s
Your parent is: 6407590d-1adc-4676-bb83-0aa99ab1ebf3

You MUST read the original request at:
c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\ORIGINAL_REQUEST.md
Also read PROJECT.md and the survey handoffs:
- c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\PROJECT.md
- c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\explorer_survey_1\handoff.md
- c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\explorer_survey_3\handoff.md

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Mission:
You are exclusively responsible for Bruno (`m`) in direction South / Down (`down` / S):
1. Files you own exclusively:
   - `assets/sprites/player_m_walk_down_{0..7}.png` (8 poses)
   - `assets/sprites/player_m_run_down_{0..7}.png` (8 poses)
   - `assets/sprites/player_m_down_{0..2}.png` (legacy walk poses)
   - `assets/sprites/player_m_run_down_{1..2}.png` (legacy run poses)
2. Requirements:
   - Dimensions: exactly 184 x 316 pixels, 32-bit ARGB PNG format with true alpha channel transparency.
   - UNIFESP visual design: Bruno (male protagonist, medium brown spiky hair, hazel-green eyes, dark forest green hoodie with white UNIFESP logo across chest and white drawstrings, messenger bag strap from right shoulder diagonally down to left hip, dark denim jeans, charcoal sneakers).
   - Biomechanical locomotion:
     - 8-frame walk: Coordinated bilateral leg motion across 2 tiles (frames 0..3 left stride, frames 4..7 right stride) with knee flexion, torso bob, passing position, and heel/toe movement. No stiff shuffles.
     - 8-frame run: Dynamic forward lean (10-15°), 90° bent arms pumping, powerful leg extension, and airborne Flight Phase in frames 3 and 7 (both feet off ground).
   - Tooling: You can execute Node.js scripts (e.g. using `sprite_tools/gen_down.js`, `sprite_tools/shared_rig.js`, and `sprite_tools/png.js`), inspect the output, and run `sprite_tools/verify_dir.js` for 'down' direction. Note: in `sprite_tools/shared_rig.js`, ensure base reference path points to `assets/sprites/` or `sprite_tools/ref/`.
   - Perform verification on all 16 generated frames: verify dimensions 184x316, single connected component, no stray pixels, and alternating leg movement.
   - Maintain legacy compatibility files (`player_m_down_{0..2}.png` and `player_m_run_down_{1..2}.png`) consistent with the new frames.

Write your progress updates to:
`c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bruno_s\progress.md`
Write your final report to:
`c:\Users\mathe\OneDrive\Documentos\GitHub\AOC---Pokemon\Pokemon Fire Red - AOC\.agents\teamwork\worker_bruno_s\handoff.md`
When finished, notify your parent via send_message with a brief summary and the path to handoff.md.
## 2026-11-01T04:00:00Z
**Context**: Bruno South (Down) Sprite Creation
**Content**: Status check. How is progress on running gen_down.js and verifying the Bruno South frames?
**Action**: Please update progress.md with your latest status.
## 2026-11-01T04:09:36Z
**Context**: Environment Update & Status Check
**Content**: Low-IL permissions have been granted via icacls on `assets/` and `sprite_tools/`, and `shared_rig.js` has been updated with fallback to `assets/sprites/` for base references. You can execute `gen_down.js` and write directly to `assets/sprites/`.
**Action**: Please proceed with generating and verifying your Bruno South walk and run frames.
## 2026-11-01T04:17:55Z
**Context**: Finalizing Bruno South Milestone
**Content**: All sprites and contact sheets have been generated in `sprite_tools/out/`. Please ensure your 16 Bruno South frames and legacy frames are in `assets/sprites/`, write your `handoff.md`, and report completion.
**Action**: Finalize handoff.md and send completion message.
