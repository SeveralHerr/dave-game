<!-- BEGIN godot-selftest-harness-format -->
# Devtools / `/verify` Log

Running log of two things per session: whether using the devtools harness was actually
worth it that run, and what was missing from it.

**Why this file exists.** The harness can only be improved from evidence, and the evidence
is perishable — the moment a workaround is found, the friction that forced it is forgotten.
This log is the harness's feedback channel: entries here are what later get upstreamed into
`godot-selftest-harness` itself, so a gap logged in one game becomes a fixed feature for
every game.

**Why it records value and not only gaps.** A log that only asks "what was missing?"
can only ever answer "add more harness." It has no way to say *this task didn't need the
harness at all* — so a tool that is the wrong choice for half the changes it runs on will
generate a tidy stream of feature requests and never once suggest being used less. The
`Value:` block is the half that can say so. Both halves are required.

**Append a new entry at the end of every response** (a `Stop` hook in
`.claude/settings.json` reminds you when a code change lands without one). An honest
"no gaps this turn" line is a real entry — it is what makes the absence of a gap
distinguishable from a forgotten log.

## Format

```markdown
## YYYY-MM-DD — <what the response did>

- Value: **<warranted|overkill|insufficient|inconclusive>** — <one sentence of why>
  - Expected: <what you wrote down *before* the run that runtime would reveal>
  - Got: <what it actually told you — quote the assertion, not "it passed">
  - Found: <what this run caught that reading the diff would not have, or "nothing">
  - Cheaper: <the cheapest thing that would have produced the same confidence>

- Gap: **<what was missing>** — <evidence: the command run, the output it gave, the
  workaround used instead>
  - [G-001] status: open | seen: 1 | harness: 0.7.0
  - Improvement: <the smallest change that would have closed it>
```

### The Value block

**Required on every entry, including "no gaps this turn" ones.** Gaps answer *what was
missing*; this answers *whether any of it was worth doing* — and only the second one can
ever tell you to reach for the harness less often. A log that only records friction can
recommend improvements forever without noticing that the tool was the wrong choice.

| Verdict | Means | What it should change |
|---|---|---|
| `warranted` | Runtime told you something the diff could not. **Name the specific claim**, and record it under `Found:`. | Nothing — this is the harness working. |
| `overkill` | The change was verifiable more cheaply; the run confirmed something never in doubt. This is the verdict when `Found:` is "nothing". | Invoke `/verify` less for this shape of change. |
| `insufficient` | It ran, but couldn't reach or assert the thing that actually mattered; you shipped on something weaker. | File the gap — this is where the harness needs work. |
| `inconclusive` | Aborted, or the change was too small to judge. | Nothing. Don't inflate it to `warranted`. |

`overkill` and `insufficient` are the two verdicts that teach, and they point opposite
ways: one says use it less, the other says fix it. If neither ever appears, the log is
flattering the tool rather than measuring it.

**`Found:` is the half that survives a fix.** Every other line here describes how the run
came out, so a bug the run surfaced and you repaired before writing the entry disappears
completely — the checks end green, the runners end clean, and the entry reads exactly like
one where nothing was ever wrong. That is the single biggest way this log undercounts its
own tool. Write what you fixed *because* of the run, however small; write "nothing" when
that is true and take the `overkill`. `/verify` Phase 5 records the same thing as the
countable `found` field in the ledger, and downgrades a `warranted` that found nothing.

**Write `Expected:` before the run, not after.** One line during Phase 4 Step 1, naming
what runtime should reveal that reading the diff cannot. It costs nothing and it is the
only real defense against retroactive justification — "it was useful" is easy to write
afterwards about any run that passed, and much harder when a prediction is already on the
page and the run merely confirmed what you already believed.

**`Cheaper:` must name a concrete alternative**, not a hedge. Useful answers: "reading
`ore_vein.gd:40-52`", "the existing unit test", "lint alone", "nothing — this needed the
running game". `"probably still worth it"` is not an answer. Over many runs this field is
the actual product of this log: if "reading the file" appears thirty times, that is a
finding about *when to invoke the harness*, which no amount of feature work would have
surfaced.

Honest `overkill` entries are the ones most worth writing and the least likely to get
written. A run that passed feels like a run that helped.

### The status line

Every gap carries one, and it is what makes this file machine-readable — without it an
open gap and one fixed two versions ago look identical, and a recurrence can only be
narrated in a sentence.

| Field | Values | Meaning |
|---|---|---|
| `[G-NNN]` | `G-001`, `G-002`, … | **Stable id, never reused.** Allocate the next unused number; ids are per-file, so `G-007` here and `G-007` in another project are different gaps (`tools/upstream_gaps.py` qualifies them with the project name when pooling). |
| `status:` | `open` / `fixed` / `wontfix` | `wontfix` needs a reason on the Improvement line. |
| `fixed-in:` | a harness version | Only on `status: fixed`. Omit otherwise. |
| `seen:` | an integer | How many times this gap has been hit. **Bump this instead of writing a second entry** — a recurrence is a stronger signal than a new gap, and only a counter makes that visible. |
| `harness:` | `X.Y.Z` | The installed harness version it was observed against, from `python tools/devtools.py harness-version` (`python3` outside Windows — probe by executing, the Store alias lies). Without it, a gap logged before an upgrade can't be told from a regression after one. |

