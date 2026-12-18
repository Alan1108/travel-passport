import 'strings_book.dart';
import 'strings_common.dart';
import 'strings_globe.dart';
import 'strings_onb.dart';
import 'strings_share.dart';
import 'strings_stamp.dart';

/// All strings merged. Each area file exports `esX` / `enX` const maps.
final Map<String, String> esStrings = {
  ...esCommon,
  ...esBook,
  ...esGlobe,
  ...esStamp,
  ...esOnb,
  ...esShare,
};

final Map<String, String> enStrings = {
  ...enCommon,
  ...enBook,
  ...enGlobe,
  ...enStamp,
  ...enOnb,
  ...enShare,
};
