---
name: ios-navigation-design
description: Design, implement, or review native iPhone navigation when choosing tabs, pushed destinations, sheets, titles, or Back and dismissal behavior.
---

# Design iOS navigation

Name the user's current place, the destination, and what should be restored when they return. For a review, trace one complete trip from entry to return before changing the chrome.

- **Tabs** are peer destinations people revisit. Keep their names and order stable and retain each destination's useful context. Put actions such as New or Sort in a toolbar. Files exposes Recents, Shared, and Browse as peers, while Browse can reopen at the previously visited folder. Its separate Back and Forward history is useful in a file browser. [Apple HIG: Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- **Push** a related destination in the current hierarchy when users may browse farther or return repeatedly. Give the destination its own title and preserve the parent scroll position or selection. Settings' Battery page opens Battery Health and returns to the same position in Battery. Notes' Folders page uses the same hierarchy for its folder list.
- **Present a sheet** for a bounded task with a clear exit and, when needed, a commit. Give it an explicit Cancel or Close control. Use Back for steps within a sheet that has its own navigation. Notes' New Folder and Calendar's New Event both keep the underlying location available after cancellation. [Apple HIG: Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets)
- **Keep orientation while content moves.** Prefer a system large title where the destination name anchors a browse screen and an inline title when vertical room or local context matters. Keep Back and any action needed throughout the flow reachable in the native bars. On the already-scrolled Settings Battery screen, the compact title and Back remained visible above the content. Calendar keeps Today where users can find it across year and month views. The year label on Back tells users the scale they will return to, while the month title tells them where they are. Persistent Today solves a date-navigation problem specific to Calendar.

Use `TabView` with a `NavigationStack` for each tab that needs a hierarchy, `NavigationLink` for destinations, and `.sheet` with semantic toolbar placements for bounded tasks. UIKit equivalents include `UITabBarController` and `UINavigationController`. Let native bars adapt to supported OS versions and safe areas.

**Example.** In a seed catalog, Browse and Saved are tabs. Browse pushes “Basil” from “Herbs”. Add to collection opens a sheet. Cancel returns to Basil and Back returns to the same place in Herbs.

## Check on iPhone

- Scroll a long destination. Check title legibility at the top and after scrolling, Back reachability, and that bar chrome leaves the last item reachable.
- Switch tabs from a nested screen and return. Verify the requested path and scroll context. Test both native Back and the interactive back gesture where supported.
- Close the sheet from its button and with swipe dismissal where enabled. Verify the originating view, selection, and scroll position.
