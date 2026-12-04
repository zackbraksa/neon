# Artwork prompts

Replace the subject and colors with the app's identity. Save final wording,
reference asset and generation/edit mode with the artwork. Follow image tool
instructions; do not silently switch to a separately billed API/CLI workflow.

## Opaque master

```text
Use case: stylized-concept.
Asset: one final square app icon master, 1024 × 1024 sRGB, opaque.
Subject: [original app symbol, palette and essential internal details].
Style reference: [approved family reference, if provided], material style only.
Very pale neutral cool-white porcelain face extends completely to all edges
and corners. Center the symbol within the central 66% with generous quiet
margins. Front-on orthographic view. Thin optical glass with broad almost-flat
faces, shallow thickness, fine polished cut edges, restrained intrinsic
highlights and richer color at material thickness. Soft upper-left light and
a tight soft contact shadow. Clear original silhouette at 32px.
No outer rounded tile, frame, border, tile bevel, exterior tile shadow,
surrounding display surface, lettering, watermark, extra objects, puffy jelly,
bloom or heavy reflections.
```

Verify actual output size and color space. Normalize and inspect the production
master before extracting the foreground.

## Transparent foreground edit

Provide the approved master as edit target. Request genuinely transparent output
using the tool's transparency option when available.

```text
Use case: background-extraction.
Remove ONLY the pale porcelain background and external shadow/glow outside
this existing symbol. Preserve its EXACT silhouette, geometry, proportions,
position, size, colors, intrinsic glass edges and internal details. Keep the
original square canvas and margins. Do not redraw, simplify, inflate, crop,
enlarge or reposition. Empty canvas, actual holes and gaps must have genuine
transparent alpha. Keep opaque white details that belong to the symbol.
No matte, checkerboard, tile, shadow or new objects. Clean crisp edges must
work on black and white backgrounds.
```

Clarify symbol-specific invariants, such as a checkmark being a cutout versus a
white inlay. Compare silhouette, scale and alignment with the master. Correct
material drift, lost details or matte through focused edits, not blanket color
thresholds that erase intentional white or translucent elements.
