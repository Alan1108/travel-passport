import 'dart:math';
import 'dart:ui' show Color;

/// Option catalogue for the passport-photo avatar. Every list index is what
/// gets stored in [AvatarConfig], so only ever append to these lists.
class AvatarOptions {
  static const skinNames = [
    'Porcelain', 'Fair', 'Sand', 'Tan', 'Caramel', 'Brown', 'Deep brown', 'Ebony'
  ];
  static const skins = <Color>[
    Color(0xFFF6DCC8),
    Color(0xFFEEC6A2),
    Color(0xFFE2AB80),
    Color(0xFFC98C5C),
    Color(0xFFA8683E),
    Color(0xFF86492C),
    Color(0xFF633523),
    Color(0xFF47281C),
  ];

  static const faceNames = ['Oval', 'Round', 'Square', 'Long'];

  static const hairNames = [
    'Bald', 'Buzz', 'Short', 'Side part', 'Wavy', 'Long', 'Curly', 'Afro',
    'Bun', 'Ponytail', 'Braids'
  ];

  static const hairColorNames = [
    'Black', 'Brown', 'Ginger', 'Blonde', 'Grey', 'White', 'Pink', 'Teal'
  ];
  static const hairColors = <Color>[
    Color(0xFF211A1C),
    Color(0xFF5E3D25),
    Color(0xFFB4502B),
    Color(0xFFDDB45E),
    Color(0xFF9C9CA0),
    Color(0xFFE9E5DC),
    Color(0xFFE5779F),
    Color(0xFF2E9E98),
  ];

  static const eyeNames = ['Dots', 'Round', 'Almond', 'Sleepy', 'Happy'];
  static const browNames = ['Straight', 'Arched', 'Thick', 'Stern'];
  static const noseNames = ['Button', 'Round', 'Long'];
  static const mouthNames = ['Smile', 'Grin', 'Calm', 'Smirk', 'Oh'];
  static const facialHairNames = [
    'None', 'Stubble', 'Moustache', 'Beard', 'Goatee'
  ];
  static const glassesNames = ['None', 'Round', 'Square', 'Sunglasses'];
  static const headwearNames = ['None', 'Cap', 'Beanie', 'Sun hat', 'Headband'];
  static const clothingNames = [
    'T-shirt', 'Collar shirt', 'Hoodie', 'Jacket', 'Turtleneck'
  ];
  static const clothingColorNames = [
    'Coral', 'Mustard', 'Indigo', 'Forest', 'Cream', 'Black', 'Sky', 'Plum'
  ];
  static const clothingColors = <Color>[
    Color(0xFFE9604E),
    Color(0xFFEDB234),
    Color(0xFF2E3A9A),
    Color(0xFF2F6B50),
    Color(0xFFEFE5CC),
    Color(0xFF2B2A30),
    Color(0xFF6FA6D8),
    Color(0xFF7B3F6E),
  ];
  static const accessoryNames = [
    'None', 'Earrings', 'Freckles', 'Beauty mark', 'Scarf'
  ];
  static const backgroundNames = [
    'Pale blue', 'Grey', 'Cream', 'Light green',
    // Added with the Round 7 redesign (onboarding palette).
    'Indigo', 'Mint', 'Mustard', 'Coral', 'Ink', 'Mist'
  ];
  static const backgrounds = <Color>[
    Color(0xFFC6DAEA),
    Color(0xFFD3D3CE),
    Color(0xFFEDE3C8),
    Color(0xFFCCE2C6),
    Color(0xFF4B55D6),
    Color(0xFF7FE0B5),
    Color(0xFFE8B64A),
    Color(0xFFEE6B64),
    Color(0xFF1E2447),
    Color(0xFFC9CDE0),
  ];
}

/// Immutable description of a passport-photo character.
class AvatarConfig {
  final int skin;
  final int face;
  final int hair;
  final int hairColor;
  final int eyes;
  final int brows;
  final int nose;
  final int mouth;
  final int facialHair;
  final int glasses;
  final int headwear;
  final int clothing;
  final int clothingColor;
  final int accessory;
  final int background;

  const AvatarConfig({
    this.skin = 2,
    this.face = 0,
    this.hair = 2,
    this.hairColor = 1,
    this.eyes = 0,
    this.brows = 0,
    this.nose = 0,
    this.mouth = 0,
    this.facialHair = 0,
    this.glasses = 0,
    this.headwear = 0,
    this.clothing = 0,
    this.clothingColor = 2,
    this.accessory = 0,
    this.background = 0,
  });

