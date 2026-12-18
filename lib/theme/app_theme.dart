import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';
import 'type.dart';

/// MaterialApp theme: dark navy scaffold, no stock purple Material look.
/// `MaterialApp(theme: AppTheme.dark)`.
class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.coral,
      onPrimary: AppColors.night,
      secondary: AppColors.gold,
      onSecondary: AppColors.night,
      tertiary: AppColors.indigo,
      surface: AppColors.night,
      onSurface: AppColors.onNight,
      surfaceContainerHighest: AppColors.nightMid,
      error: AppColors.stampRed,
      outline: AppColors.hairlineNight,
    );
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.night,
      canvasColor: AppColors.night,
      // No Material ripple: quiet press highlight fits paper/night look.
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: AppColors.onNight.withValues(alpha: 0.06),
      hoverColor: Colors.transparent,
      dividerColor: AppColors.hairlineNight,
      visualDensity: VisualDensity.standard,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.onNight,
        displayColor: AppColors.onNight,
        fontFamily: AppType.body(14).fontFamily,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: _FadeThroughBuilder(),
        TargetPlatform.iOS: _FadeThroughBuilder(),
        TargetPlatform.macOS: _FadeThroughBuilder(),
      }),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.paperCream,
        contentTextStyle: AppType.body(14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paperCream,
        titleTextStyle: AppType.display(22, spacing: 1),
        contentTextStyle: AppType.body(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.paperCream,
        modalBackgroundColor: AppColors.paperCream,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(14))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        hintStyle: AppType.body(16, color: AppColors.mutedInk),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.ink, width: 1.5)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.ink, width: 1.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.indigo, width: 2)),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.coral,
        selectionColor: Color(0x554B55D6),
        selectionHandleColor: AppColors.coral,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
            color: AppColors.night, borderRadius: BorderRadius.circular(6)),
        textStyle: AppType.mono(10, color: AppColors.onNight),
      ),
    );
  }
}

/// Short fade + 12px rise; keeps the night backdrop steady between routes.
class _FadeThroughBuilder extends PageTransitionsBuilder {
  const _FadeThroughBuilder();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.02), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  }
}
