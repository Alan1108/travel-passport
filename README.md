# Travel Passport

![Travel Passport: stamp the places you have been and watch them light up on a globe](design/banner.png)

A passport you keep for your trips. Open the book, stamp the places you have
been, and watch them light up on a globe.

Built with Flutter for iOS and Android. **No account, no backend, no network
needed:** everything is stored on your phone.

## Features

- **A passport that behaves like a book.** Tap the leather cover and it fades
  to an open book. Pages turn with a real page curl and a moving shadow. Drag a
  page, tap the arrows, or tap the lower-right or lower-left page corner to go
  forward or back. Portrait shows one page at a time; landscape shows a
  two-page spread.
- **Onboarding.** On first launch you fill in the holder page: your name,
  where you are from (country and city), your cover colour and your table.
- **Stamps.** Every trip is an ink stamp on a visa page. There are six stamp
  styles, each slightly distressed and rotated, in ink, red, green or purple.
- **Trip details.** Place (a country from the built-in list, or any free-text
  place), city, date, 1 to 5 star rating, tags, a note and photos.
- **Globe.** Your visited countries are inked in on a 3D globe you can drag,
  fling and pinch to zoom. Tap a country to see your trips there or to add a
  stamp. Your home city is marked with a pin, and a Home button spins the globe
  to it.
- **Country picker with a globe.** When adding a stamp, pick the country on a
  globe or search the list. Choosing in the list spins the globe to it.
- **Holder page.** Shows your place of origin, a mini globe with your home pin,
  and your stats. Other pages show your countries count and stats per year.
- **Editable cover.** Change the name, title, label, year, leather colour, home
  city and background in the cover editor.
- **Three table backgrounds.** Night flight (default), Walnut desk and
  Cutting mat.
- **Private by design.** Trips, photos and settings never leave the device.

## Design and languages

The app was redesigned from the mockups in `design/` (see `design/README.md`). Only the 3D leather passport and page-curl book kept their original look; everything else uses the navy / cream / coral language with Anton, Archivo Narrow, Instrument Serif, Share Tech Mono and Special Elite.

- Shared UI kit: `lib/widgets/ui/` (see its README): 34 monoline icons (`AppIcon`), round buttons, pills, paper pages, night backdrop.
- Spanish and English: `lib/l10n/` (`context.tr('area.key')`). The language follows the device; it can be overridden in the cover editor. Country names are still English only.
- App icon: `assets/icon/`, rendered by `flutter test tool/render_app_icon_test.dart`.

## Getting started

Requirements: Flutter with Dart `^3.13.7`. This project is pinned to the
`stable` channel through [fvm](https://fvm.app) (`.fvmrc`).

```bash
fvm flutter pub get
fvm flutter run --profile        # recommended on a real device
```

Use `--profile` or `--release` on a physical iPhone. Debug builds need the
Xcode debugger, which can hang while installing, and they are noticeably slower
than the real app.

### iOS device troubleshooting

- Open `ios/Runner.xcworkspace`, not `Runner.xcodeproj`. Opening the project
  causes "Framework 'Pods_Runner' not found". If it persists, run
  `fvm flutter clean && fvm flutter pub get && (cd ios && pod install)`.
- "Upgrade's application-identifier does not match": the app is already
  installed from a different signing team. Delete the app from the phone, or
  keep using the same team in Xcode (Runner, Signing & Capabilities).
- Developer Mode must be on (Settings, Privacy & Security), and you may need to
  trust your developer profile (Settings, General, VPN & Device Management).
- `Error executing osascript: -2`: allow your terminal to control Xcode in
  System Settings, Privacy & Security, Automation.

## Project structure

```
lib/
  main.dart                    app root, providers, onboarding gate, routes
  models/models.dart           Trip, PassportProfile, Country
  theme/tokens.dart            colours, leather and table themes
  data/
    passport_store.dart        store contract (ChangeNotifier)
    passport_store_impl.dart   local persistence (shared_preferences + files)
    countries.dart             offline country list with flags
    cities.dart                offline city search (7k+ cities)
    tags.dart                  suggested trip tags
  screens/
    onboarding_screen.dart     first-run holder page setup
    cover_screen.dart          closed passport on the table
    pages_screen.dart          the open book and its pages
    add_trip_screen.dart       add or edit a stamp
    trip_detail_screen.dart    trip details and photo gallery
    map_screen.dart            the globe screen
    country_globe_picker.dart  pick a country on a globe
    cover_editor_screen.dart   cover, home city and table settings
  widgets/
    book/                      page curl and open-book layout
    table/                     background painters
    globe.dart                 offline 3D globe (CustomPainter)
    leather_cover.dart         procedural leather cover
    stamp_widget.dart          rubber-stamp painter
    ...
assets/data/
  countries.json               country codes and names
  cities.json                  cities with coordinates
  world.json                   simplified country outlines
tool/
  build_world.py               builds world.json from Natural Earth
  build_cities.py              builds cities.json from GeoNames
```

## Data and storage

- Trips and the profile are saved as JSON in `shared_preferences`.
- Photos are copied into the app's documents folder.
- Deleting a trip also deletes its photos.
- Country outlines come from Natural Earth (110m), and cities from GeoNames
  (cities of about 100k people or more, plus capitals). Both are bundled and
  work offline.

## Known limitations

- Very small countries (for example Malta or Singapore) are missing from the
  globe outlines. They can still be stamped and counted.
- Lakes are not cut out of country shapes.
- Fonts are loaded through `google_fonts`, so the first launch needs internet
  once for them to download. Bundling the font files is planned.
- Android has not been tested yet.

## Development notes

Dev-only flags, passed as `--dart-define`:

| Flag | Effect |
| --- | --- |
| `TABLE_THEME=0\|1\|2` | Force a table background (Walnut, Night flight, Mat) |
| `DEBUG_PAGE=n` | Open the book on page n |
| `DEBUG_TURN=0.5` | Freeze a page turn mid-curl |
| `DEBUG_LANDSCAPE=true` | Force the two-page spread |

`context.md` holds the project goals and decisions, and `memory.md` is the
running build log.