Guidelines that make an entry useful later:

- **Quote the evidence.** `devtools.py: error: unrecognized arguments: --property scale`
  is actionable; "get-state was awkward" is not.
- **Say what you did instead.** The workaround is the measure of the gap's cost.
- **Prefer the smallest fix.** "Add `--property` (repeatable) to `get-state`" beats
  "improve state inspection".
- **Note recurrences by bumping `seen:`** on the original entry (and adding the new
  evidence under it) rather than filing a fresh gap that reads as if it were novel.
- **Log closures too.** When a gap gets fixed, set `status: fixed` + `fixed-in:`, and
  record whether the fix actually paid off on the next run. Never delete a gap: a fixed
  entry that comes back is the most valuable thing this file can tell you.

### Two worked entries

The first is what a good `warranted` looks like — the claim is specific enough that
someone could disagree with it:

```markdown
## 2026-07-25 — Animate the HUD orb losing a hit point

- Value: **warranted** — the tween landed at the wrong scale and only the running game said so.
  - Expected: whether `orb.scale` actually returns to 1.0 after the hit animation.
  - Got: `get-state --property scale` read `0.85` at rest; `data.transform` confirmed it.
    The diff looks correct — `scale` is never written back because the tween is `EASE_OUT`
    on a property the parent container overwrites.
  - Found: the orb rests at 0.85 instead of 1.0 after every hit. Fixed in this run by
    tweening the container's own scale; the check that caught it stays recorded `fail`.
  - Cheaper: nothing. Reading the file is what produced the wrong belief in the first place.
```

The second is the one that will not get written unless you make a point of it. Nothing
failed. The run was still not worth its 90 seconds:

```markdown
## 2026-07-26 — Rename `max_health` to `health_max` across three scripts

- Value: **overkill** — a pure rename with no runtime behavior to observe.
  - Expected: nothing specific; ran /verify out of habit because scripts changed.
  - Got: all checks passed, reach 3/3. Confirmed only what lint already proved.
  - Found: nothing.
  - Cheaper: `lint_project.gd` alone, ~4s. The 90s launch + entry hook bought nothing.
```

If your log has no entries of the second kind, that is a fact about the log, not about
the work.

### Sending gaps upstream

Open gaps only help the next project if they reach the harness repo. Pool them with:

```bash
# python3 outside Windows; on Windows the bare `python` is the one that runs
python tools/upstream_gaps.py log-devtools.md --into /path/to/godot-selftest-harness/log-devtools.md
```

It appends every `status: open` gap, deduped by id (re-running is a no-op), and bumps
`seen:` upstream when an id reappears. Nothing is deleted from this file.

---
<!-- END godot-selftest-harness-format -->

<!-- Entries below, newest at the bottom. -->

## 2026-08-15 — Build Fifjadsiaiofjudsew from a keyboard mash (whole game, first shift)

- Value: **warranted** — runtime produced three claims the diff could not, and one of them
  (the lamp cannot reach the door from across the room) is load-bearing design information
  that the unit tests are structurally incapable of expressing.
  - Expected: that both drawn constraints key off the SAME live lamp in `_process` — goodwill
    drains when and only when the lamp is on the Principal, and the door relocates when and
    only when the lamp is on the door. The unit tests assert each rule in isolation against
    `Shift` and `ExitDoor`; they cannot show whether `Dispensary` wires the real lamp origin
    into both, nor whether `REACH`, the seal key and the door's touch radius line up so a
    shift can be *finished* at all.
  - Got: goodwill `100.0 -> 100.0` over two game-seconds looking away, then `100.0 -> 87.2`
    over one game-second with `status.watching=True` — the word "only" in the drawn axis,
    asserted rather than assumed. The exit held at `bay 4 -> 4` unlit and went `bay 5 -> bay 7`
    when lit from touching distance. Full winning shift: `RELIEVED`, `6 / 6` filed, `0.0 ML`
    total variance, `58` goodwill left, clocked out `03:58`.
  - Found: (1) `the exit relocates when the lamp lands on it` FAILED first — `bay 4 -> 4`.
    Not a code bug: the door sat 840 px away and `Attention.RANGE` is 545. `ExitDoor.consider()`
    takes `visible_now` as a **parameter**, so every unit test supplies the answer to the only
    question that matters in the running game. Added `test_the_door_is_lightable_from_touching_distance`
    and `test_the_door_is_out_of_lamp_reach_from_the_far_side_of_the_room` to pin both
    directions. (2) `aim_lamp` was clobbered by `_read_aim`'s mouse read every frame — a
    scripted lamp lasted one frame, so *every* bridge-driven assertion about looking at
    something was silently measuring wherever the cursor happened to sit. (3) The dark room
    rendered inside a mid-grey frame: `rendering/environment/defaults/default_clear_color`
    in `project.godot` did not take effect, and only a screenshot shows it.
  - Cheaper: for the two parse errors, `import_check.py` alone (~25 s, no launch) would have
    done it. For the lamp/door coupling, the aim-lock bug and the clear colour: nothing —
    all three needed the running game, and the clear colour needed a screenshot specifically.

