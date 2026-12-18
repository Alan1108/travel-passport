# Memory — build log

Running log of what has been built and what is next. Newest at the bottom.

## 2026-12-18
- Cloned empty repo `Alan1108/travel-passport` into the project folder.
- Scaffolded Flutter project (`flutter create`, android + ios, package `travel_passport`) using fvm stable.
- Created `context.md` (goals, decisions, structure) and this file.

## Next
- Add dependencies (storage, image picker, etc.).
- Build theme, data models, country list, storage layer.
- Build cover, stamp pages, add-entry flow, world map, cover editor.
- Verify with `flutter analyze` and a build.

- Added deps: shared_preferences, image_picker, path_provider, path, intl, google_fonts, provider, uuid.
- Wrote shared contracts: `lib/models/models.dart` (Trip, PassportProfile, Country), `lib/theme/tokens.dart` (cover/paper/ink colors), `lib/data/passport_store.dart` (store interface). Assets declared: `assets/data/`, `assets/images/`.
- Wrote `lib/main.dart` (provider root with PassportStoreImpl, CoverScreen -> PagesScreen via fade + Hero 'passport-book').
- Spawned 4 parallel agents: (1) data layer: countries.json/countries.dart/passport_store_impl.dart/tags.dart; (2) cover: mat_background, leather_cover, dot_emblem, cover_screen, cover_editor_screen; (3) pages: stamp_widget, pages_screen, add_trip_screen, trip_detail_screen; (4) map: tool/build_world.py, assets/data/world.json, world_map.dart, map_screen.dart.
- Data agent finished: countries.json (249), countries.dart, passport_store_impl.dart, tags.dart; analyze clean on its files (untested at runtime).
- Map agent finished: tool/build_world.py, assets/data/world.json (175 countries, 104KB), world_map.dart, map_screen.dart. Known limits: no microstates drawn, lakes/holes ignored. Only errors were pending imports of add_trip/trip_detail screens.
- Cover agent finished: mat_background (+LeafShadowOverlay), dot_emblem, leather_cover, cover_screen, cover_editor_screen. TODO: put LeafShadowOverlay over the book in CoverScreen for the dappled look. Not yet viewed rendered.
- Pages agent finished: stamp_widget, paper_sheet, pages_screen, add_trip_screen, trip_detail_screen. Note: updateTrip must honour Trip.photoPaths as kept list.
- Integration: `flutter analyze` clean (removed stale test/widget_test.dart). Ran on iPhone 17 Pro simulator (fvm stable, device id FCCEA62E-03D1-4527-8AC3-3C29F9180F59).
- Fixed DotEmblem bug (globe was drawn around the top-left corner, now centered) and emblem sizing in LeatherCover. Cover screen visually verified.
- NOT yet visually verified: pages, add-trip flow, trip detail, map, cover editor (couldn't tap the simulator from the shell).
- Not committed/pushed yet.
