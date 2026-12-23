# EasyTradeGuard 0.1.0 · public beta

A local English checklist for World of Warcraft: Forever (Interface 16001). It helps you review player trades before clicking Trade. It cannot verify another player's intent, guarantee delivery, or detect fraud.

## Install

Extract the beta ZIP into `Interface/AddOns/` so the folder is `Interface/AddOns/EasyTradeGuard` with EasyTradeGuard.toc and the three Lua files directly inside. Enable it at character selection and log in. No libraries or price data required.

## Review a trade

The draggable panel opens with a trade. Give and Get show aggregated item IDs with quantities and gold. For example, 123x4 means four units of item ID 123. Check item links and quality in Blizzard's window too. Click **Lock sale** to compare future offers against the current totals. **Mark gift** deliberately marks the current outgoing-only offer for this trade. Neither button changes the game trade.

Use `/etg` for help. During a trade, `/etg reset` removes the current plan and `/etg show` reopens the panel. You can enter terms before items appear.

- `/etg sale 123x4 - 0 2.5` expects you to give four items and receive 2.5 gold. For a purchase use `/etg sale - 123x4 2.5 0`. The two optional gold amounts are paid then received, with up to four decimal places. Use a dash for no items.
- `/etg craft 123x4,456x2 789x3 1` expects you to hand over two kinds of material plus one gold now and receive three units of 789 later. Combine repeated IDs. Use at most six distinct materials and one product. The fee is optional.
- Stop and inspect any one-way, changed, unmatched or unknown offer. An intentional gift or matching totals still warrant review.

## After closing

Closing or accepting leaves the outcome **uncertain**. A request cancellation during an open session records cancellation. Otherwise use `/etg cancel 12` to mark uncertain record 12 cancelled. Always inspect your inventory, money and the last observed terms before using `/etg confirm 12` to record completion yourself. Unknown, empty and unmatched offers cannot be confirmed. Leave ambiguous records unresolved.

A confirmed crafting handover opens an agreement. Check `/etg due` for IDs. During a return trade with that partner, use `/etg deliver 12` for agreement 12. Receive only the product, up to the outstanding amount, without gold or outgoing items. After checking receipt, confirm the **new** record ID. Partial returns reduce the balance. Full returns close it.

- `/etg history` lists the last 100 sessions per character. Add a plain search term such as `/etg history Maker`.
- `/etg report 12` selects a local report for Ctrl+C. Escape closes it. Nothing is sent.
- `/etg clear YES` outside a trade clears history, including unresolved records. Confirmed outstanding agreements retain partner and terms until fulfilled. SavedVariables are written by WoW on normal logout or reload.

## Limits

Only observed events and accessible APIs are available. Last snapshots may be stale or incomplete. An all-nil slot looks empty. Occupied enchant slot 7, detected currency changes and failed reads require manual review. Only base item IDs, counts and gold are compared. Variants, item quality, enchants, currencies and value are outside scope. Partner names and realms can change. No chat monitoring, automatic trades, public lists or external messages.

## Verification

Run `luac5.1 -p *.lua tests/*.lua` and `lua5.1 tests/run.lua` from this folder. These mock the client and exercise the manifest, events, buttons and slash commands.

For live testing, use two players and low-value items in Forever.

1. Check panel placement, drag, close and reopen. Check both name/realm and both money fields as they change. Verify empty slots and split stacks.
2. Lock a sale, change each item, quantity and gold separately. Check warnings before Trade. Mark a gift and then modify it.
3. Cancel after acceptance and reopen. Verify no agreement, no stale intent and no duplicate record. Check enchant slot handling and Lua/taint errors.
4. Complete a cheap handover, verify inventory and confirm manually. Reload and verify the balance. Return the product in two trades, confirming each. Check the remaining amount after each step.
5. Search history, copy a report, then clear disposable test history. Verify normal Blizzard trading remains unaffected.

Forever references used for API behavior include [TradeFrame](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/TradeFrame.lua), [TradeInfo events](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/TradeInfoDocumentation.lua) and [MoneyFrame](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_MoneyFrame).

## Author and license

Copyright © 2026 Geoffrey Vanlommel (Somora). EasyTradeGuard is free software distributed under the [GNU General Public License version 3 only](LICENSE) (GPL-3.0-only), without warranty. See the [beta release notes](CHANGELOG.md).
