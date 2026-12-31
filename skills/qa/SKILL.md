---
name: qa
description: Judges finished-looking game work honestly and keeps improving it until it is genuinely good. Asks whether it is actually good, whether people would want to see it, whether it is the best that can be made, and how to make it better. Always the last step of anything made or changed, before showing it to the user or calling it done: VFX, sound, UI, 3D models, animation, lighting, icons. Also use when they ask "is this good?", "QA this", "make it better", or say it looks basic.
---

# QA

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

**Read this before building too,** not only after. `vfx/BUILD.md` turns every heading below into something to decide first, so QA
confirms the work instead of redesigning it.

Work that ran without errors has passed nothing yet. This decides if it is good.

**It comes at the end of everything.** Nothing made with this plugin is finished, shown as finished or shipped until it has
been through here, however small the request, and again after the last change. A one-number tweak gets one honest look at the
result; a new piece gets all of it. If something could not be checked, say which part and why. Never skip it silently.

**Judging an effect? Read `vfx.md` in this folder too.** It asks for incredible, not
good: cinematic timing, light, shadow and shader work.
**Has it got any picture on it?** Read `textures.md` too, for effects, models, places and UI alike. Judge every texture by
itself and in place, and check it against the style the user asked for. The overall look alone is never enough.
**Has it got sound?** Read `sfx.md` too: every visible event heard, and heard at the right moment.
**A model?** Read `modeling.md`. **Something that moves its body?** Read `animation.md`.
**Light, a place or its mood?** Read `lighting.md`. **Terrain, water or a whole map?** Read `world.md`.
**A menu, icons or anything on screen, or how an action feels?** Read `ui.md`.
**A loop, tutorial, price or reward?** Use the gate at the end of `game-design`, and run its simulator.

## 1. Get real evidence

Look at the actual result: captures from where the player sees it, and close up.
For anything that moves, take 4-6 moments. Never judge from code, settings or
memory. Put the target (see `art-direction`) beside it; without one, find one first.

**Judge it at its scale** (`art-direction` has the table). A small,
constant effect that takes over the screen fails, and so does a grand one that feels small.
**Judge it in its game** too: beside the best games of that genre, would it belong?

## 2. Ask the five questions

Answer each in a sentence that points at something visible. "Yes, looks great" is
not an answer.

1. **Is this actually good?** Would it look out of place beside the target?
2. **Would people want to see this?** Would a player stop, clip it or show a
   friend? What is the one memorable thing about it?
3. **Is this the best I can make?** What did I skip, simplify or leave at a
   default? Which better technique or tool did I not use?
4. **How could it be better?** Name the one change that would help most.
5. **Is it what the user meant?** Go through their own words and their reference one by one, and point to where each shows.

## 3. Score it

| | Question | 1-5 |
|---|---|---|
| Silhouette | Recognisable as a plain black shape? | |
| Value | Real dark, middle and bright, with no large blown-out area? | |
| Colour | Every colour belongs to the palette? | |
| Depth | Layers in front of and behind each other? | |
| Motion | Build-up, hit and follow-through? (moving things) | |
| Fit | Belongs in this game, reads at player distance and on a phone? | |
| Texture | Does every picture hold up close, sharp and with depth, and share one style? | |
| Theme | Would a stranger name the theme the user asked for, from the picture alone? | |
| Intent | Does it match the user's own words and reference? | |
| Appeal | Would someone want to see it again? | |

5 could sit in the target itself. 4 holds up beside it. 3 is fine but forgettable.
2 is basic. **It passes when nothing is below 4.**

### The theme test

Whenever the user named a theme, for anything: an effect, a model, a sound, a place.

1. **Ask before you tell.** Show a fresh judge three ordinary frames (not only the finisher), or a contact sheet, with no names, file names or
   request in sight: "What is this about? Name the theme and what tells you." The first answer counts.
2. **Take the colour away.** Look at the same frames in grey. Is the theme still there, in the shapes and in what they do?
3. Point to where it shows in **every** move or piece, not just the biggest one.

If the stranger names something else, or only the colour says it, Theme is a 2 and the work does not pass, however beautiful it is.
Fix it in the shapes, the movement and what is inside them (`art-direction`, "The theme must show"), never by adding a label or more tint.

## 4. Get fresh eyes

The maker is a poor judge: it sees what it meant to make. Where the table in part 5 asks for a judge,
send a new subagent the text in `judge-brief.md`, filled in. Do not say
how it was made, how long it took, or what you scored. Where it scores lower than you did, take its score.
This is not a formality: an effect its maker had passed was failed by fresh eyes, because the payoff was hidden behind a
target when seen from the player's own camera. Include frames from that camera.

First **check that the capture shows the right thing**: names on screen, the state, the variant. A whole film was
once taken in the wrong mode. Ask for exact times, what is wrong and what it should look like instead; that turns
a score into work. Use a *new* judge for the next round, and keep a list of what was called excellent, so that fixing the rest does not spoil it.

## 5. Fix once, then hand over

Rounds are for getting better, not for passing. Nine rounds on one weapon took twice as long as building it, and each batch of small fixes
brought new faults. There is no clock, but every round needs a reason.

**This is the only table for judges.** Sizes: `art-direction`. Lean and Full: `budget`; not known means Lean.

| Size | Full | Lean |
|---|---|---|
| Small | your own hard look, no judge | the same |
| Medium | one judge, one batch of fixes, your own look at the times it named | your own hard look, written down as if you were the judge |
| Showcase | one judge; another fresh one after anything big was rebuilt | one judge |

**The bar, for each kind of work:** the user's picture if there is one. Otherwise effects: the stills in `vfx/approved/`. Menus: `ui/example/still.jpg`. Everything else: two
pictures or clips of the best games of this kind, chosen before building and laid beside your own at the same size.

- **Before the judge:** clear everything a script can find, and your own list. A judge is for taste.
- Fix all the **must fix** items in one batch. Then do the polish a player would notice. Keep a copy of the version before.
- Film again and look at the named times, and at the things the judge called excellent. Not clearly better? Go back.
- The same weakness twice means the technique is wrong. Change it, or leave it and say so.
- **Stop when a round no longer makes it clearly better, pass or not.** Show the user with the real scores and what is left, and let them choose if it gets more time.
  Calling something finished that did not pass is still not allowed; showing it as it is always is.

## 6. Report

Show the user the picture first, then: the scores, the weakest part, and anything
not checked (a phone, a playtest, full speed). Never round a 3 up to a 4. If the
user disagrees with a score, they are right: save why as a lesson.
