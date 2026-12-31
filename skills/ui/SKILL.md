---
name: ui
description: Designs and builds a game's menus and on-screen display so they look like they belong to that one game and work on every device - shops, inventories, settings, health and score, pop-ups, rewards, quests, loading screens. Use for any UI, GUI, HUD, menu, button, icon, shop or panel, and when a menu looks generic, cluttered, AI-made, is cut off on a phone or does not work with a controller. Roblox first.
---

# Game UI

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

**A good menu does two jobs.** The player finds what they came for in a second, and the menu could only belong to this game.
Most menus fail the second: rounded boxes in a blue gradient, one font, no depth, nothing moves. Swap the logo and it fits any game.

`art-direction` first (the game, its style file, how grand). `game-feel` for how it answers. `qa/ui.md` at the end.

## 1. What is it for?

Write one line for each before drawing anything:

- **The one question** the player has when this opens ("what can I afford?", "am I about to die?"). Its answer is the biggest thing on screen.
- **The one button** they will press most. It is the only one in the strongest colour.
- **What can wait.** Everything else is smaller, further out, or on the next page. If it does not help right now, it is not on this screen.
- **When it goes away.** Health that is full, ammo that is not used and a finished quest can fade out. A screen in play is mostly game.

## 2. What is it made of?

This is where the look comes from, and it comes **from this game, not from a favourite reference**. In order: the user's picture or words,
the game's style file and world, then one short search for games of this genre and mood. Use what fits this game once; the last game's
menu is never the starting point. Keep what you decide in `.seer/style.md`, so the next menu needs no search.

Ask: **if this menu were a thing in that world, what would it be?** Then take real materials, shapes and edges from there.

| Game | The menu could be | Not |
|---|---|---|
| Farm | seed packets on a potting bench, soil under the nails | green boxes with a leaf |
| Horror | a torch beam on a creased photo; you read what the light touches | black boxes, red dripping font |
| Racing | the pit board and timing strip, leaning, quick, numbers first | carbon texture behind a normal shop |
| Sports | scoreboard, ticket, kit hung on a hook | a card grid with a ball icon |
| Shooter | almost nothing: thin, sharp, at the edges, off the aim | glowing sci-fi frames everywhere |
| Pet or toy | stickers, moulded plastic, fat soft edges, big faces | the same with ten colours fighting |

A plain, quiet interface is a right answer too (a serious shooter, a builder's tool). Plain by choice still has its own spacing, type, edges and motion.

- **Shape first.** Black out the picture: is the outline still this game's? One thing should break the rectangle (a sign, a handle, a torn edge).
- **One light, one line.** Every piece is lit from the same side, with the same outline and the same wear. Icons too: one hand made them all.
- **Two fonts at most,** one with character for titles, one easy to read for the rest. The game picks them.
- **Three jobs for colour:** a quiet ground, one colour for "press me", one for "you cannot". A meaning keeps its colour everywhere.
- **No emoji, no store icon pack beside your own art, no stretched default frame.**

## 3. Make the pictures

Model them and render flat in Blender, from the front, transparent, light at the upper left. It gives real wood grain, stitches, metal and
shadow for free, and all pieces match because they share one scene. `example/art.py` shows the setup (materials, `shoot`, one job per piece);
**copy its method, not its objects.** Open `example/still.jpg` to see the level to reach.

- Render at twice the size it is shown, at most 1024. Leave a margin, so no edge is cut.
- Buttons in white or grey, coloured with `ImageColor3`: one picture gives every state.
- **Words and numbers are never in the picture.** They change, get translated and must stay sharp.
- Icons fill their square, read at 60 pixels, and get a dark edge plus a soft shadow so they lift off any ground.
- Look before uploading: Studio's `content/textures/` folder shows local files as `rbxasset://` (`modeling`). Uploading needs the user's yes.

## 4. Lay it out

Draw at one size (1290 x 720 works) and let `scripts/Menu.luau` scale it. It handles what nobody sees: every screen size, notch and
top bar, dimmed world, one set of button states for mouse, finger and controller, opening again while it is still closing, numbers that roll.
It draws nothing, on purpose.

- **List left, chosen thing large at right** suits most shops and bags. A wheel, a page, a map or the world itself may suit yours better.
- Gaps group things: small inside a group, clearly larger between groups. Line up edges; tilt a few pieces by 1 to 4 degrees if the world is handmade.
- **Numbers for a 1290 x 720 drawing, since a phone shows it at about half size:** text 28 or more, main text 32 or more, anything to press 90 x 90
  or more. Below that, drop content instead of shrinking it.
- Leave free in play: lower left and lower right (thumbs), top left (Roblox's own buttons), the middle (the game).
- Portrait phones need their own layout. If the game does not have one, lock it to landscape.
- Text over the moving world needs its own dark or light ground. Aim for contrast that survives sunlight on a phone.

## 5. Every state

A shop with full money and short names is the easy case. Build and look at each one that can happen:

rest, pointed at, pressed, chosen, **cannot afford** (the price stays readable, and the button says how much is missing), **already owned**,
locked (say what unlocks it), empty, full, waiting for the server, failed (say what to do), the longest name, a number in the millions.

- "No" gets an answer too: the button shakes its head and the reason lights up. Never a dead click.
- Never say something by colour alone: add a word, a shape or a place.
- Ask "are you sure?" only for what cannot be undone.
- The server decides what was bought and what it cost. The menu asks and shows the answer.

## 6. It moves like what it is made of

A hanging board drops and swings, cloth unrolls, paper slides, a hologram flickers on. Opening takes under half a second, closing half of that, and
the player can press before it has finished. While open, one or two things may breathe. The rest holds still, so the eye knows where to go.
Sound comes from the same materials (`sfx`): wood knocks, cloth flaps, coins clink. Pointing at something is almost silent.

## 7. Traps on Roblox

| You see | Because | Do |
|---|---|---|
| Fine in Studio, cut off on phones | sizes from the camera's view | measure the ScreenGui's `AbsoluteSize` |
| A test click misses by 58 pixels | captures include the top bar; `AbsolutePosition` and the click tool do not | click at `AbsolutePosition + AbsoluteSize / 2` |
| Reopened menu vanishes | the old closing timer still ran | count turns, as `Menu.luau` does |
| Controller focus stuck on nothing | `SelectedObject` kept after closing | clear or give back on close |
| Clicks go through to the game | the panel is not `Active` | set it on the ground behind |
| Blurry whole menu | `CanvasGroup` at full screen | only for a short fade of something small |
| Player's name breaks the text | `RichText` on text players wrote | off for anything a player typed |

## 8. Check, then hand over

Real clicks through a whole purchase, not only a picture. Ten quick open-and-close rounds with nothing left over. A PC and a small phone (Studio's
device simulator, put back afterwards). Controller: can it reach everything and leave? Then `qa/ui.md`. Tell the user what was only simulated.
