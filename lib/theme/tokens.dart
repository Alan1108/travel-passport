import 'package:flutter/material.dart';

/// Cover leather colors. Index stored in PassportProfile.coverColor.
class CoverPalette {
  static const covers = <CoverColor>[
    CoverColor('Navy', Color(0xFF2B3A8C), Color(0xFF1B2566)),
    CoverColor('Burgundy', Color(0xFF7A1F3A), Color(0xFF4F1224)),
    CoverColor('Forest', Color(0xFF1F5A44), Color(0xFF123A2B)),
    CoverColor('Black', Color(0xFF2A2A2E), Color(0xFF131316)),
    CoverColor('Mustard', Color(0xFFB8862B), Color(0xFF7E5A18)),
  ];
}

class CoverColor {
  final String name;
  final Color base;
  final Color dark;
  const CoverColor(this.name, this.base, this.dark);
}

class AppColors {
  // Cutting-mat table
  static const mat = Color(0xFF3E9E6E);
  static const matDeep = Color(0xFF1F6B47);
  static const matLine = Color(0x33FFFFFF);
  // Paper pages
  static const paper = Color(0xFFF3EBD8);
  static const paperEdge = Color(0xFFDCCFB0);
  static const ink = Color(0xFF1E2447);
  static const inkRed = Color(0xFFB02A2A);
  static const inkGreen = Color(0xFF1F6B47);
  static const inkPurple = Color(0xFF55307E);
  static const foil = Color(0xFFE8E2D0);

  // --- Redesign palette (Round 7) ---
  // Night navy
  static const night = Color(0xFF0B1030);
  static const nightDeep = Color(0xFF070A1C);
  static const nightMid = Color(0xFF121A4D);
  static const nightGlow = Color(0xFF2A3A8C);
  // Indigo
  static const indigo = Color(0xFF4B55D6);
  static const indigoDeep = Color(0xFF3A479C);
  static const indigoMid = Color(0xFF4B58A8);
  static const indigoSoft = Color(0xFF5B67B5);
  static const indigoLight = Color(0xFF8890E6);
  static const indigoPale = Color(0xFFC9CFF5);
  static const spine = Color(0xFF1B2566);
  // Paper
  static const paperCream = Color(0xFFF3EBD8);
  static const paperFoil = Color(0xFFE8E2D0);
  static const mutedInk = Color(0xFF6B6450);
  static const labelInk = Color(0xFF4A4536);
  // Accents
  static const coral = Color(0xFFEE6B64);
  static const gold = Color(0xFFE8B64A);
  static const goldDeep = Color(0xFFC98F1E);
  static const stampRed = Color(0xFFB02A2A);
  static const mint = Color(0xFF7FE0B5);
  // Text on night
  static const onNight = Color(0xFFF3EBD8);
  static const onNightMuted = Color(0xFFB9C0E8);
  static const onNightFaint = Color(0xFF8D94C9);
  static const hairlineNight = Color(0x22FFFFFF);
  static const navyGlass = Color(0xCC0B1030);
}

/// Spacing / radius / shadow tokens for the redesign.
class AppSpace {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 22, xxl = 32;
  static const double touch = 44;
  static const double pageRadius = 7; // book page outer corner
  static const double pillRadius = 999;
  static const double cardRadius = 8;
}

class AppShadows {
  /// Lifted card on night background.
  static const lift = [BoxShadow(color: Color(0xAA000000), blurRadius: 40, offset: Offset(0, 22))];
  /// Paper tile "hard" shadow (Paises flag tiles).
  static const tile = [BoxShadow(color: Color(0x331E2447), offset: Offset(0, 4))];
}

/// Selectable table surfaces. Index stored in PassportProfile.tableTheme.
class TableThemes {
  static const walnut = 0;
  static const night = 1;
  static const mat = 2;
  static const count = 3;
  static const defaultTheme = night;

  /// Order shown in the editor (night first, it is the default).
  static const order = [night, walnut, mat];

  static const names = ['Walnut desk', 'Night flight', 'Cutting mat'];

  /// Two-stop preview colours (light, deep) per theme.
  static const previews = <List<Color>>[
    [Color(0xFF6B4228), Color(0xFF2B160C)],
    [Color(0xFF2A3A8C), Color(0xFF070A1C)],
    [Color(0xFF3E9E6E), Color(0xFF1F6B47)],
  ];

  static String name(int i) => names[i.clamp(0, count - 1)];
}
