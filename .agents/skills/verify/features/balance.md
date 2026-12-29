# Balance and catalog

Players see a balance and item prices when their profile loads.

## Sub-features

- `shop-ready` shows the initial balance and catalog.

## How to get to it (user POV)

Join the game and look at the shop on the left.

## Driving it with Studio MCP

Run Doctor before input. Expect 100 on Server and Coins: 100 on Client.
Match all three button names and prices to the index. Require a blank Message.

## Gotchas

Loading... is temporary. A missing balance is never zero. Start a fresh Play for this check.
