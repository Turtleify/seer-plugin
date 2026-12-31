---
name: game-design
description: Designs how a game plays, not only how it looks - the first seconds, the core loop, onboarding, economy and pacing, style and performance budgets - as connected systems with checks that can fail. Use for a new game or mode, "is this fun", "what should the loop be", "players leave early", "teach players", "balance this", prices, rewards, currencies, upgrades, drop rates, progression, or before building the visuals of a game that has no plan yet. Works for any genre. Engine notes are for Roblox.
---

# Game design

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

A game is a few systems feeding each other, not a list of features. The other Seer skills make each moment look and sound good; this one
decides which moments exist and why. Write the plan to `.seer/design.md` in the game's folder, one short page, and keep it true.

**Size it.** A new game gets all of this. One new system gets its loop, its place in the economy and its budget. A look-only request
needs none of it: do not hold up a nice explosion for an economy table.

**Numbers and fun are guesses until tested.** Say which is which. Never call a price, a drop rate or a difficulty "balanced" because it
sounds right: run it. Never call something fun because the plan says so: someone has to play it.

## 1. The promise and the first five seconds

One sentence: *who you are, what you do, why it feels good.* Then write the opening second by second.

- **The player acts first.** No unskippable logo, story or menu wall between joining and moving. Loading needs a screen; keep it honest and short.
- **One picture explains it.** Genre, goal and danger readable from the first view: strong shapes, one clear focal point.
- **Every press answers at once** with movement and sound on the player's own screen, before the server has replied. The server still decides what counts.
- **Forgiveness:** remember a press made slightly early, allow a jump slightly after the ledge. Shake and flashes have a cap and an off switch.

**Fails if** text or a window blocks the first action, or a stranger shown the first view cannot say what to do.

## 2. The loops

Draw all three as arrows, with what goes in and what comes out.

| Loop | Length | Shape | Test |
|---|---|---|---|
| Moment | seconds | input -> warning -> action -> feedback -> ready again | Fun with every reward switched off? |
| Session | minutes | go in -> risk or choice -> goal -> payout -> spend it | Does the payout change the next round? |
| Long term | days | builds, mastery, collections, places | Does it change *how* you play, not only the number? |

Calm games swap risk for a choice: which crop, which route, how to decorate. Not every game needs danger; every game needs a decision.

**Fails if** a state has no way out, a reward has nothing to be spent on, one choice is always best, or a loop has neither cost nor decision.
List the states (waiting, playing, dead, leaving, buying) and what happens when the player quits, dies or loses connection in each one.

## 3. Teaching

- Let the place teach first: light, paths, shape, an enemy that shows what it will do. Words only for what cannot be shown.
- One idea at a time: safe -> with a twist -> combined with an earlier one.
- Give a reason before a rule. Explain the shop when the first coins arrive.
- When something fails, show why: too far, not ready, not enough coins. Never just "can't do that".
- Can be skipped, never repeats for someone who knows it, can be looked up later. Show the right button for touch, keyboard and gamepad.

**Fails if** a beat teaches two things, or a new player needs an outside explanation.

## 4. Economy and pacing

Make one table before any code: every currency, XP and material, with **where it comes from, where it goes, how much per minute**.

- Everything earned needs something worth buying, late in the game as well.
- Cap or slow what comes in without playing.
- Growing numbers are fine in a simulator. What must stay steady is the **time to the next good thing**. Choose it for the first minute, the first hour and the first week.
- Power must not erase skill: tie the big jumps to a new challenge.
- Paying: keep looks and convenience apart from winning. Show odds of paid random items and follow the platform's current rules; look them up, do not recall them.

Then run it: `python scripts/economy_sim.py plan.json` (`--example` prints a plan to start from). It plays a casual, a normal and a heavy player
and fails on waits outside your range, one activity that beats the rest, and money with nothing left to buy. For fights, compute hits and
seconds to defeat for the weakest and strongest pair as well. After launch, real numbers beat the simulation.

## 5. One style

Use `art-direction` for `.seer/style.md` before the first asset. What design adds: the theme sets the pace, camera, menus and sound too (cosy is
not only pastel). Keep the strongest colour and contrast for what can be used, hurts, or is the goal. When sounds compete, the one the
player must react to wins.

## 6. Budgets before building

Write the weakest device you support and its limits, then design inside them.

| Budget | Start from | Then |
|---|---|---|
| Frame time | 16.7 ms on PC, 33 ms on a low phone | measure in the busiest moment, with a full server |
| Things alive at once | a number per effect, enemy and shot | reuse them; fewer when far away |
| Triangles, pictures | `modeling` has the table | measure memory on a phone |
| Messages and saving | say what is sent, how often | server checks every request; saves have a version and survive a failed load |

Measure before making anything clever. **Fails if** a limit was assumed and never measured: list those openly.

## The gate

| Part | Must exist | Blocks when |
|---|---|---|
| Promise | one sentence, opening beats | something stands before the first action |
| Systems | three loops, list of states | dead end, no decision, or one best choice |
| Economy | sources and uses table, simulation result | waits leave the chosen range, or money has no use |
| Style | `.seer/style.md` | what matters does not stand out |
| Budget | table with measured or "not measured" | an unmeasured limit is presented as fact |

Build the moment loop first with plain shapes, let someone play it, and only then the rest. Then the visual skills, then `qa`.
Report in plain words: the promise, the loop, what the simulation found, and what only a real player can answer.
