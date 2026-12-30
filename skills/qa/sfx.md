# QA for sound

You cannot hear, so evidence is a recording of the real game, `sfx/scripts/check_mix.py`, and
the list of visible events. Answer each question with a time or a number.

## Does it make sense?

1. **Is every visible event heard?** Step through the recording. Count them: three cuts,
   three sounds. Name any that are silent.
2. **Is every sound seen?** A sound with no cause on screen is a mistake.
3. **Does each sound fit its cause?** Right material, size, speed and distance. Would someone with their
   eyes shut guess roughly what happened?
4. **Do repeats differ,** and does a combo build to its last hit?
5. **Does it sound like the theme?** Name the layer that belongs to this theme alone. A space cut that sounds like any sword fails.
6. **Is it this effect's own sound?** Nothing borrowed from another effect, and little left as it came
   from the store.

## Is it well made?

| Check | Pass |
|---|---|
| Timing | the hit is within 30 ms of its frame, never early by more |
| Payoff | the biggest moment is the loudest, by 2 dB or more over what led to it |
| Contrast | quiet before loud; planned silence really reads as silence |
| Range | the hit has weight, body **and** bite: highs within about 10 dB of the lows in its first quarter second |
| Mud | not everything piled into 150-500 Hz |
| Clipping | true peak at -2 dB or lower, no flat-topped samples |
| Left and right | within 3 dB, unless it really is off to one side |
| Mono (phones) | loses less than 3 dB |
| Phone speaker | the event still reads without anything under 200 Hz |
| Scale | quieter than bigger effects, louder than smaller ones |
| Ending | fades or rings out; no cut tail, no click, nothing left playing |
| Interrupted | Skip or cancel stops all of it |
| Repeated | fine on the tenth time in a minute, for anything used often |

**Compare the finisher with every hit before it, from the recording.** Six well-made hits measured as loud as the seventh, so nothing
felt big. Lower the lead-up; do not raise the finisher into the limiter. When a move's looks grow, look at its sound again: a cut that
became huge was still using its old thin sound.

**Look at left and right separately.** An overall loudness number once hid effects that played in one ear only.

## Then say what is unknown

Whether it *feels* right needs ears. Tell the user what was measured and what was not, and
ask about specific moments ("does the ignition feel heavy enough?"), not "is it good?". Their
answer beats every number here; save it as a lesson.
