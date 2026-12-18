# UI kit (Round 7 redesign)

Import everything with `import '../widgets/ui/ui.dart';` (barrel: tokens, AppType, AppTheme, l10n, all widgets below).

## Tokens / type
- `AppColors` (tokens.dart): night, nightDeep, nightMid, nightGlow, indigo, indigoDeep/Mid/Soft/Light/Pale, spine, paperCream, paperFoil, ink, mutedInk, labelInk, coral, gold, stampRed, mint, onNight, onNightMuted, onNightFaint, hairlineNight, navyGlass. Old names unchanged.
- `AppSpace`, `AppShadows.lift/tile`.
- `AppType.display(size)` Anton, `.label(size, spacing:)` Archivo Narrow 700, `.body(size)`, `.serif(size, italic:)`, `.mono(size, spacing:)`, `.typed(size)`. All take `color:`.
- `AppTheme.dark` (already wired in main.dart).

## Widgets
- `AppIcon(AppIconName.x, size: 24, color:, strokeWidth: 2)`; `IconGallery` (debug).
- `RoundIconButton(icon, onPressed:, semanticLabel:, variant: dark|cream|coral|outline|ink, size: 44)`
- `PillButton(label, onPressed:, variant: coral|gold|cream|navy, leadingIcon:, trailingIcon:, fullWidth: true, compact: false)`
- `SegmentedPill<T>(options: [(v,'label')], value:, onChanged:, onDark:, expand:)`
- `PaperChip(label, selected:, onTap:)`, `PaperChip.add(label)`, `DashedRRectPainter`
- `SectionLabel(text, onDark:)`
- `StepDots(step: 2, total: 6)`
- `PaperPage(number:, title:, trailing:, color:, onColor:, badgeColor:, blockColor:, texture:, padding:, child:)` fills parent
- `NightBackdrop(child:, animate:)` (MatBackground night theme now uses it)
- `FlagTile(code, count:, label:, rotationDegrees:)`
- `Pressable(onTap:, child:)` scale-press helper.

## l10n
`context.tr('area.key', args: {'name': x}, count: n)` (`key.one/.other/.zero`), `context.lang`, `context.fmtDate(d, pattern:)`, `context.monthShort(m)`. Fill `lib/l10n/strings_<area>.dart` (es + en maps, same keys). Fallback: lang -> en -> key. Language comes from `profile.language` ('auto'|'es'|'en'); change via `store.saveProfile(p.copyWith(language: 'es'))`.

## Data
- `Country.continent`, `Countries.continentOf(code)`; `Trip.inkIndex` (0 red, 1 navy, 2 green, 3 purple, null=hash).
- `PassportStats.from(store)` (see doc comment in lib/data/passport_stats.dart).
