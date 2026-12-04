---
name: ios-action-design
description: Design, implement, or review native iPhone toolbars, overflow menus, contextual commands, selection actions, and destructive controls.
---

# Design iOS actions

Assign each command a target and scope before placing it. Identify the primary action for the current task and decide which actions need to stay reachable while content scrolls.

- **Keep common actions visible.** Put a frequently used action in a native toolbar position where its target is clear. Group actions with related scope and give the main action more emphasis when it drives the screen. Reminders' Today gives Add its own prominent control and keeps list options and Search in the navigation bar. Notes' Folders puts New Note beside Search near the bottom and uses separate top controls for folder management. Placement follows each app's task.
- **Use overflow for secondary actions on the current screen.** Label commands by outcome, group by purpose, and use a native selected state for reversible view choices. Files' Browse menu groups Select and folder commands separately from layout and sort, and marks the current layout and sort. Reminders' Today menu combines list-level commands with checked grouping and a sort summary.
- **Use contextual actions for the tapped item.** A long press or swipe can accelerate frequent operations. Give important commands a reachable menu or visible alternative for people who do not discover the gesture. In batch mode, switch to tools that act on the selection. Files' Browse replaces the tab bar with batch controls and leaves Share, Move, and Delete unavailable before there is a selection. [Apple HIG: Toolbars](https://developer.apple.com/design/human-interface-guidelines/toolbars), [Apple HIG: Context menus](https://developer.apple.com/design/human-interface-guidelines/context-menus)
- **Match friction to the consequence.** Use a destructive role and an explicit verb. For common reversible deletion, provide real recovery through undo or trash. Confirm uncommon irreversible loss, name the affected item or count, and provide a safe Cancel. A destructive confirmation is a separate decision from the presence of a trash icon. [Apple HIG: Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts)

Implement with semantic `ToolbarItem` placements, `Menu`, `.contextMenu`, `.swipeActions`, and `Button(role: .destructive)` where appropriate. Use a confirmation dialog for choices such as keeping or discarding a draft, or an alert when a critical irreversible consequence needs attention. Label icon-only actions for accessibility and let the system draw bar and button treatments.

**Example.** A seed archive keeps Add visible, puts Sort in the list menu, and offers Rename on a packet's detail page and context menu. Batch Move activates for selected packets. “Delete packet permanently” confirms which packet is affected.

## Check on iPhone

- Scroll and open the overflow menu. Verify the main action remains reachable, current menu selections are apparent, and an icon's VoiceOver label states the action.
- Switch from browsing to zero, one, and multiple selections. Verify the commands affect the intended scope and the exit restores browsing.
- With synthetic items, verify Cancel keeps data, confirmed destructive actions affect only the named items, and promised recovery actually restores them.
