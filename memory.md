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

## Round 2 (2026-12-18): book, globe, backgrounds
- Inspected aistudio.google.com/apps/wrapped: cover swings open to a two-page spread with spine, pages curl/bend when turning, round arrows at screen edges, colourful pages, stickers peeking out.
- Spawned 3 agents: (1) real book + page curl (lib/widgets/book/*, pages_screen.dart; portrait=single page, landscape=spread); (2) 3D globe (globe.dart, map_screen, country_globe_picker.dart wired into add_trip_screen); (3) table themes: Walnut desk (new default), Night flight, Cutting mat; PassportProfile.tableTheme, picker in cover editor.
- Fixed earlier: project pinned to fvm stable (.fvmrc) because pubspec needs Dart ^3.13.7.
- Decision: user chose 'Night flight' as the table theme (now default). Other themes stay selectable in the cover editor.
- Table themes: Night flight (default, tableTheme=1), Walnut desk, Cutting mat; lib/widgets/table/table_painters.dart, MatBackground reads store, editor TABLE section.
- PERF TODO (user reports lag): after round-2 agents finish, do a perf pass. Suspects: StampPainter saveLayer+blur per stamp (rasterize each stamp once to ui.Image / RepaintBoundary cache), blur MaskFilters in backgrounds/paper (cache as pictures), twinkle/background animations repainting, book page-turn rebuilding full pages each frame (snapshot pages to images), globe path projection allocation per frame. Measure with profile mode on a real device (simulator debug builds are inherently slow); use DevTools/`flutter run --profile`.
- Background agent finished: 3 table themes (0 Walnut, 1 Night flight=default, 2 Mat), table_painters.dart, TableThemes in tokens, editor Table section. Cover/editor not yet seen rendered. Dev aid --dart-define=TABLE_THEME=N remains in MatBackground.

- Book rework: lib/widgets/book/page_curl.dart (mesh leaf curl via drawVertices, back face, cast shadow), open_book.dart (cover hinge open/close, spread in landscape, single page in portrait, drag + arrow turns, offscreen RepaintBoundary snapshots), pages_screen.dart rebuilt (holder, coral numerals, visa pages, indigo stats, mustard MRZ finale). Orientation lock removed in main.dart. Debug defines: DEBUG_PAGE, DEBUG_TURN, DEBUG_LANDSCAPE (cover_screen auto-opens with DEBUG_PAGE).
- Book agent finished: lib/widgets/book/{page_curl,open_book}.dart, pages_screen rebuilt (holder, coral countries, visa pages, indigo stats, mustard finale+MRZ). Debug defines DEBUG_PAGE, DEBUG_TURN, DEBUG_LANDSCAPE. Live drag/turn, cover open anim, closing not verified.

- Globe: lib/widgets/globe.dart (orthographic CustomPainter, great-circle limb clipping, halftone land, brass ring, drag/inertia/pinch/auto-rotate, GlobeController.rotateTo). MapScreen now uses Globe; new lib/screens/country_globe_picker.dart wired into AddTripScreen ('PICK ON GLOBE'). world_map.dart reduced to WorldData + WorldMap.nameOf. Verified on iPhone 17 simulator (map + picker renders); touch gestures/tap not verified.
- Globe agent finished: globe.dart, map_screen (globe), country_globe_picker.dart, add_trip 'PICK ON GLOBE'. Touch interaction not verified.
- Perf pass 1: stamps wrapped in RepaintBoundary (isComplex) so saveLayer/distress raster is cached. Further profiling still needs a real device in --profile.

## Round 3 (2026-12-18): onboarding, open transition, home city
- Models: PassportProfile gained onboarded (default false on fresh install, true for old saved profiles), homeCity, homeCountryCode, homeLat, homeLon, hasHome.
- Agent A: offline cities dataset (tool/build_cities.py, assets/data/cities.json, lib/data/cities.dart), onboarding_screen.dart (name, home country+city, cover colour, issue passport), main.dart onboarding gate, home-city editing in cover editor.
- Agent B: cover->book open transition (clean fade, book already open on holder page then page-curl immediately, no hinge swing), holder page shows place of origin + mini map pin, globe home marker + HOME button (map screen).
- Interpretation note: 'fade out then straight to the page change animation' = cover fades out, book appears open and the first page turns right away.
- Tell the user if they meant something else about the transition.
- User request: tapping the book's lower-right corner = next page, lower-left = previous page (plus corner hint). Delegated to Agent B (owns lib/widgets/book/*).

## Round 3: onboarding + offline cities
- tool/build_cities.py + assets/data/cities.json (7419 cities, 280KB, GeoNames cities15000: pop>=100k plus PPLC/PPLA capitals); lib/data/cities.dart (City, Cities.search/byName).
- lib/widgets/home_city_field.dart (country + city autocomplete, free-text city pins country centroid, mini equirectangular map preview) used by onboarding and cover editor.
- lib/screens/onboarding_screen.dart: 5 steps (welcome, name, home, leather+table, issue with ISSUED stamp). main.dart gates on profile.onboarded (AnimatedSwitcher fade). Verified on iPhone 17 Pro sim by rendering each step; taps/typing not verified.
- Agent A finished: cities.json (7419 cities, 280KB), cities.dart, home_city_field.dart, onboarding_screen.dart (5 steps), _OnboardingGate in main.dart (route code lives inside it now), Home section in cover editor. Limitation: copyWith can't clear home city. Taps/typing untested.
- Added clearHome to PassportProfile.copyWith and a 'Remove home city' button in the cover editor (resets HomeCityField via key).
- Agent B finished: 380ms cover fade then book opens on holder page and turnNext(850ms) auto-curls to page 2 (startOpen), holder page Place of Origin + mini globe pin, Globe homePoint/HOME chip, HOME button on map, corner-tap zones (18%) with dog-ears. Live taps/fade frames, picker marker, landscape not verified. Stopped my earlier flutter run on iPhone 17 Pro.
- README.md rewritten (features, setup incl. fvm/--profile, iOS troubleshooting, structure, data, limitations, debug flags).
- Round 4: (1) Add stamp from globe sheet now prefills country (AddTripScreen.initialCountry); (2) Trip.flagStamp + 'USE FLAG AS STAMP' chip in add screen + _flagStamp painter (frame + flag emoji + place/date/stars); (3) removed dog-ear visuals, corner tap zones kept invisible. analyze clean; not visually verified.
- Fixes: flag chip now high contrast (paper bg + ink border; selected = red bg + white text). Globe picker: stable widget tree + GlobalKey on search field + Padding(viewInsets) so keyboard no longer dismisses on focus. Not tested by tapping.

## Round 5: share image
- Agent building share_screen.dart: 3 card designs (Globe, Stamp wall, Cover), Story 9:16 / Square 1:1, privacy toggles (name, home city; photos/notes never included), share_plus, generated on device. Entry buttons in pages_screen top bar and map screen header.

## Round 6: avatar
- User chose: illustrated avatar builder (no photo), shown on holder page, onboarding step, cover editor, and share cards.
- Agent building lib/models/avatar.dart (AvatarConfig, PassportProfile.avatar), lib/widgets/avatar/{avatar_view,avatar_builder}.dart, avatar_builder_screen.dart + integrations. Share-card integration is NOT done by that agent: lead to add AvatarView(config,size,passportPhoto) to the share cards after the share agent finishes (respect 'Include my name' toggle).

## Round 6 (2026-12-18): mockup + icon set
- Mockup canvas (Claude Design): 8 phone screens (cover, holder, visas, countries, year, globe, add stamp, share) + icon board, based on aistudio.google.com/apps/wrapped and the Night flight table.
- Added assets/icons/: 34 monoline SVG icons (24 grid, 2px stroke, square caps, no fills, currentColor), app_icon.svg + app_icon_1024.png (navy leather, dotted globe from world.json, coral Quito pin), README with Icons.* mapping.
- Not wired in yet: needs flutter_svg in pubspec and `- assets/icons/` in assets; app icon via flutter_launcher_icons.
- Round 5 done: share_plus 13.x; lib/screens/share_screen.dart + lib/widgets/share_cards.dart (Globe / Stamp wall / Cover cards, 360 logical px exported at pixelRatio 3 = 1080 wide, Story 1080x1920 / Square 1080x1080). Globe gained interactive/initialLatLon + GlobeStyle.showGlow. Share buttons in book top bar and map header. Home-city toggle defaults off. Verified exports on iPhone 17 sim; real share sheet not opened.
- Share agent finished: share_plus ^13.3.1, share_screen.dart, widgets/share_cards.dart (Globe / Stamp wall / Cover; Story 1080x1920, Square 1080x1080), Globe gained interactive/initialLatLon/showGlow, entry buttons in book top bar + map header. Defaults: name on, home city off. Real share sheet/taps/Android untested. TODO: add AvatarView into share cards after avatar agent finishes.

## Round 6: avatar builder
- lib/models/avatar.dart (AvatarConfig, 15 options, random/json tolerant), PassportProfile.avatar (+clearAvatar), lib/widgets/avatar/{avatar_view,avatar_builder,avatar_slot}.dart, lib/screens/avatar_builder_screen.dart. Integrated: holder page photo slot (tap to edit, dashed ADD YOUR PHOTO), onboarding step 3 of 6 (skippable, leaves null), cover editor Avatar section. AvatarView(config, size(width), passportPhoto) is ready for share cards. Verified on simulator: builder, holder page, onboarding step; cover editor section not seen (below fold).
- Avatar agent finished (avatar.dart, avatar_view/builder/slot, builder screen; holder page, onboarding step 3/6, cover editor section). Lead added avatar to share cards: Globe card (next to name) and Stamp wall (top-right rotated photo); follows 'Include my name' toggle; Cover card has no avatar. Not seen rendered; taps untested.
- Mockup: added 6 onboarding screens (welcome, name, avatar designer, home, leather+table, issue). Proposal: the portrait step becomes an avatar designer (skin, hair colour + 4 styles, outfit, background, glasses, surprise me); the avatar replaces the globe on the holder page photo, with a small home-pin globe badge.
- Avatar is optional: onboarding photo step has an Avatar / Globo de origen choice; holder page photo shows either the avatar or the home-pin globe (Tweak 'fotoTitular' in the mockup).

## Round 7: REDESIGN from mockups (2026-12-18)
- Mockup artifact: https://claude.ai/artifact/2J8BrGziB4G116osEpBDJd (slug 0a7d3641-515a-474d-9a26-60234f0faece). Boards: Onb0-5 onboarding (welcome, name, avatar, origin, leather+table, issue), 01 Portada, 02 Holder, 03 Visas, 04 Países, 05 Tu año sellado, 06 Globo (MI MUNDO), 07 Nuevo sello, 08 Compartir, Icons (34 monoline icons + app icon).
- Local copies of mock sources + screenshots: /private/tmp/claude-501/s/511012661219/scratchpad/mock/*.dc.html and ref-*.jpg (scratchpad, not durable).
- User decisions: keep the 3D passport; everything else follows mockups; extras (avatar, table themes, onboarding) are in the mocks; languages: Spanish + English (device language, override in editor).
- Design tokens: night navy #0b1030/#070A1C/#121a4d, indigo #4B55D6/#3a479c, paper #F3EBD8, ink #1E2447, coral #EE6B64, mustard/gold #E8B64A, ink red #B02A2A; fonts Anton, Archivo Narrow, Instrument Serif (italic), Share Tech Mono, Special Elite.
- Plan: Phase 0 (running): foundation agent = tokens/theme/type, shared UI widgets (lib/widgets/ui/*), 34-icon set (AppIcon), hand-rolled es/en l10n (context.tr, per-area string files), Trip.inkIndex, continents, PassportStats (km flown, per-year, etc.), FlagTile; app-icon agent = assets/icon + iOS/Android icon files + navy launch bg. Phase 1 (after Phase 0): A) cover/book pages (Portada, Holder, Visas, Países, Año), B) globe + add stamp + trip detail + picker, C) onboarding + cover editor + avatar + share. Then integration pass, perf, verify, README.
- Mockups copied to repo: design/mockups/ (+ design/README.md).
- Not in mockups, so dropped/adapted: 'noches' per trip (no nights field) -> show last trip city+date instead.

## App icon (2026-12-18)
- tool/render_app_icon_test.dart (run `flutter test tool/render_app_icon_test.dart`) renders the icon in Flutter: navy pebbled leather, dark spine, stitched border, orthographic dotted globe from world.json centred on South America, coral Quito marker. Writes assets/icon/app_icon.png (1024 opaque), app_icon_foreground.png, app_icon_monochrome.png, all iOS AppIcon sizes (no alpha), Android mipmap legacy + adaptive foreground/monochrome.
- Android: mipmap-anydpi-v26/ic_launcher.xml, values/ic_launcher_background.xml (#0B1030), launch backgrounds + window background navy, label 'Travel Passport'. iOS: LaunchScreen bg #0B1030, LaunchImage now 1x1 transparent, CFBundleName/DisplayName 'Travel Passport'.
- Checked PNGs only; not installed on a simulator/device.
- App icon agent finished: assets/icon/{app_icon,app_icon_foreground,app_icon_monochrome}.png, iOS appiconset regenerated (no alpha), Android mipmaps + adaptive icon (+monochrome), navy launch bg both platforms, Android label 'Travel Passport'. Render script: tool/render_app_icon_test.dart. Viewed master PNG: good; not installed on device; small-size variants from mock not built.

## Round 7 / Phase 0 (foundation) DONE
- Tokens (AppColors+AppSpace+AppShadows), lib/theme/type.dart (AppType), app_theme.dart (AppTheme.dark, fade-through transitions, no ripple), fonts preloaded in main.
- lib/widgets/ui/*: AppIcon (34 icons, path_drawing, tool/extract_icons.py -> app_icons_data.dart), RoundIconButton, PillButton, SegmentedPill, PaperChip, SectionLabel, StepDots, PaperPage, NightBackdrop, FlagTile, Pressable, README.md. MatBackground night theme = NightBackdrop (cloud shadows removed).
- l10n: lib/l10n/{l10n,strings,strings_common,strings_book,strings_globe,strings_stamp,strings_onb,strings_share}.dart; L10nRoot in main; PassportProfile.language.
- Models: Trip.inkIndex (+StampPainter), Country.continent (tool/add_continents.py, 248 mapped), Countries.continentOf; lib/data/passport_stats.dart + test/passport_stats_test.dart.
- Verified on iPhone 17 Pro sim: NightBackdrop, widgets showcase, icon gallery crisp 16-48px. Not verified: chip width fix after screenshot, es locale rendering, Material localizations on device.
- Phase 0 foundation finished (see lib/widgets/ui/README.md, lib/l10n, PassportStats, Trip.inkIndex, Country.continent, FlagTile). Lead added PassportProfile.photoMode (0 avatar, 1 origin globe). Phase 1 agents launching: A book/pages, B globe+stamp, C onboarding/editor/avatar/share.

## Round 7 / Phase 1A (book + cover) DONE
- New: lib/screens/pages/{book_data,holder_page,countries_page,visa_page,year_page,final_page}.dart (BookPlan: holder, paises, visas x5 stamps chronological, year, final); pages_screen.dart rewritten (round X / PG. nn / nn / globe-or-share top bar, prev / NUEVO SELLO pill / next bottom bar, auto-flip-on-open removed); cover_screen (globe, settings->CoverEditor, share, stats trio, ABRIR PASAPORTE); leather_cover restyled (extra optional stampCount/routeTo); dot_emblem now a home-centred orthographic dot globe from world.json (lat/lon optional, coral home dot); AvatarSlot restyled (+dark). Strings in strings_book.dart. Issued date stored in prefs key passport_issued_at_v1 (IssuedAt in book_data.dart).
- Verified on iPhone 17 Pro (en locale, fake data, empty state): cover, all 6 page kinds. Not verified: es locale, iPhone SE, landscape, curl mid-turn with new pages, photoMode 1 holder.
- Phase 1A (cover+book pages) finished. Unverified: es copy, iPhone SE, landscape, curl with new pages, stamp thunk, taps, photoMode=1, Country.name English only (not localized). Integration pass TODO after B and C.

## Round 7 / Phase 1-B (globe, stamps, add stamp, detail, picker) DONE
- globe.dart: dotted night globe (land = ~2.2deg lattice dots precomputed in _Geometry, per-frame bucketed drawRawPoints; visited coral, selected gold + outline, brass ring, gold ring home marker). GlobeStyle is now dotted-only (showRing/showShadow/showGlow + colours); share cards pick it up automatically.
- stamp_widget.dart: 6 styles (0 circle ENTRADA, 1 rect LLEGADA/SALIDA, 2 diamond, 3 pill, 4 dashed circle SALIDA, 5 ticket) + flag card when flagStamp; StampLabels (l10n words/dates), EmptyStampSlot, StarRow, tagLabel(), kStampInks/stampInkFor, StampWidget.forget(id).
- map_screen (MI MUNDO), add_trip_screen (NUEVO SELLO), country_globe_picker, trip_detail_screen restyled; strings in strings_globe.dart / strings_stamp.dart.
- Phase 1B (globe/stamps/add/picker/detail) finished. Unverified: SE layout, trip detail photo grid blank with fake photos, taps, date picker, delete dialog. Country names English-only (need es names: TODO integration).

## Round 7 (agent C: onboarding, editor, builder, share)
- New: widgets/dot_map.dart (LandMask, DotGlobe, DotMap), widgets/leather_picker.dart; rewritten onboarding, home_city_field (+HomeMiniMap), cover editor, avatar builder, share screen/cards; l10n in strings_onb.dart / strings_share.dart.
- cities.json now has a 6th column (admin1 province); City.admin; tool/build_cities.py takes admin1CodesASCII.txt.
- models/avatar.dart: 6 backgrounds appended (indexes 4-9).
- Share globe card uses B's Globe(interactive:false, initialLatLon, homePoint, GlobeStyle(showRing/Shadow/Glow:false)).
- Debug hooks removed.
- Phase 1C finished (onboarding, editor, avatar, share). Integration pass next.
- Integration: analyze clean, 4 tests pass, iOS simulator build installs and launches into new onboarding welcome (verified screenshot). Remaining: es country names, tap-through on device, SE/landscape, perf in --profile, README update, commit (awaiting user).
- README: added Design and languages section.
