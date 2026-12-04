---
name: ios-list-design
description: Design, implement, or review native iPhone lists and browsing grids when deciding row hierarchy, metadata, grouping, tap behavior, or multi-selection.
---

# Design iOS lists

Start with the distinction people scan for and the interaction they expect from each item. Design a normal item, a long item, and an item in selection mode before refining density.

- **Lead with identity.** Give the name the clearest emphasis. Put supporting context beneath the name when it needs several words. Use the trailing lane for a comparable quantity, a predictable accessory, or a direct control. An inset divider can align with the text column to keep the leading icon associated with its row. Notes' Folders rows lead with a name, then place a count beside a chevron. The All iCloud list gives titles priority over dates, excerpts, and folder labels. Files' Recents grid uses previews for recognition and quiet date and size metadata.
- **Group by the user's next decision.** Use spacing and a header when a group changes how items are found or interpreted. Reminders' overview gives the time-oriented smart lists priority as tiles and places user lists in compact rows below them. Notes' Folders groups by account. Both are product choices about how users find items.
- **Give the row a predictable tap.** A destination can carry a muted summary and a disclosure indicator. A factual row needs only a value. An immediate action needs an identifiable control. Settings' Battery row for Battery Health is a destination with a summary, and the metrics inside Battery Health are read-only. Use `ios-settings-design` for preference-specific controls.
- **Make selection a separate interaction.** When tapping normally opens an item, use a clear entry to selection mode and change the tap to selecting. Show a selection indicator per item, an exit, and the scope of batch actions. Show the count when it clarifies what an action affects. Files' Browse selection shows circles over thumbnails, a Select Items heading and exit, and a disabled action bar at zero selection. Keep selected items identifiable by shape and accessibility state as well as color.

Prefer `List`, `Section`, `NavigationLink`, and `List(selection:)` with `EditMode` where appropriate. If a grid fits recognition better, use a native grid with explicit selectable controls. Keep select, complete, and open semantically distinct when they coexist. Reserve swipe actions and context menus for shortcuts to commands people can find through a visible route. [Apple HIG: Context menus](https://developer.apple.com/design/human-interface-guidelines/context-menus)

**Example.** A seed inventory row reads “Basil” with “Genovese” below and “3 packets” before the disclosure indicator. Selection replaces disclosure with a selection indicator, and Move stays disabled until there is a selection.

## Check on iPhone

- Compare three similar rows at a glance. At large Dynamic Type, verify names wrap before essential status or the tap target becomes unreadable.
- With VoiceOver, verify the name precedes useful metadata and selected state is announced. Check that tapping an accessory does its own job without also opening the item.
- Enter selection, try zero, one, and multiple synthetic items, then exit. Verify selected styling, batch scope, and return to browsing.
