# Fifjadsiaiofjudsew

A small game about pouring liquid in the dark, on somebody else's night shift.

It is called *Fifjadsiaiofjudsew* because that is what the keyboard mash sounded like when
you say it out loud. More on that below.

![The bench. A carboy is tipped over a flask and pouring cyan liquid into it. The lamp lights only that flask.](docs/screenshots/decanting.png)

---

## How this repo started

I typed nonsense into a tool and it made a game brief out of it.

That is the whole story. Here it is in order:

1. I typed **`fifjdsaiofj dsw`** at my keyboard.
2. A skill called `game-from-gibberish` took that text and **rolled dice**.
3. The dice picked five rules the game had to follow.
4. I built a game that follows all five.
5. I did not roll again. That is the point — see below.

The dice gave me these five rules:

| The dice said | What it turned into |
|---|---|
| **decant** | The only thing you do is pour liquid from one bottle into another. |
| **the last hour of a night shift** | The game is 90 seconds long. The clock reads 03:00 to 04:00. |
| **goodwill that only runs out while somebody is watched** | Your boss stands in the room. Your goodwill drops while you look at them. It stops the second you look away. |
| **the exit moves whenever you can see it** | The way out jumps to a different doorway the moment your lamp touches it. |
| **somebody's understudy** | It is not your shift. Everything has your boss's name on it, not yours. |

The full list, and how each one became a real thing on screen, is in
[`SEED.md`](SEED.md).

### Why I did not roll again

If you ask a computer for "a game idea" you get the same handful of ideas every time.
Something about a dungeon. Something about waves of enemies. Something about collecting
coins. Not because the computer has no imagination — because that is the middle of the
road, and an ordinary guess lands in the middle of the road.

Dice do not have taste. So the trick is to let the dice decide **before** any thinking
happens, then refuse to re-roll when the result looks hard.

My first roll looked hard. Two of the five rules both punish you for looking at things.
That felt like a mistake. It was not — it turned out to be the best part of the game.
Re-rolling would have thrown that away and given me something ordinary instead.

---

## Why I built it

Three reasons. None of them are "I wanted a game".

**1. To test my self-test harness.**
I wrote a tool called `godot-selftest-harness`. It lets me control a running game from the
command line, take measurements out of it, and check my own work before I commit anything.
Testing it on a tiny example proves nothing. Building a whole real game with it is a proper
test.

**2. To test the gibberish skill.**
Does the dice trick actually produce something interesting, or does it just produce a mess?
The only way to find out is to build the thing it asks for and look at the result.

**3. To feed everything that broke back into both tools.**
This is the part that matters most to me. While building, I keep a log of every moment a
tool let me down. At the end, those notes get turned into GitHub issues on the tools
themselves, automatically. So the tools get better every time I use them.

### The loop, in plain words

```
   build something with the tools
              |
   write down every time a tool fails me
              |
   turn those notes into issues on the tools
              |
   fix the tools
              |
   next project starts with better tools
```

Two files do the remembering:

- **[`log-devtools.md`](log-devtools.md)** — every gap I hit, with the real command output
  next to it. Each gap gets an ID that never changes, so if I hit the same one again I add
  to it instead of filing a new one.
- **[`.devtools/verify-runs.jsonl`](.devtools/verify-runs.jsonl)** — one line per check-run,
  including the boring ones that found nothing. Without the boring ones I would only be
  counting my wins, and I would never learn that a check was a waste of time.

This build produced **two issues** filed on my own tool repos (covering three separate
faults), and **two open gaps** in the harness that I have not fixed yet. That is a good haul
for one project.

---

## What you actually do

It is dark. You have one lamp. The lamp points where your mouse points.

Three things want that lamp, and it only points one way:

**Look at the flask** to see how full it is. If you do not, the flask just says `-- ML` and
you are pouring blind.

**Look at your boss** to find out what to pour. It is the only way to read the order. But
your goodwill drains the whole time you look. Look away and it freezes exactly where it
stopped.

**Do not look at the door.** It moves if you do.

![The lamp is pointed at the supervisor. Goodwill has dropped to 65. A line reads EGRESS REASSIGNED - BAY 5.](docs/screenshots/looking-costs.png)

*Here I looked at the boss to read the order. Goodwill fell from 100 to 65. On the way, the
lamp brushed past the door — so the exit jumped to Bay 5. Both rules bit in the same second.*

The faint blue outline over everything is the floor plan. It always tells the truth about
where the door is. So you are never lost — you just are not allowed to **look** at the thing
you are walking towards.

It gets harder as the hour runs down. The allowed error gets smaller. Orders get changed
halfway through, so you have to go and look at your boss a second time. And at 03:40 your
boss stops standing by the wall and starts following you around, which makes "don't look at
them" much harder than it sounds.

Fill all six orders, then walk out the door without looking at it.

![The end screen. Outcome RELIEVED, 6 of 6 filed, 0.0 ML variance, filed under F. AVERY.](docs/screenshots/shift-report.png)

*The report goes in under your boss's name, not yours. And every shift you survive eats one
more letter of their name and swaps in a letter from this game's title. Six shifts and the
name is gone.*

---

## Playing it

You need [Godot 4.7](https://godotengine.org/).

```bash
godot --path .
```

The controls are printed along the bottom of the screen, because a game built from nonsense
has a nonsense set of controls and nobody could guess them.

| Key | Does |
|---|---|
| `W A S D` | Walk |
| Mouse | Point the lamp |
| `E` | Pick up / put down a bottle |
| Hold left mouse | Pour |
| `F` | Seal the flask and file it |
| `R` | Empty a ruined flask down the drain |

---

## Checking it

Everything here is checked by the harness before it gets committed.

```bash
python tools/name_check.py                                       # fast, no engine needed
godot --headless --path . --script res://tools/lint_project.gd   # does it all compile
godot --headless --path . --script res://tools/run_tests.gd      # 60 tests
```

Then `/verify` launches the actual game and pokes at it from the command line.

The last run: lint clean, **60 tests / 86 checks** passing, 120 frames per second, no memory
leaks, and every changed file was confirmed to have actually loaded.

Three things only showed up because the real game was running:

- The door is **too far away for the lamp to reach** from across the room. So the "exit
  moves" rule only kicks in when you get close. My tests could never have found this,
  because they told the door whether it was being looked at instead of asking the game.
- Pointing the lamp from a script was being **overwritten by the mouse every frame**. So
  every test I had written about "looking at things" was quietly measuring where my mouse
  cursor happened to be sitting.
- A background colour setting **silently did nothing**, and the dark room was framed in grey.
  Nothing catches that except opening a screenshot and looking at it.

All three are written up in [`log-devtools.md`](log-devtools.md).

---

## What's in here

| Folder | What |
|---|---|
| `game/` | The game. `dispensary.gd` wires it together; the rest are one idea each. |
| `ui/`, `scripts/ui/` | The heads-up display and the end screen. |
| `test/unit/` | 60 tests. Most check rules that are invisible in a screenshot. |
| `tools/`, `addons/` | The self-test harness. |
| `devtools_ext/` | Extra commands so I can drive this game from the command line. |
| `SEED.md` | The dice roll, and how each of the five rules became a real thing. |
| `log-devtools.md` | Every time the harness let me down. |

Built with [`game-from-gibberish`](https://github.com/SeveralHerr/somewhat-useful-claude-skills),
[`godot-game-ui`](https://github.com/SeveralHerr/somewhat-useful-claude-skills) and
`godot-selftest-harness`.
