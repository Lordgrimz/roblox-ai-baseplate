# Sound design

## Decide what players need to know

Give each sound a meaning and a listener. Separate immediate input feedback from a
confirmed result. In a shop, a quiet button click can acknowledge input. Play the
purchase confirmation only after the server approves it. Preserve a visible message
for players who cannot hear it.

A starting mix, from most to least important, is an urgent threat, the player's
result, nearby actions, routine input, then ambience. Change that order for the game.
In a rhythm game the beat may be the most important signal. Test the worst overlap
and remove low-priority repetitions before raising the volume of anything else.

| Family | What should remain recognizable | Stress test |
|---|---|---|
| Input | A short contact sound | Press rapidly. Each press should remain distinct without a continuous buzz. |
| Result | Different shapes for success and refusal | Hide the picture and identify which played. Then mute and check the screen. |
| Warning | A distinctive opening, heard once on a state change | Stay inside the warning zone, leave, then return. |
| World | Direction and distance to the source | Turn the camera, walk away and listen with a second player. |
| Ambience | A sense of place during quiet gaps | Check whether a nearby warning still cuts through. |

## Shape and timing

Start with the contact, add enough body for weight, then shorten the tail until the
next action is clear. A bass layer alone can disappear on phone speakers. Compare
a version with frequencies below 300 Hz filtered out. This is a diagnostic, not a
model of every device. Confirm on real hardware. For frequent sounds vary the
recording or spacing as well as pitch. Preserve the meaning across variants.

Allow one spoken announcement at a time. Interrupt for higher-priority news and
discard queued news once it is stale. Keep independent music and effects settings
if both are present. Check actual silence at zero and low-volume intelligibility.

## References

- [Roblox sound design walkthrough](https://create.roblox.com/docs/resources/beyond-the-dark/sound-design) covers environmental audio.
- [Roblox accessibility](https://create.roblox.com/docs/production/publishing/accessibility) informs redundant feedback and player settings.
- [TU/e research on audio feedback](https://research.tue.nl/en/publications/that-sounds-juicy-exploring-juicy-audio-effects-in-video-games/) examines immersion. It does not set loudness targets for this project.
- [Pitch variation](https://gamedeveloper.com/audio/the-power-of-pitch-shifting) gives approaches for repeated effects.
