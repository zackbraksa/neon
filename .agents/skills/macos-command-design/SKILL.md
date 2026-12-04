---
name: macos-command-design
description: Design or review how people act in a Mac app using its menu bar, keyboard shortcuts, toolbar actions, context menus, command palette, focus, and Undo.
---

# macOS Command Design

Walk through the main task once as a first-time user and once as someone who repeats it daily. Decide what each important command acts on, how someone discovers it, and where focus belongs afterward.

## Put each command where people look

- Use the app menu bar for commands people should be able to discover again. Use familiar menus such as File, Edit, View, and Window when the command fits. Surface frequent window actions in the toolbar and item-specific shortcuts in a context menu. Use a palette when a command-rich app benefits from searchable actions.
- Keep the name and result consistent across the menu, toolbar, shortcut, and palette. Route each surface through the same action and availability rule. Use a real disabled state when a familiar command cannot run in the current context. Keep an accessible action name and useful help for unfamiliar icons. Check custom window chrome and embedded views for duplicate menu items or for content missing from the accessibility tree.
- Label scope where it matters. Prefer “Close Tab” and “Close Window” when both exist. A context action should clearly apply to the item invoked or to an explicitly shown selection. Window-specific commands follow the frontmost window or focused pane.
- Preserve conventional shortcuts when their actions exist, such as ⌘F for Find, ⌘W for Close, and ⌘Z for Undo. Route text editing commands to the active editor. Avoid shortcuts that steal ordinary typing, Space from a focused control, or arrows from a focused list.

## Make the keyboard path complete

Place initial focus where the user can start the main task. When opening search or a palette, focus its input. For result lists, expose the active result, support arrows and Return, and dismiss with Escape when appropriate. Restore focus to the originating context on cancellation. When a single field can search, navigate, or submit work, show the current action and what Return will do before it runs. Use native focus rings and semantic control names, roles, and selected states. Keep actions reachable without hover.

Provide Undo for meaningful reversible edits where the app supports it. Keep consequential actions explicit about their target and effect. After any operation, keep selection and focus on a useful surviving target.

Verify one main flow using the keyboard alone. Open the menu and check that labels, enabled states, and shortcuts match the window context. Try a shortcut with an editor focused and with two windows open where supported. If there is a palette, exercise opening, filtering, running a command, and cancelling. A visible shortcut hint or a discoverable accessibility label proves exposure only. Verify execution separately.

## Observed examples

- TextEdit's blank document accepted typing immediately, and ⌘Z removed the scratch edit with focus still in the editor.
- Gemini focused the composer when Mini Chat opened. Dia focused its command field on New Tab while keeping page-specific Chat associated with an existing tab.
- Calculator accepted a full expression from the keyboard with the keypad still visible.
- Spotify and Linear exposed zoom in their native View menus. Linear listed Full Screen twice, and the captured accessibility tree omitted visible issue controls. Test the contents of custom desktop interfaces as well as their native menus.
- Rex exposed distinct Change Session and Command Palette buttons with shortcut help, and directional pane actions named Split Right and Split Down. The palette's behavior could not be verified in the study.

## Screenshot reference

Open this annotated reference when designing a keyboard-first utility. The callouts show where keyboard input lands, how to offer secondary modes, and how the pointer path stays visible. [Calculator screenshot](references/calculator-commands.png)

[Apple Human Interface Guidelines for menus](https://developer.apple.com/design/human-interface-guidelines/menus) · [Apple Human Interface Guidelines for keyboards](https://developer.apple.com/design/human-interface-guidelines/keyboards/)
