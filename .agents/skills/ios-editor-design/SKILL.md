---
name: ios-editor-design
description: Design, implement, or review native iPhone quick entry, document editors, and forms when deciding focus, keyboard behavior, saving, or dismissal.
---

# Design iOS editors

Choose the editing surface from the smallest meaningful edit and the consequences of committing it. Define what Return, Done, Cancel, interactive dismissal, and leaving the app do before implementing them.

- **Use inline entry for short, repeated capture.** Keep the source list visible, focus the essential field, and offer contextual defaults with optional details close by. Reminders' Today add control opens a focused inline row with the date context and optional controls. Completing the untouched editor returned to Today without a visible new row.
- **Use a sheet for a bounded form with its own commit.** Lead with the field that starts the task, reveal relevant defaults, and group secondary fields. Calendar's New Event sheet focuses the title, takes its initial date from the selected day, and disables the commit control while the title is blank. Notes' New Folder selects its proposed name for replacement and offers separate Cancel and commit controls. A ready-to-use default and an empty required field have different validation needs.
- **Give sustained writing room.** Use a document surface when the main task is working in the content. Keep common editing commands close to the insertion point and secondary tools within reach. Apple's Notes guide documents its New Note editor deriving the title from the first line and exposing tools for formatting and checklists. Title derivation is a product choice. [Apple iPhone User Guide: Create and format notes](https://support.apple.com/guide/iphone/iph1ac0b3a2/ios)
- **Make persistence predictable.** Keep drafts separate from saved data for an explicit commit. With autosave, preserve edits on exit and surface failed saves where users can recover. Cancel an untouched draft directly. If swiping away dirty work would discard it, offer a clear choice to resume, keep a draft where supported, or discard. Keep entered text through validation and save errors. [Apple HIG: Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets)

Use `TextField` for short values, `TextEditor` or native text views for document content, and `FocusState` to direct focus when the task begins. Pick a submit label that matches the action, and preserve Return for a newline in multiline input. Keep the active field and commit reachable above the software keyboard. Verify with and without a hardware keyboard. Apply `.interactiveDismissDisabled` only when dismissal would bypass the intended draft handling.

**Example.** Add “Order basil seeds” from This Week with the list prefilled. A new delivery appointment opens a sheet with the selected day and a focused title. If saving fails, keep the title and dates in the sheet with a retry.

## Check on iPhone

- Open quick entry and the longer form using a software keyboard, then repeat with a hardware keyboard. Check initial focus, visible field, keyboard insets, Return, and focus after adding.
- Try an untouched draft, meaningful edits, and a simulated save failure. Verify Cancel, swipe, and commit match the editor's persistence rules.
- Scroll the form at large text size and edit the last field. Confirm the active field and route to commit remain reachable.
