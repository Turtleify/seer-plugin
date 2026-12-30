---
name: art-direction
description: Sets the look, the target and the style rules for anything visual in a game, and remembers the user's feedback. Use before and during any visual work - VFX, UI, 3D models, animation, lighting, icons - and when the user says something looks flat, basic, cheap or "not on that level", gives feedback on a look, shares a reference, or starts a new game's style.
---

# Art direction

Work that runs is not work that looks good. This skill is the difference.

## Before making anything

1. **Read the lessons.** `~/.seer/lessons.md` if it exists: what this user has
   already taught, on any project. They win over every other rule here.
2. **Read the project's style.** `.seer/style.md` in the game's folder. If it is
   missing, write it from what the game already looks like: palette (hex), shape
   language, outline and texture treatment, lighting, what to avoid, references.
3. **Have a target.** One picture or clip this piece will be judged against.
   - Use the user's if they gave one. Otherwise look for one, or make 3-4 quick
     concepts with an image generator if one is connected, and let the user pick.
   - Write down what makes the target work: silhouette, value range, colours,
     layers, timing. "Looks cool" is not a target.
   - Borrow its rhythm and structure. Do not copy someone's art or characters.

## While making it

- **One piece at a time.** Asked for five things, list them, then finish the
  first to the bar before starting the second. Splitting attention is how each
  one ends up basic.
- **Big to small.** Silhouette and value first, then colour, then detail. Detail
  never rescues a weak shape.
- **Light the scene first.** An effect or model judged in flat light looks worse
  than it is, and gets the wrong fixes.

## Before showing anyone

Run the `qa` skill on it. Nothing visual is finished until it passes.

## When the user gives feedback

Fix it, then save the general rule to `~/.seer/lessons.md` (create it if needed),
so it reaches every project:

```
## <the rule, in one line>
**Why:** what happened and what the user said.
**How to apply:** what to do next time.
```

A taste that only suits one game goes in that game's `.seer/style.md` instead.
Update an existing lesson rather than adding a near copy. Tell the user in one
line what was saved. Lessons live outside the plugin so updates never erase them.
