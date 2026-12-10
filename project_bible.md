# Project Bible — Satellite Maintenance Horror

> **Purpose:** a single hand-off document for a fresh Claude Code session (or any
> collaborator, including ChatGPT drafting prompts) on any machine. It records
> what the project is, how work is done, where it stands, what is known to be
> fragile, and what comes next.
>
> **Status as of:** Round 51 complete (commit = the round's entry in `git log` on `main`); last numbered-round predecessor Round 50, `9523220`
> (pushed to `origin` = `https://github.com/justeason/space-horror-game.git`).
> Written 2026-12-06 on macOS (Apple-silicon MacBook Air).
>
> **Authority order when documents disagree:**
> 1. `CLAUDE.md` — workflow, git policy, reporting rules (checked in).
> 2. `GAME_DESIGN.md` — locked design bible (never invent systems against it).
> 3. `MILESTONE1_DESIGN.md` — per-round specs, task matrices, limitations
>    (~12,000 lines; read the **latest "Round N" section** and the sections
>    you touch, not the whole file).
> 4. This file — orientation and the knowledge that used to live only in the
>    Mac's private Claude memory (see §9).

---

## 1. What the project is

A **Godot 4.7 desktop game** (Forward Plus, GDScript, no C#). It is *not* a
website; there are no web tabs. First-person spacecraft-technician
sim/adventure with slow-burn psychological horror: the ordinary maintenance
loop must be enjoyable by itself, and horror works by violating routines the
player has learned ("I know this station. That is not how it is supposed to be").

- Main scene: `res://scenes/ui/main_menu.tscn`. Project name
  "Satellite Maintenance Horror".
- Three narrative phases (GAME_DESIGN §3): (1) "This is my job",
  (2) "Something is wrong", (3) "I don't know what reality is".
- Core rules from the design bible: routine first, establish normal before
  breaking it, don't over-explain the horror, physical object interactions
  (no abstract menus where a physical action belongs), emergencies are always
  real states of an authoritative model (an order is raised because the model
  has the fault, never the reverse).

### Locked requirements worth remembering
- **Observation port** (`scenes/interactables/wall_watch_window.tscn`, glass
  in `scripts/exterior/port_glass.gd`) must read as a **real spacecraft
  window, never a monitor**: oval/rounded, thick recessed frame, bolts,
  Fresnel glass, no UI-like glow or visible screen border.
- The unknown contact's identity is **never revealed**; Chapter Two stays
  ambiguous. Horror layers are *presentation only* (the architecture does not
  allow two real overlapping station states).
- Preserve the existing architecture; no broad rewrites; no new systems that
  contradict GAME_DESIGN.md.

---

## 2. Player-facing structure (screens / "tabs")

| Surface | Contents |
|---|---|
| Main menu | Continue (shows saved day), New Game (confirm), Load (slots), Settings, Credits, Quit |
| Pause menu | Resume, Save, Load, Settings, Main Menu, Quit |
| Workstation console (control room) | Tabs **OPERATIONS / CAMERAS / RECORDS / SYSTEM**; station map with DECK A / DECK B selector; RECORDS sub-tabs **SUMMARY, AIRLOCK, CAMERAS, ENVIRON., ACCESS, SERVICE**; severity NOMINAL/ROUTINE/WARNING/EMERGENCY |
| Laptop (living quarters) | Files, journal, family messages (interactive replies), Holdout game, cargo-drop game, shift-handover app |
| Wristwatch / wall calendar / daily note | Time and day; Day-1 wake logic lives in `DayPlan` |
| Session log screen | `scenes/ui/session_log_screen.tscn` |
| Developer panel | **F8** (Deck B page, tier overrides, story-hook previews); **F3** nav-debug overlay. Dev tools must never write story state in preview mode |

Task minigame dioramas (`scenes/ui/*_diorama.tscn`): circuit tracer, electrical
repair, filter housing, signal calibration, valve routing; sensor calibration
view; Holdout; cargo drop.

---

## 3. Repository map

```
CLAUDE.md                project instructions (autonomous workflow, git policy)
GAME_DESIGN.md           locked design bible
MILESTONE1_DESIGN.md     per-round specs / validation / limitations
project_bible.md         this file
project.godot            Godot 4.7 project (custom user dir for export builds)
export_presets.cfg       "macOS" and "Windows Desktop" presets (export_path empty)
default_bus_layout.tres  audio buses (incl. Intercom/Voice)
scenes/                  character, dev, interactables, player, surveillance, ui, main.tscn
scripts/
  audio/                 foley_synth, station_ambience, speech_provider (say / OS TTS), sfx
  character/             technician_rig (rigged player body)
  deck_b/                Deck B lower service deck: layout, builder, systems, 12+ rooms, shaft, pressure_hatches
  dev/                   F8 dev panel, nav debug overlay
  exterior/              airlock, EVA system + anchor graph, solar tasks, antenna, hull_repair, suit_service, port_glass, orbital_cycle
  interactables/         every physical task object (panels, stations, carriers, cabinets, laptop, consoles…)
  navigation/            station_graph, movement nodes
  player/                movement, look, carry_system, interaction_controller, sleep_state, watch rig, flashlight
  station/               day_plan, clearance, breaker panel, comms, console toggles, environment model, station log…
  story/                 story_events, apparition, window_figure/hand/encounter, inner_voice, journal, family_mail, deck_b_story
  surveillance/          camera_network, surveillance_camera
  ui/                    workstation_shell/screen, menus, settings, localization, Holdout, dioramas, gauges
tests/                   run_tests.sh + ~181 test_*.gd (each with a .uid), holdout_sim, solver helpers
tools/                   render_harness.gd, audit_glyphs, voice verification tools, voice_samples.sh
```

Godot `.uid` files are tracked and must be committed with their scripts.

---

## 4. Development process (how rounds work)

- Work is organised in numbered **Rounds**; one prompt = one round. A round ends
  with: full test suite **twice**, headless startup/nav checks, diff review,
  **one** commit with explicit `git add` paths, `git fetch`, fast-forward
  `git push origin main`, verify local `main` == `origin/main`
  (CLAUDE.md §5). Never force-push, amend published history, or `git add -A`.
- Excluded from commits: `.claude/settings.local.json`, `CLAUDE.md.save`,
  `.godot/`, saves, `game_settings.cfg`, voice caches, scratch renders,
  `tests/.last_run.log`.
- New durable tests go in `tests/<name>.gd` **and** into the `TESTS` array in
  `tests/run_tests.sh`.
- Each round also appends a "Round N" section to `MILESTONE1_DESIGN.md`
  (purpose, task matrix, root causes, validation, limitations, owner playtest
  checklist). **The owner plays between rounds**, so manual-playtest checklists
  in that file are real; Claude never claims interactive/visual behaviour is
  verified from headless runs.
- Final report format is in CLAUDE.md §8.

### Commands
```
tests/run_tests.sh                       # whole suite (~15–20 min, 181 tests)
tests/run_tests.sh test_day_plan ...     # subset
godot --headless --path . --quit-after 3 # smoke / parse check
```
Run the runner plainly from the project root (no `cd &&`, no pipes/redirects —
it writes `tests/.last_run.log` itself). Tests listed in `WINDOWED_TESTS`
(`test_r46_dev_input`, `test_r46_horror`, `test_r47_horror`,
`test_r47_messages_scroll`) run **without** `--headless` (they need real GUI
mouse delivery), so a small window appears briefly.

---

## 5. Round history

| Round | Commit | Theme |
|---|---|---|
| M0–M4 | `bcf9a1e`…`3b90012` | Prototype, navigation, physical interaction, control panel |
| 5–39 | checkpoints `d2612eb`, `9bc03b6`, `743e7d4`, `b927d7a`, `4ef6688`, `4e210cf` | Full prototype: rigged body, carry, cabinets, filter/electrical/calibration tasks, cargo, save/load, workdays, AI voice, workstation map, cameras, EVA, decor |
| 40 | `f302673` | EVA clarity, unified airlock, walkway audit |
| 41 | `cec5a6c` | Dual-tether EVA, solar maintenance, surveillance horror |
| 42 | `d03f603` | Horror event tools, surveillance fixes, station tasks, laptop games |
| 43 | `d40b6af` | Laptop expansion, station routines, environmental storytelling |
| 44 | `9929af7` | Interactive family messages, investigations, Holdout interiors, demo readiness |
| 45 | `6edae81` | Chapter progression, window encounter, laptop journal, spacecraft polish |
| 46 | `5b522e1` | 600 s shift, Holdout v2 balance, Apparition, windowed tests |
| 47 | `8284676` | Real port glass, window hand, acoustic model, Holdout loadouts |
| 48 | `85b3db9` | Day-1 clock fix, wall calendar, window figure variant B, foley synth, handover app |
| 49 | `3ae8ac6` | **Deck B** lower service deck, shaft, 49 lower-deck orders, Chapter Two beats |
| 50 | `9523220` | Pressure network (L09), EVA suit service (A01), hull repair (A06), E12/M06/L10 audited |
| 51 | see `git log` | Design-bible coverage re-audit; E07 battery inspection, A07 solar array observation (MILESTONE1 Round 51) |

Latest full-suite state (Round 50): **181/181 tests passing (run twice)**, export smoke
test passed, saves unchanged. Nothing has been human-playtested by Claude;
the owner's playtesting is separate.
Round 51 added `test_r51_gaps` (37 checks) and was gated on the relevant subset only (no full-suite double run, per its prompt).

---

## 6. Architecture notes and hard-won gotchas

(Consolidated from the Mac's per-round memory notes; each one cost real time.)

**Simulation / saves**
- Deck B is built at runtime by `DeckB` (`deck_b_builder.gd`) from
  `deck_b_layout.gd` (single source). Floor y −3.9, visual layer `1<<13`.
- Systems tick in fixed 0.25 s steps so save/restore is exact. Save
  `deck_b` version is 2; group `r50_stock` keeps new stock in R49 saves.
- `DayPlan` emits `day_started` after every LOAD too — day handlers must not
  roll or simulate on loads (guards: `night_day` / `day_handled`).
  `DayPlan.begin_waking()` fixes the Day-1 clock latch.
- The pressure network lives in `deck_b_systems.gd` (`press`); hull site
  `hull_b04` and L09 are the **same** leak. EnvironmentModel subtracts deck-A
  deficit and uses the player's compartment pressure.
- A user's saves change between rounds because the owner plays. Back them up at
  round start and compare against that backup. Real saves/settings are never
  committed.

**Physics / navigation / layers**
- Navigation capsule sweep queries **all** layers, including pickable-only
  layer 16 click boxes and gates. Keep click boxes out of walking bands;
  doors must be ≥ 2.2 m. Deck B uses `DeckBRoom.flush_clicks(panel, max_z)`.
- Layer OR semantics: any node with the EXTERIOR bit is visible to every
  camera. CAMERA_ONLY / DIRECT_ONLY story nodes must use the exact single
  layer. Deck A equipment layer 1; Deck B `1<<13`; exterior `1|1<<11`.
  The sun's `light_cull_mask` must include story layers.
- Tests touching EVA / Comms / gated rooms must set clearance (`dev_set 3`);
  junction gates are physical (layer `1<<9`).
- Deep overlap depenetration can resolve sideways through walls under CPU load
  — start tests at known-good positions.

**GDScript / Godot**
- `String == bool` raises a runtime error in Godot 4 — use typed checks.
  `bool(node.get("prop"))` crashes if the property is missing — compare
  `== true`.
- Godot `_input` runs before the GUI; overlays that need the mouse must be
  checked in `_input` (`WorkstationState._overlay_owns_mouse`).
- Export: `editor/export/convert_text_resources_to_binary=false` is **required**
  (binary conversion dropped NodePath overrides on the instanced Player scene
  → SIGSEGV).
- Export smoke test (`SMH_SMOKE_TEST=1`) only runs inside the demo user dir
  `SatelliteMaintenanceHorrorDemo`; never in the editor (it saves).
- Tests use `SMH_SETTINGS_PATH=user://test_game_settings.cfg`; a killed run can
  leave `ai_guidance=false` in it and fail `test_r37_speakers` — restore it.

**Rendering / verification**
- Rendered checks use a non-headless script: `godot --path . --script <abs>.gd -- <args>`
  (headless produces no pixels); movie mode:
  `godot --path . --write-movie <dir>/frame.png --fixed-fps 30 --script <script>`.
  Delete frame dirs afterwards.
- Use `tools/render_harness.gd` `snap()` / `await_post_draw()`, never a raw
  `await RenderingServer.frame_post_draw` — on macOS the signal stops firing
  when the window is minimised/occluded. (Re-check whether this applies on
  Windows before assuming.)
- Player yaw 0 faces the Living Quarters mirror (+Z); body +X (watch arm) is
  world −X. Place external cameras via the body basis.
- Proving a new test catches an old bug: `git worktree add --detach <dir> HEAD`,
  copy the test in, run it there, remove the worktree.

**Flaky / known-timing tests** (fixed by root cause, but watch them):
`test_r35_save` (StationLog restore once flaked at baseline),
`test_animation_transitions` (one outlier tick under load),
`test_r46_holdout_balance` (machine spikes), `test_r46_horror` peripheral
checks fail when run directly with piped output but pass through `run_tests.sh`.

---

## 7. Known limitations (honest)

- Nothing here has been verified by human playtest except what the owner
  reports; audio was checked spectrally/technically only.
- **The Windows export has never been run on Windows** (built only).
- No natural macOS Enhanced/Premium voice is installed on the Mac; the inner
  voice currently falls back to **captions only**. Voice source priority:
  recorded pack > Enhanced/Premium voice > captions.
- Deck B art is an improvement, not final. Hull patch alignment is a two-nudge
  slide, not free placement. M07 (unknown transmission) is architecture only.
- Holdout's simple bot dies early in sidearm-only fresh runs; price with
  `Sim.ledger` on measured income instead.

### Known Windows issues (observed on the first PC session; none block a round)

Not regressions — platform behaviour on Windows 10, Godot 4.7.2 console build,
Vulkan 1.3 / GTX 970. A round's gate is "relevant tests pass and no new
failures beyond these items".

- **`Unicode parsing error … Unexpected NUL character` (×3)** is printed once
  per scene load of `main.tscn`, right after `session_log_screen.gd` loads. It
  reproduces on a fresh clone (not a CRLF artefact), no tracked source file
  contains a NUL byte, and it does not change any test result. Source not yet
  identified (it is a runtime read, not a project file).
- **`OmniLight3D` leak at exit:** `ERROR: 1 RID allocations of type
  'N17RendererSceneCull8InstanceE' were leaked at exit` and `1 ObjectDB
  instance was leaked` (`Leaked instance: OmniLight3D`) follow every run that
  instantiates `main.tscn`, including passing tests. Windowed runs also report
  `LightStorage` RIDs. Cosmetic at shutdown; not yet traced to its owner node.
- **Startup hang not reproduced.** A first-session report of
  `godot --headless --path . --quit-after 3` hanging could not be reproduced
  (smoke exits in <1 s warm or cold). Treated as unreproduced; suspected
  first-launch antivirus scan of the new exe. `BUG: Unreferenced static
  string to 0: servers` is only the force-quit shutdown noise.
- **`godot` must be on PATH** as the console build
  (`Godot_v4.7.2-stable_win64_console.exe`) for `tests/run_tests.sh`.
- **Platform-gated tests:** `test_r37_speakers` reports **SKIPPED** where
  `/usr/bin/say` is absent (not a pass). `test_r44_holdout_light` and
  `test_r46_holdout_balance` keep their per-step time limits as hard failures
  on macOS but report **WARN** with the measured time on other platforms.

---

## 8. Roadmap / future milestones

Not locked unless noted; confirm in the round prompt.

1. **Round 52 (next)** — to be specified by the owner's prompt.
2. **Chapter Two completion** (`deck_b_story.gd`): learn the deck → records
   disagree (sound below → WRS log → archive tape → alternate copy → journal).
   Candidate endings (documented, none implemented): record of work during
   sleep; archive snapshot of an impossible configuration; a second technician
   on INT-12.
3. **Phase Three** (GAME_DESIGN §3): timestamp drift, hydroponics night record,
   layout contradiction (presentation only). Story-inactive hooks already exist
   (`pressure_anomaly`, `record_anomaly`, `repaired_by_unknown`, `rf_anomaly`,
   `unknown_signal_fragment`, `lower_layout_contradiction`); only a registered
   story beat may call them with `preview = false`.
4. **M07** — unknown transmission built on M06's `KNOWN_RF` baseline.
5. **Design-bible task coverage** — re-audited in MILESTONE1 Round 51 §B (E07 and A07 done; open: A02, C03/C04/C06/C08, E03/E04, L05, M04/M05; story-only: M07, S04). Older: Round 49 §F maps
   GAME_DESIGN §27–32 task IDs (E, L, M, C, S, A series) to code; remaining
   gaps are candidates (e.g. A02 / A03 / A05 / A07 should be re-checked there
   before assuming status).
6. **Polish/demo**: audio by human listening, real recorded voice pack or
   installed natural voice, Deck B art pass, performance on the owner's target
   hardware, Windows build validation.

---

## 9. Moving development from the Mac to a Windows PC

**Yes — you can continue on a PC.** Godot 4.7 projects are cross-platform, all
game code is GDScript, and everything needed lives in the git repository.
What does *not* travel automatically is below.

### What transfers via git
All code, scenes, tests, `CLAUDE.md`, the three design documents and this
file. `git clone https://github.com/justeason/space-horror-game.git` and you
have the project at `9523220`.

### What does NOT transfer (and how to cope)
| Item | Why | Action |
|---|---|---|
| Claude's private memory (`~/.claude/projects/.../memory/`) | Stored on the Mac, outside the repo | Its useful content is captured in §1, §5–§7 of this file. The new session starts with no memory — **this file is its memory.** |
| `.claude/settings.local.json` (permission allow-list) | Gitignored/personal; contains macOS path `/Applications/Godot.app/...` | Recreate on the PC (e.g. allow `tests/run_tests.sh *`, `godot --headless --path . --quit-after 3`). Don't copy the Mac one blindly. |
| Godot editor install | Machine-local | Install **Godot 4.7.2 stable** (the Mac runs `4.7.2.stable.official.ed1daf0bf`) — same version avoids import/format drift. |
| Player saves / settings | Live in Godot's user dir, not the repo | Optional: copy the Mac's user-data folder (Mac: `~/Library/Application Support/Godot/app_userdata/Satellite Maintenance Horror/`; Windows: `%APPDATA%\Godot\app_userdata\Satellite Maintenance Horror\`) if you want to continue the same playthrough. Never commit it. |
| `.godot/` import cache | Regenerated | First run: `godot --headless --editor --path . --quit` (imports assets) then proceed. |
| Voice cache | Local, regenerated | Nothing to do. |

### Platform-specific risks to check on the first PC session
(I cannot verify these from the Mac — treat as a checklist, not as facts.)

1. **Test runner is bash.** `tests/run_tests.sh` uses `#!/bin/bash`,
   process-substitution `exec > >(tee …)`, `mktemp -t`, `kill -0`, `wc -c`,
   `grep`, and calls a `godot` command from `PATH`. Easiest paths:
   **WSL2** (run the Linux/Windows Godot appropriately) or **Git Bash** with a
   `godot` shim/alias pointing to `godot.exe` (console build,
   `Godot_v4.7.2-stable_win64_console.exe`, is best for headless output).
   Verify the runner works with one test first
   (`tests/run_tests.sh test_day_plan`).
2. **Line endings.** Keep LF. Set `git config core.autocrlf false` before
   cloning (or add a `.gitattributes` with `*.sh text eol=lf`) — CRLF in
   `run_tests.sh` will break it.
3. **macOS-only speech.** `scripts/audio/speech_provider.gd` renders station-AI
   speech with `/usr/bin/say` (`const SAY`), with a fallback to Godot OS TTS
   (`audio/general/text_to_speech`, Windows SAPI) and finally captions only.
   Voice-related tests/tools (`tools/voice_samples.sh`,
   `tools/verify_station_ai_speech.gd`, `tools/verify_spatial_voice.gd`) are
   Mac-oriented. Expect the voice to behave differently on Windows; a recorded
   voice pack would remove the platform dependency.
4. **Other macOS references** in `localization.gd`, `inner_voice.gd`,
   `deck_b_room.gd`, `tools/render_harness.gd` — grep for `macOS`/`OS.get_name`
   and confirm they are only guards/comments, not required behaviour.
5. **Rendering.** The Mac used the Metal/Vulkan path; on Windows (Vulkan/D3D12)
   shaders, glass materials, shadows, Fresnel port glass, performance numbers
   (Mac measured 6.5–9.7 ms/frame in Deck B at 1280×720) and the
   `frame_post_draw` stall behaviour may differ. Rendered verification should be
   redone once on the PC; compare against the owner's eye, not the Mac numbers.
6. **Timing-sensitive tests** may flake on different CPU speed; follow the
   root-cause rule (no loosened tolerances to get green).
7. **Export presets** exist for both platforms with empty `export_path`.
   Export templates must be installed on the PC; the Windows `.exe` has never
   been run, so the first PC build is also the first real Windows validation.
8. **`.DS_Store`** is ignored; nothing else Mac-specific is tracked.

### Recommended first-session sequence on the PC
1. Install Godot 4.7.2 and Git; clone the repo; `git log -1` should show
   `9523220`.
2. Open the project once in the editor (or `godot --headless --editor --path . --quit`)
   to build `.godot/`.
3. `godot --headless --path . --quit-after 3` (smoke).
4. `tests/run_tests.sh test_day_plan` (runner works?), then the full suite
   twice. Record any PC-only failures **separately** from regressions — do not
   "fix" them by weakening tests; establish whether they are platform issues.
5. Only then start Round 51.

### Starter prompt for the new Claude Code session
> Read `CLAUDE.md`, then `project_bible.md`, then the latest "Round" section of
> `MILESTONE1_DESIGN.md`. You are continuing the Satellite Maintenance Horror
> project on a Windows PC (previously developed on macOS). Verify the toolchain
> (Godot 4.7.2, bash test runner, git state at `9523220`) and run the baseline
> suite twice, reporting any platform-only failures separately. Do not change
> game behaviour in this step. Then wait for the Round 51 prompt.

---

## 10. Keeping this file alive

- At the end of each numbered round, update §5 (history row + latest verified
  state), §6/§7 (new gotchas/limitations), and §8 (roadmap). Also add the
  round's gotchas to `MILESTONE1_DESIGN.md`.
- Keep it factual: record what ran and passed, never claim human playtesting.
- Suggested one-line addition to `CLAUDE.md` §5 (owner's decision — not made
  automatically): *"Step 11: update project_bible.md (history, gotchas,
  roadmap) in the same round commit."*
- Because the Mac's private memory does not travel, anything important a
  session learns on the PC should be written here or in
  `MILESTONE1_DESIGN.md`, not only into per-machine memory.
