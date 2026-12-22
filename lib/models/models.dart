import 'dart:convert';

import 'avatar.dart';

/// One visit to a place. Rendered as a stamp on a passport page.
class Trip {
  final String id;
  /// ISO 3166-1 alpha-2 code ("MX"), or null for a free-text-only place.
  final String? countryCode;
  /// Display name: country name or free-text place ("Kyoto").
  final String place;
  /// Optional city/region line shown under the place.
  final String? city;
  final DateTime date;
  final int rating; // 0..5, 0 = unrated
  final List<String> tags;
  final String? note;
  /// Absolute paths of photos copied into the app documents dir.
  final List<String> photoPaths;
  /// Stamp look: 0..5 (shape/ink variant), rotation in radians.
  final int stampStyle;
  final double stampRotation;
  /// Draw the country flag as the stamp (needs countryCode).
  final bool flagStamp;
  /// Ink colour: 0 red, 1 navy, 2 green, 3 purple (AppColors.inkRed/ink/
  /// inkGreen/inkPurple). null = derive from the id hash (legacy look).
  final int? inkIndex;

  const Trip({
    required this.id,
    this.countryCode,
    required this.place,
    this.city,
    required this.date,
    this.rating = 0,
    this.tags = const [],
    this.note,
    this.photoPaths = const [],
    this.stampStyle = 0,
    this.stampRotation = 0,
    this.flagStamp = false,
    this.inkIndex,
  });

  Trip copyWith({
    String? countryCode,
    String? place,
    String? city,
    DateTime? date,
    int? rating,
    List<String>? tags,
    String? note,
    List<String>? photoPaths,
    int? stampStyle,
    double? stampRotation,
    bool? flagStamp,
    int? inkIndex,
    bool clearInk = false,
  }) =>
      Trip(
        id: id,
        countryCode: countryCode ?? this.countryCode,
        place: place ?? this.place,
        city: city ?? this.city,
        date: date ?? this.date,
        rating: rating ?? this.rating,
        tags: tags ?? this.tags,
        note: note ?? this.note,
        photoPaths: photoPaths ?? this.photoPaths,
        stampStyle: stampStyle ?? this.stampStyle,
        stampRotation: stampRotation ?? this.stampRotation,
        flagStamp: flagStamp ?? this.flagStamp,
        inkIndex: clearInk ? null : (inkIndex ?? this.inkIndex),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'countryCode': countryCode,
        'place': place,
        'city': city,
        'date': date.toIso8601String(),
        'rating': rating,
        'tags': tags,
        'note': note,
        'photoPaths': photoPaths,
        'stampStyle': stampStyle,
        'stampRotation': stampRotation,
        'flagStamp': flagStamp,
        'inkIndex': inkIndex,
      };

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
        id: j['id'] as String,
        countryCode: j['countryCode'] as String?,
        place: j['place'] as String,
        city: j['city'] as String?,
        date: DateTime.parse(j['date'] as String),
        rating: (j['rating'] ?? 0) as int,
        tags: List<String>.from(j['tags'] ?? const []),
        note: j['note'] as String?,
        photoPaths: List<String>.from(j['photoPaths'] ?? const []),
        stampStyle: (j['stampStyle'] ?? 0) as int,
        stampRotation: ((j['stampRotation'] ?? 0) as num).toDouble(),
        flagStamp: (j['flagStamp'] ?? false) as bool,
        inkIndex: j['inkIndex'] is num
            ? (j['inkIndex'] as num).toInt().clamp(0, 3)
            : null,
      );
}

/// Editable passport cover / owner details.
class PassportProfile {
  final String ownerName;
  final String title; // e.g. "TRAVEL PASSPORT"
  final String subtitle; // small label top-left, e.g. "WORLD EXPLORER"
  final int year;
  /// Index into CoverPalette.covers.
  final int coverColor;

  /// Table surface: 0 walnut desk, 1 night flight (default), 2 cutting mat.
  final int tableTheme;

  /// Onboarding finished (false on first launch).
  final bool onboarded;

  /// Where the holder is from. Pin on the globe + holder page.
  final String? homeCity; // e.g. "Guadalajara"
  final String? homeCountryCode; // alpha-2
  final double? homeLat;
  final double? homeLon;

  /// Illustrated passport-photo avatar (null until the holder makes one).
  final AvatarConfig? avatar;

  /// UI language: 'auto' (follow device), 'es' or 'en'.
  final String language;

