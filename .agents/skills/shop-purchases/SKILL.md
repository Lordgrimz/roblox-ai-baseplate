---
name: shop-purchases
description: Check the Roblox template's coin deductions, inventory grants, duplicate purchases and pre-load refusals when changing the catalog or purchase service.
---

# Shop purchase verification

An approved purchase must debit the listed price and add exactly that item without
yielding. A refusal must preserve coins and inventory. A break can charge a player twice,
grant an item for free or leave the balance out of sync with the profile.

## Run

From the repository root use standalone Lune 0.11.2. Lune runs the actual Luau purchase
code with an in-memory profile, so this needs no Studio session, network or credentials.

```sh
lune run .agents/skills/shop-purchases/check.luau
```

If the Rokit shim has no project pin and that version is installed in its tool storage,
use PowerShell from the root.

```powershell
& "$HOME/.rokit/tool-storage/lune-org/lune/0.11.2/lune.exe" run .agents/skills/shop-purchases/check.luau
```

Require exit zero and PASS for 16,272 pairs, 32,544 loaded requests and three pre-load refusals.

## Scope

The checker enumerates every integer starting balance from 0 through 225 coins (the cost
of all items), every subset of the three items, and every ordered pair of catalog requests
including retries. It checks the response, full inventory, stored coins and player attribute
after each call. It also attempts each item before loading. Owned items must give
AlreadyOwned even if the balance is low. A suspended purchase fails the check.

The test supplies the player, events, Trove connection adapter and a current, already
reconciled profile. It uses the service's real load handler and purchase code. It does
not test migration, durable saves, competing servers, network input, rate limits,
Robux, longer sequences or balances outside the bound. Use [verify](../verify/SKILL.md)
for real button clicks, message text and replication.

## Coverage and updates

Last checked against `882913a382df8fd2a494c3d8af4f1a07e5a2a026`. Review changes with

```sh
git diff 882913a382df8fd2a494c3d8af4f1a07e5a2a026 -- src/shared/Shop.luau src/shared/Types.luau src/server/Config.luau src/server/Services/DataService.luau src/server/Services/ShopService.luau
```

- `src/shared/Shop.luau` supplies the catalog, getItem and checkPurchase. The checker
  independently lists prices so an unintended catalog change fails.
- `src/server/Services/DataService.luau` supplies Start, loadProfileAsync, purchase and
  syncAttributes. Review profile changes against `src/shared/Types.luau` and
  `src/server/Config.luau`.
- Manually confirm that `src/server/Services/ShopService.luau` still passes a validated
  catalog item to purchase. The runner starts after this boundary.

On failure report the starting balance, ownership mask and request order. Add 1 for Party Hat,
2 for Wooden Sword and 4 for Pet Rock to decode a mask. Compare the failing step with the
server's profile writes. A missing Roblox API in the adapter is a harness gap. Preserve a
reachable counterexample and report it instead of weakening the assertion.

For an intentional rule change update the independent expectations, bounds and totals.
In a disposable copy remove the line that deducts the price and require a balance failure.
Discard the copy, rerun on unmodified code and advance both commit references only after
confirming the check still matches the covered functions.
