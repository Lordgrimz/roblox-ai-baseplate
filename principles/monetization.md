# Purchases and cosmetics

## Describe the offer

Name what is granted, how long it lasts, which currency pays for it and where it
can be used. The template spends fictional coins on unique inventory entries.
It does not implement real-money checkout.

Roblox distinguishes [passes](https://create.roblox.com/docs/production/monetization/passes)
for one-time privileges, [developer products](https://create.roblox.com/docs/production/monetization/developer-products)
for repeatable purchases and [subscriptions](https://create.roblox.com/docs/production/monetization/subscriptions)
for recurring access. Check current platform rules before adding any offer, especially
paid random items. Follow the [monetization skill](../.claude/skills/monetization/SKILL.md)
for price display, entitlement checks and receipt handling.

Keep decline and close actions accessible. Avoid artificial urgency and purchase prompts
during a failure. Show a pending state while ownership is unresolved. Test cancellation,
retry, delayed confirmation and rejoining after payment. A prompt closing cannot prove a grant.

## Judge a cosmetic

- **Shape**. Can another player identify the object in silhouette at normal play size?
- **Moment**. Does the design express its theme in a real action, such as a lantern
  warming when a checkpoint is reached?
- **Visibility**. Can the owner see what they paid for without obscuring another
  player's target, route or status information?

Preview the item at gameplay scale before purchase. Compare the default and paid
versions for identical hitboxes, timing, visibility of essential cues and gameplay
outcomes. Test a crowded scene and a low-end device before adding more effects.