  /// Holder-page photo: 0 = avatar, 1 = globe with the origin pin.
  final int photoMode;

  bool get hasHome => homeCity != null && homeLat != null && homeLon != null;

  const PassportProfile({
    this.ownerName = 'YOUR NAME',
    this.title = 'TRAVEL\nPASSPORT',
    this.subtitle = 'WORLD EXPLORER',
    required this.year,
    this.coverColor = 0,
    this.tableTheme = 1,
    this.onboarded = false,
    this.homeCity,
    this.homeCountryCode,
    this.homeLat,
    this.homeLon,
    this.avatar,
    this.language = 'auto',
    this.photoMode = 0,
  });

  PassportProfile copyWith({
    String? ownerName,
    String? title,
    String? subtitle,
    int? year,
    int? coverColor,
    int? tableTheme,
    bool? onboarded,
    String? homeCity,
    String? homeCountryCode,
    double? homeLat,
    double? homeLon,
    bool clearHome = false,
    AvatarConfig? avatar,
    bool clearAvatar = false,
    String? language,
    int? photoMode,
  }) =>
      PassportProfile(
        ownerName: ownerName ?? this.ownerName,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        year: year ?? this.year,
        coverColor: coverColor ?? this.coverColor,
        tableTheme: tableTheme ?? this.tableTheme,
        onboarded: onboarded ?? this.onboarded,
        homeCity: clearHome ? null : (homeCity ?? this.homeCity),
        homeCountryCode:
            clearHome ? null : (homeCountryCode ?? this.homeCountryCode),
        homeLat: clearHome ? null : (homeLat ?? this.homeLat),
        homeLon: clearHome ? null : (homeLon ?? this.homeLon),
        avatar: clearAvatar ? null : (avatar ?? this.avatar),
        language: language ?? this.language,
        photoMode: photoMode ?? this.photoMode,
      );

  Map<String, dynamic> toJson() => {
        'ownerName': ownerName,
        'title': title,
        'subtitle': subtitle,
        'year': year,
        'coverColor': coverColor,
        'tableTheme': tableTheme,
        'onboarded': onboarded,
        'homeCity': homeCity,
        'homeCountryCode': homeCountryCode,
        'homeLat': homeLat,
        'homeLon': homeLon,
        'avatar': avatar?.toJson(),
        'language': language,
        'photoMode': photoMode,
      };

  factory PassportProfile.fromJson(Map<String, dynamic> j) => PassportProfile(
        ownerName: j['ownerName'] ?? 'YOUR NAME',
        title: j['title'] ?? 'TRAVEL\nPASSPORT',
        subtitle: j['subtitle'] ?? 'WORLD EXPLORER',
        year: j['year'] ?? DateTime.now().year,
        coverColor: j['coverColor'] ?? 0,
        tableTheme: ((j['tableTheme'] ?? 1) as int).clamp(0, 2),
        // Existing installs (profile saved before onboarding existed) skip it.
        onboarded: j['onboarded'] ?? true,
        homeCity: j['homeCity'] as String?,
        homeCountryCode: j['homeCountryCode'] as String?,
        homeLat: (j['homeLat'] as num?)?.toDouble(),
        homeLon: (j['homeLon'] as num?)?.toDouble(),
        avatar: j['avatar'] is Map
            ? AvatarConfig.fromJson(Map<String, dynamic>.from(j['avatar'] as Map))
            : null,
        photoMode: ((j['photoMode'] ?? 0) as int).clamp(0, 1),
        language: (j['language'] is String &&
                const ['auto', 'es', 'en'].contains(j['language']))
            ? j['language'] as String
            : 'auto',
      );

  String encode() => jsonEncode(toJson());
}

/// A country from the bundled list (assets/data/countries.json).
class Country {
  final String code; // alpha-2
  /// English name: what a trip stores in [Trip.place].
  final String nameEn;
  /// Spanish name (CLDR), null if unknown.
  final String? nameEs;
  final String flag; // emoji
  /// Africa, Asia, Europe, North America, South America, Oceania, Antarctica.
  final String? continent;
  const Country(this.code, this.nameEn, this.flag, [this.continent, this.nameEs]);

  /// Language used by [name] ('en' or 'es'); set by the l10n root.
  static String displayLanguage = 'en';

  /// Name in the app's current language.
  String get name => displayLanguage == 'es' ? (nameEs ?? nameEn) : nameEn;
}
