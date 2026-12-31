---
name: budget
description: Gets the same quality from far fewer tokens, so Seer works on a Pro plan too, and keeps a map of the project so nothing has to be searched for twice. Use at the start of any larger build, in a new chat on an existing game, when the user mentions tokens, usage, limits, cost, Pro or "it takes too much", when things are hard to find or messy, and before ending a long chat.
---

# Budget: spend tokens where players see them

**Quality is not what gets cut.** Waste is. Looking up the best way to do something new is never waste: one search
costs less than building it wrong. Looking up the same thing twice is. `SK` is this folder.

## Where they really go

Measured on the build that made this plugin (Opus, one very long chat): 1,845 requests, and **each one sent about 262,000 tokens again**. By a rough
estimate a third of the cost was re-reading the chat, two fifths storing it again, a quarter writing. Seer's own instructions were a small part. So, in order of effect:

1. **Short chats.** Every step costs the whole chat so far. The same step in a 50,000-token chat costs about a fifth.
2. **Fewer steps.** Ten small calls cost ten chats; one call that does ten things costs one.
3. **Less coming in.** What a tool prints or shows stays and is paid for again at every later step.
4. **Less written.** Writing is the dearest kind. Change three numbers, do not write the file again.

## Ask once, then remember

Read `~/.seer/budget.md`. Not there? Ask in one line which plan they have, and save the answer there.

| | **Lean** (Pro, or unsure) | **Full** (Max, or they say so) |
|---|---|---|
| Pieces at once | one after another, each finished | one helper per piece (`art-direction`) |
| References | 3-5 pictures on one sheet | as many as it takes |
| Judge | your own hard look; one fresh judge for a showcase | as `qa` says |
| Before a big job | say it is big, offer to split it over several chats | just start |

Lean means fewer things at once, never thinner things. Their limits change and are not visible from here: never promise how much a build uses. `/usage` shows them.

**Never saved on,** in either: looking at references, the style and the theme, own textures, the second wave of details, sound, one look at the finished thing in the
game from where the player stands, and saying honestly what is weak. Too little left for that? Build one thing less.

## One piece, one chat

A chat is for one piece: one effect, one weapon, one menu. When it is finished, or the talk moves to something else:

1. Write `.seer/now.md`, under 40 lines, over the old one: what was made and where, what the user liked and refused (their words), what is weak, the next step.
2. `map.py log`, refresh the map (below).
3. Tell the user, in one line: "This is a good place for a new chat: type `/clear`, then say *go on*." Only they can do it. `/clear` is free; `/compact` reads everything once more.

Also worth a new chat: after a break of more than an hour (the stored chat has expired and is paid for in full again), and after two changes of direction.
**In a new chat, read `now.md` and `map.md` first,** then only what they point to.

## The map: never search twice

`python SK/scripts/map.py`, run in the game's folder:

| Do | To |
|---|---|
| *(nothing)* | draw or refresh `.seer/map.md`: every file, its size, what it is for |
| `find shop buy` | get `path:line` directly. It refreshes itself, so it is never out of date |
| `show path name` | read one function or one heading instead of the file. Without a name: the list |
| `log "shop: new prices"` | one line of history. Without words: the last 8 |

**Order when looking for something: `find`, then `show`, and a whole file only if it is short.** A file marked `!` is never read whole.

**Inside a Roblox place** use `scripts/studio_find.luau`: set `WORDS`, get full paths and line numbers from the live game. With no words it gives a short overview.
Never print a whole tree or a whole script.

The top of `map.md` is written by you and kept: how the game fits together, and the engine paths that matter. **Whoever adds, moves or renames something
changes that line in the same step.** A wrong map costs more than none.

Once, when the map is new, offer to add this to the project's `CLAUDE.md`, so every chat starts with it:
`Before searching: read .seer/map.md. Where we stopped: .seer/now.md. Find things with map.py find.`

## A place for everything

A map helps most when you can guess it. In a **new** game set this up; in an existing one, follow what is there and write it down. Moving a user's
things needs their yes: scripts point at them.

- One feature, one name, everywhere: `Shop` in ReplicatedStorage (shared), `Shop` on the server, `Shop` on the client, `Assets.Shop`, `sounds/shop_*`, `.seer` notes.
- Prices, speeds and colours in one settings module per feature, never spread through the code.
- First line of every script says what it is for. The map prints it.
- Under about 400 lines a script, one job each. Long files cost at every look.
- Tests and tries go in a folder called `Try`, and are gone when the piece is finished. No `Shop2`, no `ShopNew`: history is in `history.md` and in git.
- One line of history per finished change: **what, and why if it is not obvious**. About 25 tokens, in its own file that is only opened to look back. No copies of old code in it; git, or Studio's version history, holds those.

## Habits

- **Send together what does not depend on each other.** Write, run and check in one call. Think first, then one big change, not eight small ones.
- **Print answers, not data:** counts, the failing line, `| head -20`. Long output goes to a file, then `grep`.
- **Copy, then change numbers.** Copy a template with the shell and edit it; never read it in and write it out.
- **Do not read what you just wrote,** and do not repeat code in the chat.
- **Pictures:** cost is about width x height / 784. Put several moments on one sheet about 1,000 wide (some 900 tokens) instead of six full screens (about 1,700 each).
  Zoom into the one spot in doubt. Let a script find what a script can: black sheets, seams, pops, missing pictures.
- **Small steps in grey first.** Wrong shape found before textures costs a tenth.
- **Ask one good question** when the answer changes the whole build. A wrong build is the dearest thing there is.
- **Second wrong guess? Stop guessing and measure.** Print the numbers behind it once.
- **Helpers** start empty and read everything again. Worth it for a truly separate piece or a fresh judge. Brief them with paths, ask for a short answer, and give
  searching and reading to a smaller model. Never the design or the final judgement.
- **Model and effort** are the user's choice. Suggest a smaller model for renaming, moving, prices and lists; the best one for anything players see or feel.
- **Seer's own files:** load the skill the job needs, then only the reference its table names. In `LESSONS.md` read the headings, open what applies.

## Did it work?

Compare the finished piece with the approved work, as always. Then `/usage` or `/context`: what was the biggest part? If it bought nothing a player sees, add a line to `~/.seer/budget.md`.
