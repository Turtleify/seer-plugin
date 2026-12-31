---
name: sfx
description: Designs layered game sound that matches what is on screen, event by event, from free licensed library sounds. Use for sound in any kind of game: ambience, weather, animals and creatures, footsteps, tools, harvesting, crafting, vehicles, machines, menus, rewards, impacts, whooshes, spells, explosions, risers and cinematic moments, for giving an existing effect sound, and when sound feels weak, muddy, late, generic, too loud, or does not fit the action. Engine steps are written for Roblox.
---

# SFX

**These rules serve the user's idea, not the other way round.** **Not done before? Look up the best way to build it first,** then references and the style of their game, and give it full effort: see `art-direction`.

Load `art-direction` first for the user's lessons and the project's style. This is a way of
working, not a sound library: every effect gets its own sources and its own design. Never give
one effect another's sounds. `SK` is this folder.

**Sound and VFX are one piece of work.** Plan them from the same list of events, build and time the sound
once the picture's timing has settled, and retime it whenever that changes. Making only sound? Get
the timings from the existing effect first.

**You cannot hear.** You can measure, and look at a picture of the sound. Do both, then say
plainly that nobody has listened yet and ask the user to.

## Any kind of game

Combat is one genre among many. Ask what the player does most, what should feel good about it, and how
loud this world is. Then pick sources from **that** world.

| Game | What carries it |
|---|---|
| Farming, cozy | soft plucks, soil, wood, water, birds; rewards are short and musical; nothing sharp above the ambience |
| Riding, racing | footfalls or tyres that follow speed, weight and ground; breath, tack and wind; the animal's voice as feedback |
| Building, tycoon | snaps, clicks, machines as quiet loops; a rising pitch for streaks; a sound for "enough money" |
| Exploring, story, horror | layered ambience that changes by place and hour; long quiet; a few clear details near the player |
| Menus, rewards | tiny, same family of material, pitch up for yes and down for no, never tiring at the hundredth press |
| Combat | air, edge, body and weight, with a gap before the biggest hit |

A sound heard every few seconds must be quieter, shorter and more varied than one heard once an hour.

## 1. List what is seen, then give each thing its sound

This comes before any searching. Go through the effect's timeline (or its recording) and write
one row for every visible event:

| Time | What is seen | What would make a sound there | Size, distance, material |
|---|---|---|---|

- **Every visible event has a sound, and every sound has a visible cause.** Three slashes are
  three sounds, three picked carrots are three plucks. Thirty falling rocks are thirty landings, louder and lower for the bigger ones.
- **Repeats are never identical.** Change the source, or at least pitch and slice. A combo
  should build: the last hit is the heaviest.
- **Follow the motion.** What speeds up rises in pitch or gets denser; what falls in slides down;
  what passes the camera is loudest as it passes.
- **Take timings from the code, never by guessing.** If something lands, work out when and
  where, and trigger the sound and the dust from the same place.
- **Silence is an event too.** A real cut to nothing before a big hit makes it feel bigger.
- An event too small to deserve a sound may stay silent. Say which ones, and why.

## 2. Design each event in layers

Tell its small story: **anticipation, impact, aftermath**. Choose one **hero** layer that carries it,
then add only what is missing. Three to five layers; more only hides the hero.

| Role | Job | Usually from |
|---|---|---|
| Weight | the push you feel, under 150 Hz | booms, low thuds, sub drops |
| Body | what it is made of, 150 Hz-2 kHz | rock, fire, metal, engine |
| Bite | the instant of contact, 2 kHz up, very short | cracks, snaps, zaps |
| Tail | the space and what is left behind | rubble, reverb, embers |

- **One owner per range.** Two layers fighting over the same middle make mud. High-pass everything
  that is not the weight at 150-300 Hz, and low-pass the weight near 200-400 Hz.
- **Stagger them.** Anticipation 30-120 ms early or a long riser, the bite exactly on the visible
  frame, the body 5-15 ms later, debris 20-150 ms after or when it really lands.
- **Leave a gap.** End the riser 50-100 ms before the hit; the hit then sounds much bigger.
- Lows stay in the centre. Only small details move to the sides.
- Close is crisp and dry. Far away loses highs above 4-6 kHz and gains echo.

| The moment | Aim for |
|---|---|
| Heavy | body 3-12 semitones down, one sub thump, fewer papery highs |
| Fast, readable (combat, UI) | attacks under 150 ms, clear pitch gaps, little at 200-400 Hz, short tails |
| Close, quiet | dry foley over room tone |
| Tense | slow riser, filtered wind, distant metal, no loud middle before the payoff |

A whole scene has four more kinds, each on its own fader: ambience, foley, transitions, and
music with voices. Ambience is quiet enough that you only notice it when it stops.

## 3. Find free sources

