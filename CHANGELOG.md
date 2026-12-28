# EasyTradeGuard Changelog

## Unreleased - stable candidate

- Compact default settings screen and ordinary trade review; Advanced opens the local ledger and agreement forms on demand. Existing records remain intact, and View due gives direct access to an exact partner's outstanding orders.
- Optional, off-by-default partner-offer change sound, armed only by an explicit review or locked sale; plays at most once until re-reviewed.
- Five per-character visual styles, including Classic WoW dialog art and Class colored.
- Add bag items directly to the guided terms draft, one unit per drop; explicit clear, quantity edits and Apply terms.
- Combine outstanding-order partner, item and age filters, and save private notes without altering agreement balances or copied trade reports.
- Keep conservative completion, manual crafting verification and trade control unchanged.

## 0.3.0 - public beta

- Save, load and delete reusable local sale/crafting terms templates. Loading only fills the review form; explicitly apply the plan.
- Record handover time and show outstanding agreement age; preserve unknown ages for legacy entries.
- Quiet in-panel exact-partner reminder for open agreements.
- Existing confirmation and trade protections remain unchanged.

## 0.2.0 - public beta

- Show readable item icons, names, quality and tooltips, with item ID fallback.
- Highlight partner slot, quantity, variant and gold changes against a review baseline.
- Recognize game-reported completion only for unchanged, accepted, readable trades; keep crafting ledger verification manual.

### Guided trade and crafting UI

- Dock the review panel beside the visible trade window and follow movement without anchoring to Blizzard controls; support manual detach and reattach.
- Added a movable native minimap launcher with per-character position, a dark trade review panel and guided sale/crafting forms for item IDs, pasted item links, quantities and gold.
- Added searchable, paginated local history, record details, copy report, explicit two-step confirm/cancel, and an outstanding agreements tab with partial return planning.
- Kept the original manual trade and inventory verification rules, slash commands, per-character ledger and Forever-only client target.
- Added GUI integration regression coverage; live two-player validation still required.

# EasyTradeGuard 0.1.0 — public beta

By Geoffrey Vanlommel (Somora) · GPL-3.0-only · World of Warcraft: Forever only (Interface 16001)

- Review both sides of a player trade, including item totals and gold. Lock an offer or enter terms to spot changes.
- Mark intentional gifts and track material handovers, outstanding products and partial deliveries.
- Search the last 100 sessions per character and copy individual reports locally.

Extract the addon ZIP into Interface/AddOns and type `/etg` for help. Start with a low-value trade.

**Check the trade yourself.** The panel compares base item IDs, quantities and gold. Verify item quality, variants, enchants and other currencies manually. Missing or restricted data can leave the display incomplete. The addon cannot verify intent or guarantee delivery. Acceptance and closure do not prove completion. Check inventory and money before confirming records with `/etg confirm ID`.
