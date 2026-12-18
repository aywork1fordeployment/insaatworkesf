import 'package:cupertino_ui/cupertino_ui.dart';

/// Marka rengi sitedeki blue-600 (#2563EB). Koyu modda Apple kuralına göre
/// biraz daha açık ton kullanılır.
const brandBlue = CupertinoDynamicColor.withBrightness(
  color: Color(0xFF2563EB),
  darkColor: Color(0xFF5B8CFF),
);

const appTheme = CupertinoThemeData(
  primaryColor: brandBlue,
  scaffoldBackgroundColor: CupertinoColors.systemGroupedBackground,
);