Roblox: Creator Store, audio, free. **Free to insert is not the same as licensed.** Many uploads
are ripped from commercial games, even from verified creators. Use only **ProSoundEffects** ("Courtesy of
Pro Sound Effects") and **APMOfficial**, unless the user owns or made the sound.

Plain searches mostly return rips. **Copy the library's own listing format** and describe the sound
the way a recordist would:

`Rock Falling, Gravel Scatter, Debris Fall. Category: Debris - Rocks. Asset Type: Sound Effect. ProSoundEffects`

Think of what the thing sounds *like*, not its name. A star's roar is a rocket engine, tearing
light is an electric arc, a blade through space is a rope being cut. If nothing licensed
fits, say so.

### Outside the Creator Store

For another engine, a video, or when Roblox has nothing that fits. Bringing a file into Roblox means uploading it: **ask the user first**, and
count it against their upload limit.

- **Openverse** (openverse.org) searches openly licensed sound, much of it from Freesound. No account needed (checked December 2026):
  `https://api.openverse.org/v1/audio/?q=cloth%20tear&license=cc0&page_size=20`. `license_type=commercial,modification` widens it.
  Each result has `url` (a preview MP3), `foreign_landing_url` (the original, best quality), `creator`, `license` and a ready `attribution` line.
  Without an account it allowed **10 searches a day**, so ask for a full page and choose well. Leave out `category`: it returned nothing.
  `duration` is in thousandths of a second.
- **Licences:** prefer `cc0`. `by` needs its attribution line shown in the game's credits. Never `nc` (no paid use) or `nd` (no changes, and
  we always change them). Openverse only repeats what a site says, so open the original page and check. Note source, creator and licence for
  every sound used.
- **real-sfx** (clipwing.pro/skills/real-sfx) puts real recordings from the user's own folders onto **videos**: trailers, clips. Its good habits: choose by
  measured character, and tell the user which five moments to listen to.
- **earshot** (github.com/Leonxlnx/earshot, MIT; its README says every sound it makes is yours to use) makes sounds on this computer from plain words:
  `earshot make "three variations of a footstep on gravel" -o step.ogg`. 922 designs, 309 learned from public-domain recordings: steps, foley, ambience loops, interface, game sounds.
  **Best for** sets that need many takes that are never identical (steps, clicks, coins), menus, and seamless loops. It says so when it has no such sound; `earshot build` then puts one together from recorded parts.
  Needs Python 3.10+, about 350 MB. Its listening extra (`describe`, `match`, `critique`; about 2 GB more) is a second opinion, not ears. `earshot llm` uploads the sound to Google: not without the user's yes.

**Which first?** Roblox game: Creator Store library, since nothing has to be uploaded. No good match there (real steps on sand, reeds, a certain bird): Openverse with `license=cc0`. Many small variations or a menu set: earshot. A video: real-sfx.

Neither tool comes with Seer. Offer one when it would help, say its size, and install it only after a yes.

## 4. Measure before choosing

Fill `IDS` in `SK/scripts/measure_sounds.luau` and run it in the client during a playtest. It reads
the real waveform without playing it: length, loudness, **when it starts, when it hits**, its
tail, its share of low, body, high and air, and its shape over time.

- Pick by role: a "huge explosion" that is 80% low has no bite, so find that elsewhere.
- Use only the slice you need. Start it so its measured **hit** lands on the visible frame. Library files
  often open with silence or hold several takes.
- Set volume from loudness, not by habit: `10 ^ ((target - measured) / 20)`.

## 5. Reshape until it is yours

A free sound used as it comes sounds like everyone else's. Change most layers:

| Change | Roblox | Good for |
|---|---|---|
| Pitch and speed together | `AudioPlayer.PlaybackSpeed` | size: 0.5 is twice as big |
| Pitch sliding while it plays | set `PlaybackSpeed` each frame | charging up, falling in, a sub drop |
| Pitch only | `AudioPitchShifter` | keeping the length |
| Cut lows or highs | `AudioFilter` | giving each layer its range |
| Grit | `AudioDistortion` 0.4-0.75 | giving bite to a dull sound |
| Swirl | `AudioFlanger` | energy, space, magic |
| Space | `AudioReverb`, `AudioEcho` | rings, halls, magic tails |

Keep the player alive after its recording ends when it has echo or reverb, or the tail is cut off.

## 6. Build it in Roblox

Use the audio API, not `Sound`: `AudioPlayer` -> effects -> one `AudioFader` -> `AudioLimiter` ->
`AudioDeviceOutput`, each step joined by a `Wire`. `sound()` in
`skills/vfx/templates/Showcase.client.luau` is a working example.

- **One clock** for picture and sound, so slow motion slows both and Skip stops both.
- Load the assets early. Fade every start and end by at least 0.03 s, or it clicks.
- Limiter near -4 dB. If it works all the time, layers are too loud: turn them down.
- **Cinematics and your own actions play flat.** Things out in the world get quieter with distance.
- **`AudioEmitter` surprises, measured:** it is 9 dB quieter than the same sound flat, at any
  distance, and pans so hard that 30 degrees off-centre is one ear only. It suits small sources such as
  footsteps and other players' weapons. For anything wide, balance left and right yourself, 6 dB at most.
- **Loudness follows scale.** A basic hit is never louder than the ultimate, and the
  payoff is the loudest moment of its own effect.

## 7. Check the real mix

Studio's `video_capture` records sound. Record from the player's view, then:

`python SK/scripts/check_mix.py clip.mp4 mix.png --events "ignite=1.3,blast=9.2" --anchor blast`

Look at the picture and the numbers, and judge them with `qa/sfx.md`. Fix, record again, and
only then hand it to the user to listen to. Every sound job ends with this check, also after the last small fix.
