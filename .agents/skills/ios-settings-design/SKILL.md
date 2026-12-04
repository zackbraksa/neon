---
name: ios-settings-design
description: Design, implement, or review an iPhone app’s in-app Settings using native iOS patterns for navigation, grouping, account identity, controls, and status.
---

# Design iOS Settings

Start from the app’s actual settings and the decisions people come here to make. For each item, identify its scope (device, app, account, or individual object), its current value, and what tapping it does. Sketch the root and one representative detail page before choosing styling. For a review, apply the same questions to the existing screens and report the specific rows that mislead.

## Structure the root

- Use a large Settings title and an inset grouped list. Give each group one recognizable purpose. Separate groups with space and separate siblings with thin inset dividers. Add a section heading only when it supplies context the row names omit.
- When identity governs the app’s data, lead with an account row: avatar or initials, prominent display name, one secondary line explaining the account or its state, native disclosure. Use a neutral fallback for missing identity. For a local-only app, begin with its most useful preferences.
- Keep routine state quiet. Surface the current value on a destination row when it answers a question at a glance. Promote an actionable failure to its owning row and put the explanation and recovery action one tap inside. Distinguish pending, offline, and failed based on actual state.
- Let the size of the product drive navigation. A few preferences can occupy one group. Introduce subpages for coherent sets of controls, long choices, or management tasks. Search earns its place when people need help locating settings across many destinations.

## Give each row one interaction

| Intent | Presentation |
| --- | --- |
| Change a binary preference immediately | A specific label and native trailing switch. Keep label and switch one accessible control. |
| Choose among values | Show the selection on the parent row. Use a native picker or push a choice list when explanation or space warrants it. |
| Inspect or manage something | A full-width disclosure row, optionally with a secondary trailing summary. Keep the label stable as the summary changes. |
| Read a fact | A label and secondary value. Omit disclosure and tap styling. Explain unfamiliar terms in a nearby section footer. |
| Perform a consequential action | Name the action explicitly. Separate it from routine controls. For sign-out, a centered red button at the end of Account is appropriate; preserve the app’s confirmation and pending-work behavior. |

## Build detail pages around their content

- **Account.** Push a page with a compact navigation title and native Back. A centered profile header can show a larger avatar, name, and email. Group sign-in methods, connections, and account-owned services below. Use accurate labels for linked providers; a linked method alone does not establish the current session’s login method. Show actions that make sense in the signed-in or signed-out state.
- **Status and diagnostics.** Apple’s Battery page leads with current condition, then gives context before listing related controls. Borrow that order when people need to interpret a result. Add a chart only if it answers a real question. On Battery Health, a plain value and a short footer explain a metric without turning it into another destination.
- **Summaries and controls.** Settings' Battery page summarizes Power Mode on a disclosure row. The Power Mode page puts the actual switches next to their specific labels and explains their consequences in the relevant section footers. Use a summary on the parent when it helps explain current behavior, and place the controls together on the destination when their settings or tradeoffs belong together.
- **Lists of managed items.** Reuse a consistent leading image or glyph, primary name, and secondary identifying detail when needed. Align separators to the text column. Reserve the trailing edge for a meaningful value or disclosure. Use synthetic names and values in reusable examples.

## Render and verify

Prefer SwiftUI’s NavigationStack, Form or inset-grouped List, Section, NavigationLink, LabeledContent, and Toggle, or their UIKit equivalents. Let the platform supply safe areas, disclosure indicators, scrolling titles, colors, and control behavior. Use a consistent icon column where it aids scanning; plain labels work well on factual detail pages. Allow long labels and identity values to wrap or stack at larger text sizes.

Inspect the root and a pushed page on an iPhone-sized render. Can someone identify the active account, predict what tapping each row does, and find the setting or recovery action they came for? Check Back navigation, narrow width, large text, and relevant appearance and account states. Exercise state changes with fixtures where available. Report which states were actually rendered and which were assessed from source.
