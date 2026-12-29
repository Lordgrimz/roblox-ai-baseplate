# Purchases

Players can buy different items once each and see what they paid.

## Sub-features

- `buy-hat` buys a Party Hat.
- `repeat-hat` refuses a duplicate.
- `buy-sword` buys a second item.

## How to get to it (user POV)

From the starting shop press Party Hat twice, then Wooden Sword. Wait for each result.

## Driving it with Studio MCP

Start at 100 coins. Use the Drive payload for each row. Check both balances each time.

| Button | Message | Coins |
|---|---|---:|
| `party_hat` | Bought Party Hat! | 75 |
| `party_hat` | You already own that. | 75 |
| `wooden_sword` | Bought Wooden Sword! | 25 |

## Gotchas

Input during a pending purchase can be ignored. Wait for Doctor to show all buttons
active again. A rate-limit message does not prove duplicate rejection.
