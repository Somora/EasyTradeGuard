# EasyTradeGuard 0.3.0 · public beta

A local English checklist for World of Warcraft: Forever (Interface 16001). It helps you review player trades before clicking Trade. It cannot verify another player's intent, guarantee delivery, or detect fraud.

## Install

Extract the beta ZIP into `Interface/AddOns/` so the folder is `Interface/AddOns/EasyTradeGuard` with EasyTradeGuard.toc and the three Lua files directly inside. Enable it at character selection and log in. No libraries or price data required.

## Review a trade

Click the round **EasyTradeGuard coin icon** on the minimap to open or close the compact settings panel. Left-drag to reposition it; the angle is saved per character. If your UI hides minimap buttons, use `/etg`. The basic panel offers Style, Sound, Show current trade and **Advanced / ledger**; ordinary trades do not need the ledger. The review panel automatically docks beside the visible trade window, follows it when moved, and chooses another side if screen space is limited. Drag the review panel to detach for that trade; click **Dock** to reattach. A new trade resets docking. If a replacement UI hides the original trade frame, **Show current trade** or `/etg show` opens a detached fallback. **Give** and **Get** show six slots each with actual names, icons, quality colors, quantities and tooltips when available. Missing or restricted links show `?` and an item-ID fallback. Red incoming rows and a short change list show differences from the first nonempty partner offer or your last review. Click **Review** to reset the comparison after inspecting the current offer. Lock sale also resets the baseline. This does not accept or block any trade.

- **Lock sale** compares subsequent offers with the current totals.
- **Mark gift** deliberately marks an outgoing-only offer.
- **Reset plan** removes the current plan; the regular review panel remains focused on items, gold and changes.
- **Advanced** opens the local ledger with Sale terms, Craft agreement, History and Outstanding. The **Basic** button returns to the compact settings panel.
- **Sale terms** in Advanced opens a guided form for items given, items expected, gold paid and gold received.
- **Craft agreement** opens a guided form for materials, the single product promised and any fee paid now. The product is owed later, not in the current trade.
- Enter base IDs or pasted item links in the item fields, optionally followed by `x` and a quantity; comma-separate multiple items. A bare ID means one item. Leave an item field blank for no items. Gold accepts up to four decimal places. Invalid terms are rejected without changing the existing plan.
- **Show trade** in Advanced reopens the active review panel. Sale terms and Craft agreement are available during an active trade only.

In Sale terms or Craft agreement, enter valid terms, type a template name and click **Save template**. Templates are stored per character and separated by agreement type (30 each); saving an existing name replaces it. Use **Next saved** to cycle names, **Load template** to fill the draft, then review and explicitly select **Apply terms**. Delete template only removes the saved terms. Neither template loading nor saving applies a plan or changes the actual trade.

Neither panel nor any button changes the Blizzard trade. Stop to inspect one-way, changed, unmatched or unknown offers. Matching totals and marked gifts still warrant review.

### Appearance and optional sound

Open the compact settings panel using the minimap or `/etg`. Cycle **Style** through Dark teal,
Classic gold, High contrast, Classic WoW and Class colored. The chosen style
is saved per character and applies to the trade, terms and ledger panels.
Class colored uses the player's class color when it is available; Classic
WoW uses Blizzard's built-in dialog artwork.

**Sound: off** is the default. Enable it from the settings panel, then click
**Review** (or **Lock sale**) on a readable offer. A single native warning
sound can play when the observed partner offer subsequently changes. It
does not repeat until you explicitly review again, and it does not play
for your own changes, new trades, restricted/unknown snapshots, or a cached
item link merely becoming available. Re-review after switching sound on.
Audio is a reminder, not proof of any promise or wrongdoing.

### Drop items into terms

Drag a bag item onto the appropriate give/get item field in **Sale terms**
or **Craft agreement**. Each validated drop stages one unit, regardless of
the stack being dragged; edit the `x` quantity before applying. A different
crafting product must be cleared with **Clear get** first. Invalid,
non-item or restricted cursor payloads are not consumed. **Clear give**
and **Clear get** only edit the local draft. Review the counts and select
**Apply terms**; nothing is added to the actual trade.

## After closing

Accepting or closing a trade alone leaves the outcome **uncertain**. A normal sale or gift can become `game-confirmed` only after a fully readable, unchanged offer accepted by both parties and the exact localized game completion message and matching `GetGameMessageInfo` string identifier `ERR_TRADE_COMPLETE` during or immediately after closing. Craft handovers and deliveries always require explicit verification; the game message is recorded only as supporting evidence. Missing links, changes, cancellation, or ambiguous events remain uncertain. Open **Advanced / ledger > History**, search by partner, status, item ID or record number and click a row to inspect the full details. Check your inventory, money and the last observed terms.

