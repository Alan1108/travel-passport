# Iconos — Travel Passport

Set monoline: grid de 24 px, trazo de 2 px, terminales rectas, uniones en inglete, sin rellenos.
Todos usan `stroke="currentColor"`, así que heredan el color del widget.

Uso con [flutter_svg](https://pub.dev/packages/flutter_svg):

```dart
SvgPicture.asset(
  'assets/icons/globe.svg',
  width: 24,
  colorFilter: const ColorFilter.mode(AppColors.ink, BlendMode.srcIn),
)
```

Requiere añadir `flutter_svg` a `pubspec.yaml` y `- assets/icons/` en `flutter: assets:`.

## Equivalencias con lo que usa hoy el código

| Icono | Reemplaza a |
| --- | --- |
| `back` | `Icons.arrow_back_rounded` |
| `chevron-left` | `Icons.arrow_back_ios_new_rounded` |
| `chevron-right` | `Icons.chevron_right_rounded, Icons.arrow_forward_ios_rounded` |
| `close` | `Icons.close_rounded, Icons.clear_rounded` |
| `add` | `Icons.add_circle_outline_rounded` |
| `check` | `Icons.check` |
| `stamp` | `Icons.approval_rounded` |
| `add-stamp` | `Icons.add_location_alt_outlined` |
| `globe` | `Icons.public_rounded` |
| `pin` | `Icons.location_off_outlined (tachar en código)` |
| `home` | `Icons.home_rounded` |
| `calendar` | `Icons.calendar_month_rounded` |
| `star` | `Icons.star_rounded / star_outline_rounded (color de tinta para el estado)` |
| `add-photo` | `Icons.add_photo_alternate_outlined` |
| `edit` | `Icons.edit_rounded, Icons.edit_outlined` |
| `delete` | `Icons.delete_outline_rounded` |
| `search` | `Icons.search_rounded` |
| `rotate` | `Icons.autorenew_rounded` |
| `photos` | `Icons.broken_image_outlined` |

Iconos nuevos sin equivalente actual: `forward`, `passport`, `map`, `compass`, `trip`, `ticket`, `flag`, `tag`, `note`, `camera`, `share`, `settings`, `table`, `stats`, `lock`.

## Ícono de la app

- `app_icon.svg` — fuente vectorial (1024 × 1024, sin esquinas: iOS y Android aplican su máscara).
- `app_icon_1024.png` — listo para `flutter_launcher_icons` (`image_path: assets/icons/app_icon_1024.png`).
