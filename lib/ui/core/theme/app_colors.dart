import 'package:material_ui/material_ui.dart';

/// Exact Neumorphic Soft UI palette from SmartSpend `app/globals.css`.
class AppColors {
  const AppColors._();

  static const Color bg = Color(0xFFE4E6EF);
  static const Color text = Color(0xFF0A1F4D);
  static const Color textMuted = Color(0xFF4A5573);
  static const Color accent = Color(0xFFA9B7E3);
  static const Color border = Color(0xFF6B7492);
  static const Color divider = Color(0xFFCFD3E1);

  static const Color success = Color(0xFF17663A);
  static const Color successBg = Color(0xFFD9EBE1);

  static const Color warning = Color(0xFF7A4B00);
  static const Color warningBg = Color(0xFFF2E5CE);

  static const Color danger = Color(0xFFA32020);
  static const Color dangerBg = Color(0xFFF2DADB);
  static const Color dangerHover = Color(0xFFEBD9DD);

  static const Color pendingBg = Color(0xFFDCE2F4);
  static const Color neutralBg = Color(0xFFD6DAE8);
  static const Color surfaceHover = Color(0xFFD8DBE8);

  static const Color shadowLight = Color(0xFFFFFFFF);
  static const Color shadowDark = Color(0xFFC3C6D4);
  static const Color pillShadowDark = Color(0x8C9BA2B8);
  static const Color pillShadowDeep = Color(0x140A1F4D);

  static const List<BoxShadow> raised = <BoxShadow>[
    BoxShadow(color: shadowLight, offset: Offset(-5, -5), blurRadius: 10),
    BoxShadow(color: shadowDark, offset: Offset(5, 5), blurRadius: 10),
  ];

  static const List<BoxShadow> raisedSm = <BoxShadow>[
    BoxShadow(color: shadowLight, offset: Offset(-3, -3), blurRadius: 6),
    BoxShadow(color: shadowDark, offset: Offset(3, 3), blurRadius: 6),
  ];

  static const List<BoxShadow> pill = <BoxShadow>[
    BoxShadow(color: Color(0xD9FFFFFF), offset: Offset(-6, -6), blurRadius: 14),
    BoxShadow(color: pillShadowDark, offset: Offset(8, 10), blurRadius: 20),
    BoxShadow(color: pillShadowDeep, offset: Offset(0, 4), blurRadius: 12),
  ];
}