  static int _len(Iterable<Object> l) => l.length;
  static final counts = <String, int>{
    'skin': _len(AvatarOptions.skins),
    'face': _len(AvatarOptions.faceNames),
    'hair': _len(AvatarOptions.hairNames),
    'hairColor': _len(AvatarOptions.hairColors),
    'eyes': _len(AvatarOptions.eyeNames),
    'brows': _len(AvatarOptions.browNames),
    'nose': _len(AvatarOptions.noseNames),
    'mouth': _len(AvatarOptions.mouthNames),
    'facialHair': _len(AvatarOptions.facialHairNames),
    'glasses': _len(AvatarOptions.glassesNames),
    'headwear': _len(AvatarOptions.headwearNames),
    'clothing': _len(AvatarOptions.clothingNames),
    'clothingColor': _len(AvatarOptions.clothingColors),
    'accessory': _len(AvatarOptions.accessoryNames),
    'background': _len(AvatarOptions.backgrounds),
  };

  /// A pleasant random character. Rare options (hats, glasses, beards) are
  /// weighted so most results look like ordinary passport photos.
  factory AvatarConfig.random([Random? rnd]) {
    final r = rnd ?? Random();
    int any(String k) => r.nextInt(counts[k]!);
    int weighted(String k, double pNone) =>
        r.nextDouble() < pNone ? 0 : 1 + r.nextInt(counts[k]! - 1);
    // Natural hair colours far more likely than the fun ones.
    final hc = r.nextDouble() < 0.82 ? r.nextInt(6) : 6 + r.nextInt(2);
    return AvatarConfig(
      skin: any('skin'),
      face: any('face'),
      hair: r.nextDouble() < 0.05 ? 0 : 1 + r.nextInt(counts['hair']! - 1),
      hairColor: hc,
      eyes: any('eyes'),
      brows: any('brows'),
      nose: any('nose'),
      mouth: any('mouth'),
      facialHair: weighted('facialHair', 0.65),
      glasses: weighted('glasses', 0.68),
      headwear: weighted('headwear', 0.72),
      clothing: any('clothing'),
      clothingColor: any('clothingColor'),
      accessory: weighted('accessory', 0.55),
      background: any('background'),
    );
  }

  AvatarConfig copyWith({
    int? skin,
    int? face,
    int? hair,
    int? hairColor,
    int? eyes,
    int? brows,
    int? nose,
    int? mouth,
    int? facialHair,
    int? glasses,
    int? headwear,
    int? clothing,
    int? clothingColor,
    int? accessory,
    int? background,
  }) =>
      AvatarConfig(
        skin: skin ?? this.skin,
        face: face ?? this.face,
        hair: hair ?? this.hair,
        hairColor: hairColor ?? this.hairColor,
        eyes: eyes ?? this.eyes,
        brows: brows ?? this.brows,
        nose: nose ?? this.nose,
        mouth: mouth ?? this.mouth,
        facialHair: facialHair ?? this.facialHair,
        glasses: glasses ?? this.glasses,
        headwear: headwear ?? this.headwear,
        clothing: clothing ?? this.clothing,
        clothingColor: clothingColor ?? this.clothingColor,
        accessory: accessory ?? this.accessory,
        background: background ?? this.background,
      );

  Map<String, dynamic> toJson() => {
        'skin': skin,
        'face': face,
        'hair': hair,
        'hairColor': hairColor,
        'eyes': eyes,
        'brows': brows,
        'nose': nose,
        'mouth': mouth,
        'facialHair': facialHair,
        'glasses': glasses,
        'headwear': headwear,
        'clothing': clothing,
        'clothingColor': clothingColor,
        'accessory': accessory,
        'background': background,
      };

  /// Tolerant: missing, mistyped or out-of-range keys fall back to defaults.
  factory AvatarConfig.fromJson(Map<String, dynamic> j) {
    const d = AvatarConfig();
    int v(String k, int def) {
      final raw = j[k];
      if (raw is! num) return def;
      return raw.toInt().clamp(0, counts[k]! - 1);
    }

    return AvatarConfig(
      skin: v('skin', d.skin),
      face: v('face', d.face),
      hair: v('hair', d.hair),
      hairColor: v('hairColor', d.hairColor),
      eyes: v('eyes', d.eyes),
      brows: v('brows', d.brows),
      nose: v('nose', d.nose),
      mouth: v('mouth', d.mouth),
      facialHair: v('facialHair', d.facialHair),
      glasses: v('glasses', d.glasses),
      headwear: v('headwear', d.headwear),
      clothing: v('clothing', d.clothing),
      clothingColor: v('clothingColor', d.clothingColor),
      accessory: v('accessory', d.accessory),
      background: v('background', d.background),
    );
  }

  List<int> get _all => [
        skin, face, hair, hairColor, eyes, brows, nose, mouth, facialHair,
        glasses, headwear, clothing, clothingColor, accessory, background
      ];

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! AvatarConfig) return false;
    final a = _all, b = other._all;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);
}
