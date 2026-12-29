---
name: game-sounds
description: Design, add, mix or debug Roblox sound effects, menu feedback, warnings and ambience. Use when a sound is missing, delayed, repetitive, hard to hear, harsh or masking another cue.
---

# Game sounds

Read [sound design](../../../principles/sound-design.md) first. Inspect the project's
asset list, audio routing, client event handlers and volume controls before suggesting
a change. The starter shop ships without an audio pipeline. The examples below are
design choices for games built from it.

## Define the cue

Write one sentence covering what happened, who should hear it and which visible
signal carries the same information. Choose the event that proves the outcome.
In the sample shop, `ShopPanel.luau` receives a purchase response. A button press
alone cannot justify a success sound. Test success, refusal and repeated input.

Choose a local cue for private feedback or a world source when location matters.
Decide how it competes with warnings, whether repeated events replace or overlap
each other, and when a late sound should be dropped. Keep authoritative gameplay
on the server. Make any client audio disposable with its owner.

## Diagnose silence or delay

Reproduce once from a fresh Play and again after the sound has loaded. Record
the trigger time, playback start and any competing cues. Check in this order.

1. **Availability.** Check the ID, moderation, [asset access](https://create.roblox.com/docs/projects/assets/privacy)
   and Studio Output. Confirm the build references the intended upload.
2. **Loading.** Inspect whether the asset is ready at the first trigger. Preload
   critical cues off the input path. Avoid waiting on a network load in a button handler.
3. **Trigger.** Check client and server evidence separately. Look for missed state
   changes, duplicate event bindings, stale queued messages and cooldowns.
4. **Routing.** Trace the source to the listener. Check individual, group and player
   volumes, attenuation, range, priority and how much other audio is playing.
   Respect mute settings. Do not change the user's system volume.
5. **Recording.** Listen to the source alone. Trim silence or a slow attack only
   when the event calls for immediate contact.

## Tune a recording

Compare at matched perceived loudness. Keep an approved original and a separate
candidate. For a short action, place the contact at the event, add body for weight
and keep the tail clear of the next action.

| Symptom | Try | Verify |
|---|---|---|
| Feels late | Remove leading silence and move a long swell behind contact | Compare onset against the visible event |
| Disappears on phones | Add a midrange knock that carries the identity | Compare on a phone speaker and headphones |
| Harsh | Shorten the bright tick and check the 2–5 kHz region | Repeat at normal play frequency |
| Flat | Reduce the sustained layer beneath the transient | Compare the peak with the remaining body |
| Repetitive | Alternate different takes and prevent immediate repeats | Listen through a full sequence |
| Masks a warning | Shorten or reduce lower-priority layers | Trigger both cues together |

## Prove it in play

Follow [testing](../testing/SKILL.md). Compare first use, repeated use, overlap,
distance where relevant, mute, respawn and teardown. For a private sound check a
second client. For spatial audio move beside the source and beyond its intended
range. Inspect Output and verify no new voices or connections accumulate.

Report what you heard separately from measurements. A playback flag cannot prove
audibility. If listening was unavailable, state that limitation and provide the
local files or reproduction. Check [Roblox audio requirements](https://create.roblox.com/docs/audio/assets)
before delivery. Upload or publish only when requested.
