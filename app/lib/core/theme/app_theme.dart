import 'package:flutter/material.dart';

abstract final class Gap {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
}

abstract final class Radii {
  static const card = 20.0;
  static const tile = 14.0;
  static const pill = 999.0;
}

abstract final class AppTheme {
  static const _seed = Color(0xFF5B4BDB);

  static ThemeData light() => _build(Brightness.light, StatusColors.light);

  static ThemeData dark() => _build(Brightness.dark, StatusColors.dark);

  static ThemeData _build(Brightness brightness, StatusColors status) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        scrolledUnderElevation: 0, // no tint when a list scrolls under it
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      extensions: [
        status.copyWith(offline: scheme.outline, failed: scheme.error),
      ],
    );
  }
}

// Session state colors (the scheme has no green)
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  static const light = StatusColors(
    online: Color(0xFF1E8E3E),
    busy: Color(0xFFB06000),
    offline: Colors.grey,
    failed: Colors.red,
  );
  static const dark = StatusColors(
    online: Color(0xFF81C995),
    busy: Color(0xFFFDD663),
    offline: Colors.grey,
    failed: Colors.red,
  );

  final Color online;
  final Color busy;
  final Color offline;
  final Color failed;

  const StatusColors({
    required this.online,
    required this.busy,
    required this.offline,
    required this.failed,
  });

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>() ?? light;

  @override
  StatusColors copyWith({
    Color? online,
    Color? busy,
    Color? offline,
    Color? failed,
  }) => StatusColors(
    online: online ?? this.online,
    busy: busy ?? this.busy,
    offline: offline ?? this.offline,
    failed: failed ?? this.failed,
  );

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(
          online: Color.lerp(online, other.online, t) ?? online,
          busy: Color.lerp(busy, other.busy, t) ?? busy,
          offline: Color.lerp(offline, other.offline, t) ?? offline,
          failed: Color.lerp(failed, other.failed, t) ?? failed,
        );
}
