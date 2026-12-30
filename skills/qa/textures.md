# QA for textures: every picture, up close, then in place

Use this with `SKILL.md` for anything that has a picture on it: effects, models, floors, icons, UI. A good shape, good
timing and good light do not save a cheap picture. An effect once passed on its overall look and failed with the
user, who called it flat, fake and painted: nobody had judged the pictures themselves.

## 1. Write down what the user wants, in their words

Before looking at anything, list it:

- **Their words for the look**, quoted ("realistic", "clean", "not painted"), and the words they used for what they did **not** want.
- **Their reference**, with the frame or part that shows the *surface*, not only the motion.
- **How wide the wish is.** Liking one piece is not a wish for that style everywhere.

Where two wishes differ, the newest wins. If the texture's style was never said, name the one you chose and say so when you show it.

## 2. List every picture

Take the list from the files and the code, not from memory: each texture, flipbook, decal, mesh picture and material,
with where it is used, its size, and how large it gets on the screen. A picture nobody listed is a picture nobody checked.
Look for old ones too: after a change of style, one forgotten picture from the old style gives the whole thing away.

## 3. Look at each one three times

**A. The file by itself**, at full size, on a dark, a middle and a bright ground.

| Ask | It fails when |
|---|---|
| What is it, with no name and no context? | A stranger would not say "fire", "spray", "bark" |
| Does it have depth? | One flat colour, an outline round it, the same brightness all over |
| Is it light and dark in the right places? | Fire with no dark folds, smoke lit from nowhere, water with no bright rims |
| Is there detail in three sizes? | Only big blobs, or only noise |
| Are the edges right for the matter? | Halo, box, straight cut, a dark or pale fringe, grain in the thin parts |
| Do its frames flow? | A jump, a stop, a loop you can see, an empty or half-faded last frame |

**B. In the game, close up**, at the largest size it reaches, at a slow speed.

- **Sharp enough?** Pixels in one frame ÷ pixels it covers on the screen. Under about 0.7 it is soft: use fewer frames per
  sheet, a larger picture, or more and smaller pieces.
- **The right way round?** A streak must lie along its flight, a flame must point away from its root. A picture turned 90°
  shows up as stray lines that nobody can explain.
- **Stretched, tiled or mirrored?** Look for squeezed detail, seams, and the same blot twice.
- **Changed by the engine?** Tint, light and see-through can wash out a good file. Compare the screen with the file.

**C. In the game, from the player's place**, at full speed, in the light players start in.

- Does it still read as that matter, or as a coloured shape?
- Do all pictures belong together? One painted flame among real ones, or one soft puff among sharp chips, breaks it.
- Do repeats show? Five pieces at once need different pictures, sizes, turns and moments.

## 4. Is it what they asked for?

Put a capture beside their reference at the same size, and go through the list from step 1 **word by word**. For each word,
point to the place in the picture that shows it. "Realistic: dark folds inside the flame, torn edge, turns to smoke" is an
answer; "it looks realistic" is not. Then the words they did not want: point to the closest thing to it still there.

Ask a fresh judge, with only the user's words, the reference and the captures: *which of these pictures does not belong?*

## 5. Score

| | Question | 1-5 |
|---|---|---|
| Matter | Seen alone, is each picture clearly the thing it stands for? | |
| Depth | Light, dark and folds inside it, not a flat fill? | |
| Sharpness | Crisp at the largest size it is shown? | |
| Family | Do all pictures share one style, with none left from an older one? | |
| Intent | Does it match the user's own words and reference, word by word? | |

**Nothing below 4, and Intent is judged last and strictest.** A beautiful texture in the wrong style fails. When a picture
fails, replace the picture: changing its colour, speed or count does not repair it.

**Report** the weakest picture by name, and every picture that was not looked at in the game.
