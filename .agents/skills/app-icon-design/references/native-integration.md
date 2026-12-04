# Native integration and verification

## Baseline

```text
AppIcon.icon/
  icon.json
  Assets/
    Default.png
    Foreground.png
```

`../assets/icon.json` is a project-tested raster-family starting point. It selects
opaque porcelain normally and transparent foreground for `dark` and `tinted`.
Native mono configuration serves tinted and clear in light/dark variants.
Default fill is sRGB `(0.96, 0.97, 0.98)`; dark is `(0.055, 0.060, 0.075)`.

The raster artwork intentionally contains intrinsic glass lighting. The baseline
disables extra colored-mode glass, group shadows, specular effects and
translucency, enabling glass for the tinted specialization. This is a family
choice, not a universal Apple requirement. Inspect native output when changing
material settings. Do not combine fixed `image-name` with
`image-name-specializations` or bake a user's chosen tint into source imagery.

Use current Icon Composer and toolchain documentation over blindly copying JSON
across versions. Verify version-sensitive behavior against installed source and
official documentation.

## Xcode

- Put `.icon` beside, not inside, `.xcassets`, with the recognized Composer file
  type and host-only resource membership. Account for synchronized folders to
  avoid duplicates.
- Select its name with `ASSETCATALOG_COMPILER_APPICON_NAME`. Shared iOS/macOS
  targets must include it on both platforms; watch for an iOS-only filter.
- Exclude widget/share/test resource phases. Preserve alternate registrations.
- Xcode generates compatibility images from the selected Composer package.
  Keeping a same-named legacy catalog does not prove it supplies the fallback.
  Inspect generated metadata and compiled bundle contents.

## SwiftPM and Electron packaging

Compile into `Assets.car`, embed in bundle resources, select the matching
`CFBundleIconName`, and retain classic ICNS plus appropriate `CFBundleIconFile`.
Compile before signing. Compiler failures must stop packaging before replacing
a working app.

Inspect the installed Electron packager before adding hooks: some versions
discover a sibling `.icon` from the configured ICNS path. Verify custom artwork
and generated plist names. A generic name such as `Icon` is not evidence that
Electron's default artwork shipped.

The existing classic Mac convention places an 824 × 824 rounded tile at
`(100, 100)` in a transparent 1024 canvas, radius 184, exported to ICNS sizes.
This is only a compatibility-export convention. Never inset/mask Composer
layers or apply the classic mask twice.

## Expo and fixed brands

Read the exact installed/locked SDK's config types and native prebuild icon
implementation, with its matching official docs. Where supported, set `ios.icon`
to the `.icon` directory and retain a top-level opaque PNG for other platforms.
Android `adaptiveIcon` and `userInterfaceStyle` do not establish Apple icon
appearance support. Avoid an SDK upgrade when the locked toolchain supports it.

Select each fixed brand's package and PNG through the existing build selector,
without introducing runtime branding. Follow native-generation conventions.
Use disposable prebuild output to verify package copying, host membership and
selection without checking generated native projects into source unnecessarily.

## Native rendering

Locate the installed Icon Composer executable. Example, fish-compatible syntax:

```fish
"/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool" \
  /absolute/path/AppIcon.icon --export-image \
  --output-file /tmp/app-icon-dark.png --platform macOS \
  --rendition Dark --width 256 --height 256 --scale 1
```

Use platform `iOS` for iOS. Export `Default`, `Dark`, `TintedLight`,
`TintedDark`, `ClearLight`, `ClearDark` at 256/32/16 pixels. Inspect current tool
help for optional tint/design-generation controls. Do not assume `xcrun ictool`
resolves to the correct executable.

The renderer can report “file couldn't be opened” for a valid package when its
service is inaccessible from a sandbox. Investigate access before changing the
schema; use the normal tool permission mechanism when needed. Do not disable
platform protections or keep retrying without new evidence.

Standalone Mac compilation example: adapt package names and deployment minimum
to the actual app, keeping outputs disposable.

```fish
mkdir -p /tmp/app-icon-compile
xcrun actool /absolute/path/AppIcon.icon \
  --compile /tmp/app-icon-compile --platform macosx \
  --minimum-deployment-target 14.0 --app-icon AppIcon \
  --output-partial-info-plist /tmp/app-icon-compile/IconInfo.plist
/usr/bin/assetutil --info /tmp/app-icon-compile/Assets.car
```

## Acceptance evidence

1. Assets: 1024px sRGB, opaque default, alpha foreground, exact default/master
   bytes, aligned glyph, clean edges and retained internal details.
2. Renders: all six styles on each target platform at large/small sizes, with a
   consistent sample tint. Check halos, speckles, clipping, cutouts, white mattes,
   contrast and legibility.
3. Build: host membership, icon selection, alternates and brand builds. Inspect
   compiled image-stack appearance metadata, plist names and fallback resources.
   JavaScript bundle export alone is not a native icon build. Run applicable
   project checks.
4. Regeneration: default, matching foreground and fallbacks remain coherent;
   README names sources, prompts, command and foreground-refresh step.
5. Authorized installation only: verify signature, identity, resource parity
   and OS-resolved icon. Distinguish observed style switching from exported
   previews. Preserve preferences and user data.

## Official references

- [Apple app icon design](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- [Icon Composer](https://developer.apple.com/documentation/xcode/creating-your-app-icon-using-icon-composer)
- [Configuring icons](https://developer.apple.com/documentation/xcode/configuring-your-app-icon)
- [Expo app config](https://docs.expo.dev/versions/latest/config/app/): consult
  the version matching the project rather than assuming latest applies.
