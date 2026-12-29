# Insufficient coins

Players keep their coins when an item costs more than they have.

## Sub-features

- `reject-rock` refuses Pet Rock without charging.

## How to get to it (user POV)

Click Pet Rock in the shop.

## Driving it with Studio MCP

After the purchase recipe require 25 coins. For a standalone check start at 100.
Click `pet_rock`. Require Not enough coins. and both balances unchanged.

## Gotchas

The stock catalog prices the rock above the starting balance. A previously owned rock
or a different starting balance invalidates this setup. Do not inject coins.
