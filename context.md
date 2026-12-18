# Context — Travel Passport

## Goal
Flutter app (Android + iOS) where you record destinations you've visited as stamps in a passport. No registration, no backend: all data stays on the phone.

## Visual reference
Google AI Studio "Builder Passport" screen: a pebbled navy leather passport book lying on a green cutting mat with grid rulers and soft leaf shadows. Small stickers and tickets peek out from the book. Bold condensed title on the cover, small caps labels, owner name at the bottom, a dotted-pixel emblem, stitched edge, and a dark spine band on the left.

## Decisions (confirmed by user)
- Marking: stamps on passport pages, plus a world map with visited countries highlighted.
- Entry data: country/city, date, photos, rating/tags.
- Platforms: Android + iOS.
- Cover: editable (owner name, title, color).
- Places: bundled offline country list (with flags) plus free-text places.
- Storage: local only (no accounts, no network).
- Repo: https://github.com/Alan1108/travel-passport.git (branch `main`, was empty).

## Tooling
- Flutter via fvm: `export PATH=~/fvm/versions/stable/bin:$PATH`
- Package name: `travel_passport`, org `com.alan`.
- No device/emulator was connected at project creation.

## Planned structure
- `lib/main.dart` app shell and routing
- `lib/theme/` colors, typography, textures
- `lib/models/` Trip/Stamp, Passport profile
- `lib/data/` country list, local storage repository
- `lib/screens/` cover, pages (stamps), add/edit entry, map, cover editor
- `lib/widgets/` leather cover, stamp painter, mat background, stickers

## Rules
- Keep `memory.md` updated after every meaningful step.
- Don't commit or push without the user asking.
