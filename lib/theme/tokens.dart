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
}