- Gap: **`name_check.py` passed clean over two hard parse errors** — its own `NOT COVERED:`
  line is accurate, and the cost is that a clean name gate is worth less than it reads.
  `python tools/name_check.py` gave `errors: 0 | warnings: 0 | advisory: 2`, and the very
  next command found `Parse Error: Assigned value for constant "SOLUTION_COLORS" isn't a
  constant expression` (×4) and `Parse Error: There is already a variable named "offset"
  declared in this scope`. Workaround: never trust the name gate alone; run `import_check.py`
  immediately after, which is what the docs already say.
  - [G-002] status: wontfix | seen: 1 | harness: 0.18.0
  - Improvement: none available without opening the project, which is the one thing that gate
    exists not to do. Filing it so the `seen:` count can accumulate as evidence of how often
    the gap actually bites — if it stays common, the argument for `import_check.py` being the
    documented *first* gate (with `name_check` reserved for the parallel case) gets stronger.

- Gap: **a project setting silently not applying has no gate at all.**
  `environment/defaults/default_clear_color=Color(0.035, 0.05, 0.055, 1)` was written into
  `project.godot` under `[rendering]`, survived the import pass, lint reported
  `0 error(s), 0 warning(s)`, `validate-all` reported `0 total issues`, and the game still
  rendered on the stock mid grey. Nothing in the harness reads project settings back from the
  running game, so the only detection was opening a PNG. Workaround: called
  `RenderingServer.set_default_clear_color()` in `_ready()` instead.
  - [G-003] status: open | seen: 1 | harness: 0.18.0
  - Improvement: a `project-settings [--filter PREFIX]` verb returning `ProjectSettings.get_setting()`
    for the live session, so "did the setting I wrote actually land" is one read instead of a
    screenshot. `get-state` cannot do it — `ProjectSettings` is not a node in the tree.

- Gap: **`sample-pixels` / `screenshot` are the only way to catch a light-and-shadow
  regression, and neither is assertable.** Every visual fix this session (ambient at 0.20
  rendering the room as a black void, the player washing out to a featureless disc under its
  own spill light, the tipped carboy covering the flask readout the player pours by) was found
  by opening a PNG and looking at it. `validate-ui` correctly reported `No UI issues found`
  throughout — it is a layout check and these are none of its business.
  - [G-004] status: open | seen: 1 | harness: 0.18.0
  - Improvement: `sample-pixels --rect` already returns mean/dominant colour; what is missing
    is the ability to name a rect and a baseline together. A `save-pixel-baseline` /
    `pixel-diff` pair keyed on named rects (the way `save-ui-baseline` already works for
    layout) would turn "is the room still readable" into a gate rather than an inspection.

## 2026-08-15 — Add README with three captioned screenshots

- Value: **overkill** — avoided: triaged out at Phase 0.5, no `res://` change. `README.md`
  and three PNGs under `docs/screenshots/`; nothing the engine loads, so no gates were run
  and no ledger row was written.
  - Expected: nothing. A markdown file and three images cannot change runtime behaviour.
  - Got: n/a — no runner was started.
  - Found: nothing about the game. Capturing the screenshots did re-confirm two behaviours
    from earlier in the session, neither of them new: real mouse motion cleared `_aim_locked`
    mid-capture and ruined a staged shot (the aim-lock fix working as designed), and a
    winning run came back `STOOD DOWN` because the lamp was left on the Principal across all
    six orders, draining goodwill the whole time. Both are the drawn resource axis behaving
    correctly, not defects.
  - Cheaper: nothing to make cheaper — the correct cost here was zero, and it was zero.

- Gap: no gaps this turn.

## 2026-08-15 — Fast-forward main to the game branch

- Value: **inconclusive** — no code changed. A ref move: `main` was a direct ancestor of
  `harness/install-0.18.0`, so this was `merge --ff-only` and the resulting tree is
  byte-identical (`git diff main harness/install-0.18.0` is empty).
  - Expected: nothing. No file content changed.
  - Got: n/a — no runner was started. Re-running the gates would only re-confirm a tree git
    had already proved identical to the one verified two entries above.
  - Found: nothing.
  - Cheaper: nothing — the correct cost was zero.

- Gap: no gaps this turn.
