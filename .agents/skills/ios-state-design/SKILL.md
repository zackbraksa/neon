---
name: ios-state-design
description: Design, implement, or review native iPhone screen states for first load, refresh, empty collections or search results, recoverable errors, and retry.
---

# Design iOS screen states

Decide what is known and what the user can do. Model first load, successful empty results, stale data during refresh, and failure distinctly. Keep the surrounding context that still works.

- **Place feedback at the scope it explains.** Calendar's month view keeps the grid, selected day, Today, and Add visible when its agenda region says “No Events”. Reminders' Today keeps its time sections and Add when it has no tasks. Both preserve orientation. The plain message and the empty time sections are different ways of explaining a successful empty result.
- **Give an empty state one useful next step when needed.** For a new collection, show a clear creation or import route if the user can act. A quiet empty date or completed queue may need only a label if its usual controls are already visible. For no search results, retain the query and offer to edit it or clear filters. Keep unaffected content reachable. Notes shows a scoped “No Notes” summary while keeping child folders available.
- **Distinguish first load from background refresh.** Show progress near what is loading. Keep usable content and navigation during refresh and describe the state briefly if users need to understand it. In Notes' All iCloud view, a small activity indicator appeared alongside the note count while rows remained visible. Use determinate progress when the fraction is known and indeterminate progress when it is unknown. [Apple HIG: Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)
- **Put recovery with the failure.** Use a screen-level message when the main content is unavailable, an inline message for a failed region, and an unobtrusive status when cached content is usable. State what happened in plain language and offer an action that can help now. Preserve query, context, or draft across retry and clear the message when recovery succeeds. Use an alert when the failure requires immediate attention or prevents the user's next decision. [Apple HIG: Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts)

Use `ProgressView`, `ContentUnavailableView` where supported, and native buttons for Retry or Clear Filters. Keep announcements meaningful for VoiceOver when a state changes. Prefer a compact message in a small region and reserve a full-screen treatment for situations where the whole surface is affected.

**Example.** A deliveries app shows “No deliveries” below the selected day. Search for “Basil” with a warehouse filter can offer Clear Filters. If the day's refresh fails while cached entries remain, show the last update and Retry above those entries.

## Check on iPhone

- Render a deliberately slow first load, a successful empty response, and a refresh with existing rows. Verify the screen never flashes an empty result before loading resolves.
- Compare an empty collection, an empty filtered result, and an offline failure. Verify the title and navigation still orient users, and each offered action fits its cause.
- Force a failure then a successful retry with fixtures. Verify preserved context, visible recovery, and readable status at large Dynamic Type.
