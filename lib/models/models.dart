import 'dart:convert';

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

  const PassportProfile({
    this.ownerName = 'YOUR NAME',
    this.title = 'TRAVEL\nPASSPORT',
    this.subtitle = 'WORLD EXPLORER',
    required this.year,
    this.coverColor = 0,
  });

  PassportProfile copyWith({
    String? ownerName,
    String? title,
    String? subtitle,
    int? year,
    int? coverColor,
  }) =>
      PassportProfile(
        ownerName: ownerName ?? this.ownerName,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        year: year ?? this.year,
        coverColor: coverColor ?? this.coverColor,
      );

  Map<String, dynamic> toJson() => {
        'ownerName': ownerName,
        'title': title,
        'subtitle': subtitle,
        'year': year,
        'coverColor': coverColor,
      };

  factory PassportProfile.fromJson(Map<String, dynamic> j) => PassportProfile(
        ownerName: j['ownerName'] ?? 'YOUR NAME',
        title: j['title'] ?? 'TRAVEL\nPASSPORT',
        subtitle: j['subtitle'] ?? 'WORLD EXPLORER',
        year: j['year'] ?? DateTime.now().year,
        coverColor: j['coverColor'] ?? 0,
      );

  String encode() => jsonEncode(toJson());
}

/// A country from the bundled list (assets/data/countries.json).
class Country {
  final String code; // alpha-2
  final String name;
  final String flag; // emoji
  const Country(this.code, this.name, this.flag);
}
