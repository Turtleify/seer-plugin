# One set of animations for every body

Do not make a set per body type. Make one, store it so it fits any body, and correct the rest while it plays.

1. **Find out which bodies are allowed.** R15, R6 or both (Game Settings > Avatar), and whether the avatar settings
   enforce one body or scale range. Scripts cannot read all of this, so ask the user to look if it matters. If the
   place enforces one body, animate for that and stop here. R6 has other joints: it needs its own set, so suggest
   R15 only unless the game wants R6.
2. **Store turns, not positions.** Joint turns fit any arm or leg length. Only the hips' movement, the travel and
   the walk speed are distances: multiply those by *this body's leg length / the animated body's leg length*.
3. **Correct live, cheaply.** After the pose, each frame:
   - solve the second hand onto a two-handed weapon (two-bone reach);
   - lift or lower the hips so the lowest planted foot meets the floor;
   - nothing else. It is a few lines of maths per character, no extra clips and no extra tokens.
   Roblox's `IKControl` can do the hand and feet if the clips play as ordinary uploaded animations.
4. **Weapons keep one size,** or scale by the body's height if a giant would look silly. Keep reach fair in combat.
5. **Read the body again when it changes** (new character, new outfit or scale while playing).
6. **Test on extremes, not on everything:** the user's own avatar, classic blocky, tall and thin, and short and wide.
   `Humanoid:ApplyDescription` with other scales changes the body in a running playtest. Watch hands on the weapon, feet
   on the floor, and thick arms or big heads going through the chest or weapon.
   If a pose only fails on thick bodies, move the hands further from the chest in the clip: it helps everybody.
