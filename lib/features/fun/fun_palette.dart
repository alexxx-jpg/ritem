import 'package:material_ui/material_ui.dart';

/// Barve scene in oprave za slog »Fun« (spec §5.4). Drugje se barve jemljejo
/// iz `RitemColors`.
abstract final class FunPalette {
  static const Color skyMorning = Color(0xFF3A3166);
  static const Color skyDay = Color(0xFF34407A);
  static const Color skyEvening = Color(0xFF2B2650);
  static const Color skyNight = Color(0xFF211D38);

  static const Color hills = Color(0xFF3E3670);
  static const Color snow = Color(0xFFEDE8F5);

  static const Color kozolecLight = Color(0xFF7C6FA8);
  static const Color kozolecDark = Color(0xFF5C5190);

  static const Color turquoise = Color(0xFF45B5AA);
  static const Color mustard = Color(0xFFF2B84B);

  /// Namerno stalne barve scene: scena je temna v obeh temah, zato ne
  /// sledijo `RitemColors` (koralna lučka, soba, okvirji).
  static const Color coral = Color(0xFFE58F7B);

  static const Color roomFloor = Color(0xFF2E2747);
  static const Color roomWallCalm = Color(0xFF2F2A55);
  static const Color lavenderLight = Color(0xFFC9C0E6);
  static const Color lightsWire = Color(0xFF6F6890);

  /// Podlaga ploščice dneva v tedenskem traku: rgba(30,27,46,.45).
  static const Color tileBacking = Color(0x73 << 24 | 0x1E1B2E);

  /// Besedilo na zapolnjeni (današnji) ploščici. Namerno stalno: ploščica
  /// leži na temni sceni v obeh temah.
  static const Color tileInk = Color(0xFF1E1B2E);
}
