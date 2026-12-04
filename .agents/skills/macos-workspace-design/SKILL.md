---
name: macos-workspace-design
description: Design or review a Mac app's main window and content hierarchy. Use for new macOS interfaces, redesigns, or decisions about desktop layouts, sidebars, inspectors, tables, toolbars, resizing, and visual density.
---

# macOS Workspace Design

Identify the main task and the object people work on. For an existing app, read its design guide and inspect the current window first. Preserve its identity and reuse its components where they support the task.

## Choose the window around the work

- Give a document, editor, or canvas the main surface. Use a leading sidebar when people regularly switch between stable destinations or collections. Add a separate results or item list when choosing an item is a distinct step. Use an optional trailing inspector for attributes or tools tied to the current selection. Give it an explicit show or hide control and make its target clear when selection changes.
- For a utility with one recurring job, keep its state and primary control together in a compact window. Reveal history or advanced modes on demand. A compact companion to a larger app should open ready for its one task and offer a clear route back to the full workspace.
- Give the title or selection one clear place to establish context. Group toolbar controls by job, such as navigation, actions on the selection, view mode, and search. Use the system toolbar and its overflow where available. Keep frequent actions reachable when the window narrows. When people switch views of the same data, show the active view and preserve a useful anchor, such as the selected date or item.
- Use aligned rows and semantic type roles to establish hierarchy. Use tables for comparing attributes across many items. Align comparable numbers and expose the current sort. Use separate surfaces where content behaves differently, such as a scrolling table with a persistent summary. Repeated containers, badges, and headlines cost vertical space and weaken the hierarchy.
- Let the system supply window chrome, selection states, and materials where possible. Reserve prominent color for meaningful selection, deliberate brand treatment, and important states. Keep long text, editors, and dense tables on legible backgrounds. Any custom chrome needs a usable drag region, readable inactive state, and working window controls.

## Design the smaller window too

Decide which content must stay usable at the supported minimum size. Collapse an optional pane, let the toolbar overflow, or reduce the number of secondary columns as appropriate. Keep navigation available and preserve the current selection, scroll position, and draft where they are still valid. Give each window its own selection and focus when the app supports independent windows.

Verify the first useful window and one realistic populated state at normal and minimum sizes. Try switching selection and reopening optional panes. Inspect light and dark appearance, the inactive window, and unusually long labels where relevant. Use representative empty or error states when they change the layout.

## Observed examples

- TextEdit gave a blank document nearly the entire window and put formatting controls in a single strip. An editor can borrow that hierarchy with a different instrument set.
- Activity Monitor paired a sortable table with a persistent aggregate summary. OrbStack used collapsible container groups so people could scan projects first and reveal their individual containers on demand.
- Device Hub kept device selection, the simulator canvas, and an optional inspector in distinct regions. Linear gave the issue text the center and kept properties and related work alongside it.
- Calendar kept the displayed date and Today control available when switching between Week and Month. Calculator kept the result and keypad in a compact window and revealed history in an optional sidebar.

## Screenshot reference

Open this annotated reference when designing a workspace with a sidebar, a live canvas, and an inspector. The callouts show what each region owns. [Device Hub screenshot](references/device-hub-workspace.png)

[Apple Human Interface Guidelines for macOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos)
