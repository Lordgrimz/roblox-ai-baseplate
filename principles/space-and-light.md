# Space, light and legibility

Start with a plain blockout. Walk the intended route with two avatars passing in
opposite directions. Check corners, doorway clearances, camera zoom, jumps and a
return route from each spawn. The [Roblox grayboxing lesson](https://create.roblox.com/docs/tutorials/curriculums/environmental-art/greybox-your-environment)
uses ten studs as a starting width for doorways and halls. Recheck that dimension
with your own avatar size and [camera](https://create.roblox.com/docs/workspace/camera).

For signs or labels in the world, decide the farthest distance at which a player
must react. Check from that distance on a small phone while moving. For a face-on
sign near screen center in a perspective camera, estimate its pixel height as

```text
screen height in pixels × sign height in studs / (2 × depth in studs × tan(vertical field of view / 2))
```

Use the actual letter height for text. Occlusion, oblique angles, glare and font
weight still need a visual check. Change size or interaction range together if a
player can act on a target they cannot identify.

Capture the darkest and brightest approaches, looking toward and away from the
light. Test with and without post-processing. Make the path and hazard readable
before adding decorative lights. For multi-map captures, confirm the intended map
is the only one loaded and hide the HUD for the environment pass. Repeat with the
HUD visible to catch obstruction. See [roblox-map](../.claude/skills/roblox-map/SKILL.md).
