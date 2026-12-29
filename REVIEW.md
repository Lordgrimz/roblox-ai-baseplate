# Reviewing the Roblox game template

This template runs a Roblox shop where players spend saved coins on inventory items.

Prioritize bugs that can erase a profile, charge twice, grant an item without payment
or lose a purchase on rejoin. Trace a purchase from the remote through server validation
to the saved balance and inventory. Check what happens on a retry or a disconnect.
Flag any change that exposes server secrets to clients or risks overwriting Studio work.

- Cite `file:line` for each finding. Give the input or sequence of events that triggers it
  and describe what the player or developer loses.
- Skip lockfiles, generated files and checks already covered by CI.
- Treat naming and style as minor comments. Include at most five of them.
- On a repeat review, examine only changes since the previous review.
