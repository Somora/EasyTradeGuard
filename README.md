# EasyTradeGuard 0.3.0 · public beta

A local English checklist for World of Warcraft: Forever (Interface 16001). It helps you review player trades before clicking Trade. It cannot verify another player's intent, guarantee delivery, or detect fraud.

## Install

Extract the beta ZIP into `Interface/AddOns/` so the folder is `Interface/AddOns/EasyTradeGuard` with EasyTradeGuard.toc and the three Lua files directly inside. Enable it at character selection and log in. No libraries or price data required.

## Review a trade

Click the round **EasyTradeGuard coin icon** on the minimap to open or close the local ledger at any time. Left-drag to reposition it; the angle is saved per character. If your UI hides minimap buttons, use `/etg` or `/etg panel`. The review panel automatically docks beside the visible trade window, follows it when moved, and chooses another side if screen space is limited. Drag the review panel to detach for that trade; click **Dock** to reattach. A new trade resets docking. If a replacement UI hides the original trade frame, **Show trade** or `/etg show` opens a detached fallback. **Give** and **Get** show six slots each with actual names, icons, quality colors, quantities and tooltips when available. Missing or restricted links show `?` and an item-ID fallback. Red incoming rows and a short change list show differences from the first nonempty partner offer or your last review. Click **Review** to reset the comparison after inspecting the current offer. Lock sale also resets the baseline. This does not accept or block any trade.

- **Lock sale** compares subsequent offers with the current totals.
- **Mark gift** deliberately marks an outgoing-only offer.
- **Sale terms** opens a guided form for items given, items expected, gold paid and gold received.
- **Craft agreement** opens a guided form for materials, the single product promised and any fee paid now. The product is owed later, not in the current trade.
- Enter base IDs or pasted item links in the item fields, optionally followed by `x` and a quantity; comma-separate multiple items. A bare ID means one item. Leave an item field blank for no items. Gold accepts up to four decimal places. Invalid terms are rejected without changing the existing plan.
- **Reset plan** removes the current plan; **History / due** opens the ledger. **Show trade** in the ledger reopens the active review panel.

In Sale terms or Craft agreement, enter valid terms, type a template name and click **Save template**. Templates are stored per character and separated by agreement type (30 each); saving an existing name replaces it. Use **Next saved** to cycle names, **Load template** to fill the draft, then review and explicitly select **Apply terms**. Delete template only removes the saved terms. Neither template loading nor saving applies a plan or changes the actual trade.

Neither panel nor any button changes the Blizzard trade. Stop to inspect one-way, changed, unmatched or unknown offers. Matching totals and marked gifts still warrant review.

## After closing

Accepting or closing a trade alone leaves the outcome **uncertain**. A normal sale or gift can become `game-confirmed` only after a fully readable, unchanged offer accepted by both parties and the exact localized game completion message and matching `GetGameMessageInfo` string identifier `ERR_TRADE_COMPLETE` during or immediately after closing. Craft handovers and deliveries always require explicit verification; the game message is recorded only as supporting evidence. Missing links, changes, cancellation, or ambiguous events remain uncertain. Open **History**, search by partner, status, item ID or record number and click a row to inspect the full details. Check your inventory, money and the last observed terms.

- **Confirm record** then **I verified - apply** explicitly records a completed trade. Unknown, empty and unmatched offers cannot be confirmed.
- **Cancel record** then **I verified - apply** marks an uncertain trade that did not complete as cancelled. Leave ambiguous records unresolved.
- **Copy report** opens a local selection for Ctrl+C; Escape closes it. Nothing is transmitted.
- History keeps the last 100 sessions per character. Outstanding crafting agreements persist separately. New records include the handover date and age, not a promised deadline; a legacy record shows a date if still recorded, otherwise unknown. The panel quietly indicates the number of open agreements with the exact current partner, without chat messages, auto-selection or auto-trading.

A confirmed crafting handover opens an agreement. Select **Outstanding** in the ledger to see what is owed, the partner and the original materials/fee. During a return trade with that partner, choose the agreement and click **Plan (partial) delivery**. Receive only the product, up to the outstanding amount, without gold or outgoing items. Check receipt and confirm the **new** trade record. Partial returns reduce the balance. Full returns close it.

## Power-user commands

`/etg` or `/etg panel` opens the ledger; existing commands remain available.

- `/etg sale 123x4 - 0 2.5` expects four items given and 2.5 gold received.
- `/etg craft 123x4,456x2 789x3 1` expects those materials and one gold now, with three units of 789 owed later.
- `/etg lock`, `gift`, `review`, `reset`, `show`, `hide`, `due`, `deliver ID`, `history [search]`, `report ID`, `confirm ID`, `cancel ID`.
- `/etg clear YES` outside a trade clears history, including unresolved records; the UI has no clear button. Confirmed outstanding agreements are kept. SavedVariables are written by WoW on normal logout or reload.

## Limits

Only observed events and accessible APIs are available. Last snapshots may be stale or incomplete. An all-nil slot looks empty. Occupied enchant slot 7, detected currency changes and failed reads require manual review. Plan matching still uses base item IDs, counts and gold. The visual review also compares readable slot hyperlinks and quality; unknown variants are never assumed equivalent. Enchants, currencies and value are outside scope. Partner names and realms can change. No chat monitoring, automatic trades, public lists or external messages.

## Verification

Run `luac5.1 -p *.lua tests/*.lua` and `lua5.1 tests/run.lua` from this folder. These mock the client and exercise the manifest, events, buttons and slash commands.

For live testing, use two players and low-value items in Forever.

1. Check the minimap icon (click, tooltip, drag and position after reload), panel docking, drag/detach, Dock, movement of the trade window, close and reopen with Show trade. Check both name/realm and both money fields as they change. Verify empty slots and split stacks.
2. Lock a sale, change each item, quantity and gold separately. Check warnings before Trade. Mark a gift and then modify it.
3. Cancel after acceptance and reopen. Verify no agreement, no stale intent and no duplicate record. Check enchant slot handling and Lua/taint errors.
4. Use the guided Craft agreement form (including a pasted link and invalid quantity), complete a cheap handover, verify inventory and use the explicit two-step confirmation. Reload and verify the balance. Return the product in two trades, confirming each. Check the remaining amount after each step.
5. Search and page through history, copy a report, cancel a disposable uncertain record, and clear disposable test history only with the explicit slash command. Verify normal Blizzard trading remains unaffected.

Completion detection uses the documented `UI_INFO_MESSAGE` event from [SystemDocumentation](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SystemDocumentation.lua) and the message identifier returned by `GetGameMessageInfo`, as used in [UIErrorsFrame](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIErrorsFrame/Mainline/UIErrorsFrame.lua). If the runtime does not supply the exact identifier and localized global, no automatic confirmation occurs.

Forever references used for API behavior include [TradeFrame](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/TradeFrame.lua), [TradeInfo events](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/TradeInfoDocumentation.lua) and [MoneyFrame](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_MoneyFrame).

## Author and license

Copyright © 2026 Geoffrey Vanlommel (Somora). EasyTradeGuard is free software distributed under the [GNU General Public License version 3 only](LICENSE) (GPL-3.0-only), without warranty. See the [beta release notes](CHANGELOG.md).
