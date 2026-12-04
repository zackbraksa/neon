---
name: app-icon-design
description: Design, generate, integrate or audit iOS and macOS app icons in Zakaria's porcelain-and-glass style, including native default, dark, tinted and clear appearances. Use for app icon artwork and appearance pipelines, not in-app toolbar symbols or general UI styling.
---

# App icon design

Capture the app's identity in one original symbol, then deliver production
artwork and native appearances. This is Zakaria's workflow, not official Apple
guidance. Apple is a reference for material craft and clarity; use original
symbols and do not imply Apple authorship.

## Scope and discovery

Read the owning app's instructions, README, icon configuration and export/build
scripts. Identify platforms, deployment minimums, selectable alternate icons and
fixed white-label brands. Preserve approved symbols and colors; otherwise choose
a recognizable motif grounded in the app's purpose.

If present, read `docs/app-icon-design.md` as the project-specific source of
truth. This skill is self-contained elsewhere. Honor an explicitly chosen style
when it differs from the family default.

Match the task: audits report gaps, concepts explore directions, implementation
integrates and verifies. Icon work does not itself authorize installation,
publishing, pushes, global appearance changes or unrelated brand replacement.

## Visual direction

- Pale neutral porcelain face with one optical-glass symbol. Distinct app colors
  and original silhouettes, legible at 32px and 16px.
- Front-on orthographic composition, symbol roughly within the central 60–66%
  of the square, optical centering and generous quiet margins.
- Shallow depth, broad almost-flat faces, fine polished edges, controlled
  upper-left light, restrained highlights and a tight soft contact shadow.
- Avoid tiny details, lettering, puffy jelly, thick plastic, bloom, giant
  reflections and heavy bevels.
- Full-bleed square artwork. No baked outer squircle, frame, border, tile shadow
  or transparent outer margins. The operating system supplies the enclosure.

## Artwork and layers

Use the available image-generation capability and its applicable instructions
for raster artwork. Inspect references first. Treat style references as material
references, not subjects to copy. Do not substitute a flat vector approximation
for the requested rendered glass finish.

Read [artwork prompts](references/artwork-prompts.md) when generating or editing.
Generate one asset per app/brand, rather than shipping a sliced concept sheet.
Save exact prompts beside production artwork.

| Source | Contract |
| --- | --- |
| Canonical master | 1024 × 1024 sRGB, opaque, porcelain to all corners. |
| `Default.png` | Byte-identical to the selected canonical master/export. |
| `Foreground.png` | Transparent, same canvas, symbol geometry and alignment. |
| `.icon/icon.json` | Native appearance and material configuration. |
| Compatibility exports | Appropriate older-system PNGs and/or Mac ICNS. |

Normalize generated size/color before designating the canonical master. Extract
the foreground without changing geometry, position, intrinsic highlights or
internal details. White symbol details remain opaque; actual holes/gaps become
transparent. Check alpha edges against black and white.

## Native appearances

For implementation, appearance diagnosis or audits, read
[native integration](references/native-integration.md). A copyable baseline is
in [assets/icon.json](assets/icon.json); verify compatibility with the installed
toolchain rather than treating this schema snapshot as permanent.

Deliver `Default`, `Dark`, `TintedLight`, `TintedDark`, `ClearLight`, `ClearDark`
where supported. Use transparent foregrounds and system tint/material behavior.
Six flattened manually colored PNGs do not establish native clear/tinted support.

Preserve deployment minimums, identity, signing and alternate registrations.
Include the icon only in host-app resource phases, on both platforms for shared
targets. Cover each selectable alternate and each fixed branded build.

## Regeneration and acceptance

The export workflow must synchronize the approved default, matching foreground
and compatibility exports. Refresh the foreground when changing the master.
Preserve configuration and aliases; never replace the foreground with opaque
artwork. README documentation names exact sources, prompts, export command,
foreground-refresh procedure and all appearance styles.

Verify dimensions, color space, alpha, master/default parity and configured
paths. Render six styles on the target platforms at 256px, 32px and 16px. Compare
with a consistent sample tint and inspect edges, gaps, clipping, contrast and
retained details. Build affected targets and inspect compiled appearance metadata
and fallback resources. A package on disk or JavaScript export alone does not
establish native icon integration.

Distinguish artwork, source, native-render, compiled-bundle and installed-device
evidence. Identify untracked/uncommitted assets and missing coverage. Do not
infer installed behavior from source or interactive style switching from previews.
Report saved artwork/prompt locations, integrated targets, checks and limitations.
Show a compact labeled preview when useful.