- **Confirm record** then **I verified - apply** explicitly records a completed trade. Unknown, empty and unmatched offers cannot be confirmed.
- **Cancel record** then **I verified - apply** marks an uncertain trade that did not complete as cancelled. Leave ambiguous records unresolved.
- **Copy report** opens a local selection for Ctrl+C; Escape closes it. Nothing is transmitted.
- History keeps the last 100 sessions per character. Outstanding crafting agreements persist separately. New records include the handover date and age, not a promised deadline; a legacy record shows a date if still recorded, otherwise unknown. The panel quietly indicates the number of open agreements with the exact current partner, without chat messages, auto-selection or auto-trading. Click **View due** beside that notice to open Outstanding filtered to the exact partner; the notice remains visible in the ordinary review panel even when Advanced is closed.

A confirmed crafting handover opens an agreement. Select **Outstanding** in the ledger to see what is owed, the partner and the original materials/fee. Combine the partner filter (partial name, `=Name-Realm` for exact name, or `#ID`), product ID/name and age filter (any, under 24 hours, at least 24 hours, at least 7 days, unknown). Product names depend on the client's readable item cache; use the ID if the name is unavailable. Select an open order to save or clear a private plain-text note of up to 240 bytes. Notes remain local to the outstanding agreement, survive reload and partial delivery, and are not included in copied reports or used in the balance/verification rules. During a return trade with that partner, choose the agreement and click **Plan (partial) delivery**. Receive only the product, up to the outstanding amount, without gold or outgoing items. Check receipt and confirm the **new** trade record. Partial returns reduce the balance. Full returns close it.

## Power-user commands

`/etg` opens the compact settings panel. `/etg panel` and `/etg ledger` explicitly open Advanced. Use `/etg help` for the command list. Existing commands remain available.

- `/etg sale 123x4 - 0 2.5` expects four items given and 2.5 gold received.
- `/etg craft 123x4,456x2 789x3 1` expects those materials and one gold now, with three units of 789 owed later.
- `/etg lock`, `gift`, `review`, `reset`, `show`, `hide`, `due`, `deliver ID`, `history [search]`, `report ID`, `confirm ID`, `cancel ID`.
- `/etg clear YES` outside a trade clears history, including unresolved records; the UI has no clear button. Confirmed outstanding agreements are kept. SavedVariables are written by WoW on normal logout or reload.

## Limits

Only observed events and accessible APIs are available. Last snapshots may be stale or incomplete. An all-nil slot looks empty. Occupied enchant slot 7, detected currency changes and failed reads require manual review. Plan matching still uses base item IDs, counts and gold. The visual review also compares readable slot hyperlinks and quality; unknown variants are never assumed equivalent. Enchants, currencies and value are outside scope. Partner names and realms can change. No chat monitoring, automatic trades, public lists or external messages.

## Verification

Run `luac5.1 -p *.lua tests/*.lua` and `lua5.1 tests/run.lua` from this folder. These mock the client and exercise the manifest, events, buttons and slash commands.

For live testing, use two players and low-value items in Forever.

1. Check that the minimap click and `/etg` open the compact settings panel, not the ledger. Open Advanced and return with Basic; verify direct `/etg panel` and `/etg ledger`. Check the minimap tooltip, drag and position after reload, panel docking, drag/detach, Dock, movement of the trade window, close and reopen with Show current trade. Check both name/realm and both money fields as they change. Verify empty slots and split stacks.
2. Lock a sale, change each item, quantity and gold separately. Check warnings before Trade. Mark a gift and then modify it.
3. Cancel after acceptance and reopen. Verify no agreement, no stale intent and no duplicate record. Check enchant slot handling and Lua/taint errors.
4. From Advanced, use the guided Craft agreement form (including a pasted link and invalid quantity), complete a cheap handover, verify inventory and use the explicit two-step confirmation. Reload and verify the balance. Confirm the basic trade panel displays View due for the exact partner; click it and verify the filtered ledger. Return the product in two trades, confirming each. Check the remaining amount after each step.
5. Search and page through history, copy a report, cancel a disposable uncertain record, and clear disposable test history only with the explicit slash command. Verify normal Blizzard trading remains unaffected.
6. Cycle all five styles and reload; check trade panel docking, terms and ledger with standard UI and ElvUI. Enable sound, review and change the partner's offer; listen once, re-review, and verify that repeated events or your own changes remain quiet.
7. Drag a bag item into each terms field, adjust the quantity, clear a draft and add a different product; verify the actual trade never changes and the draft requires Apply. Filter outstanding orders by partial/exact partner, product ID, cached name and age. Save and clear a private note, reload, and confirm the note is omitted from exported reports and balances remain unchanged.

Completion detection uses the documented `UI_INFO_MESSAGE` event from [SystemDocumentation](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/SystemDocumentation.lua) and the message identifier returned by `GetGameMessageInfo`, as used in [UIErrorsFrame](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIErrorsFrame/Mainline/UIErrorsFrame.lua). If the runtime does not supply the exact identifier and localized global, no automatic confirmation occurs.

Forever references used for API behavior include [TradeFrame](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/TradeFrame.lua), [TradeInfo events](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/TradeInfoDocumentation.lua) and [MoneyFrame](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_MoneyFrame).

## Author and license

Copyright © 2026 Geoffrey Vanlommel (Somora). EasyTradeGuard is free software distributed under the [GNU General Public License version 3 only](LICENSE) (GPL-3.0-only), without warranty. See the [beta release notes](CHANGELOG.md).
