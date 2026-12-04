---
name: macos-settings-design
description: Design or review a Mac app's Settings window, app-wide preferences, pane navigation, setting controls, or preference search. Use for macOS settings and preference flows.
---

# macOS Settings Design

Before adding a control, identify who owns the choice, when someone changes it, and what it affects.

## Decide where the choice belongs

- Put durable app-wide preferences in a dedicated Settings window, reachable from the app menu and Command-Comma. Start with a single pane when the settings fit comfortably. For more groups, use stable named panes with a clear active pane and restore the last useful pane on reopen.
- Keep frequent session or view changes close to their effect. Put a current table's sort in its headers and current document options with that document. Follow system-wide preferences by default. Offer an app-specific override only when it serves a real purpose, with an explicit System or Automatic choice when available.
- Group controls around the user's intent. Choose a toggle for two states, a radio group or picker for one of several states, and a labeled preview when words alone leave the differences unclear. Use a consistent label and control alignment. Let side notes wrap, and use help text for effect, timing, or scope.

## Make changes predictable

Apply safe preferences when their controls change if the effect is immediate and reversible. Reserve Apply or Save for a real commit boundary, such as a batch that needs validation. State when a change takes effect later or applies only to new windows. If a background service can outlive the app window or process, describe that lifecycle separately from the interface behavior. Keep status and actions distinct, such as “Connected” next to “Disconnect.” Give sign-out, resets, and other consequential actions a clear scope and label.

Add search when the breadth or depth of settings justifies it. Match terms people are likely to type, show the preference with its pane name, and take the user to the actual control or section. Keep browse navigation easy to return to when the query is cleared.

Verify the app menu and Command-Comma entry points, keyboard navigation, and selected values. Change a safe setting in a test profile and check that the effect and persistence match the label. For searchable settings, test a synonym and a query with no matches. Check that long labels and previews remain readable and that state is available without relying on color.

## Observed examples

- System Settings labeled its Light, Dark, and Auto previews and exposed the selected choice. A search for “scroll bars” led to the relevant section in Appearance.
- OrbStack opened a dedicated Settings window with Command-Comma. It placed Updates and Terminal in General and gave System, Network, Storage, and runtime-specific settings their own panes. Its “Keep running when app is quit” control spelled out the effect across the app and its background service.

## Screenshot reference

Open this annotated reference when designing a preference pane. The callouts show when to use labeled previews, how to identify the selected choice, and how to align and group related settings. [System Settings screenshot](references/system-settings-appearance.png)

[Apple Human Interface Guidelines for settings](https://developer.apple.com/design/human-interface-guidelines/settings)
