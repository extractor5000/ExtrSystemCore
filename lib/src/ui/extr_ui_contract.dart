/// Release-line contract shared by the Shell, modules and FlutterTestTool.
///
/// v1.50.0 is the current UI baseline. The value changes to [v2] only when
/// the v2.0.0 UI migration begins; it is deliberately not inferred from a
/// package version so every consumer changes in the same migration.
abstract final class ExtrUiContract {
  static const coreVersion = 'Pre v1.50.0';
  static const v150 = 'extrsystem.ui.v150';
  static const v2 = 'extrsystem.ui.v2';
  static const compatible = 'extrsystem.ui.compatible';
  static const current = v150;

  static const modules = <String>{
    'calc',
    'calendar',
    'qretc',
    'infonet',
    'subvaults',
    'notepad',
    'clipboard',
    'feedback',
  };

  static bool isKnown(String? value) =>
      value == v150 || value == v2 || value == compatible;
}
