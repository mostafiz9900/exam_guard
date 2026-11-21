import 'package:easy_localization/easy_localization.dart' as easy;
import 'package:material_ui/material_ui.dart';

/// Translations and locale switching. Wraps `easy_localization` so features
/// never import it.
class AppLocalization extends StatelessWidget {
  const AppLocalization({super.key, required this.child});

  static const Locale english = Locale('en');
  static const Locale bangla = Locale('bn');
  static const Locale arabic = Locale('ar');
  static const List<Locale> supportedLocales = [english, bangla, arabic];

  final Widget child;

  /// Loads the saved locale. Call once before `runApp`.
  static Future<void> init() => easy.EasyLocalization.ensureInitialized();

  @override
  Widget build(BuildContext context) {
    return easy.EasyLocalization(
      supportedLocales: supportedLocales,
      path: 'assets/translations',
      fallbackLocale: english,
      child: child,
    );
  }
}

extension AppTranslateExtension on String {
  /// The translation for this key in the current locale. Placeholders are
  /// written `{name}` in the JSON files and filled from [args].
  String tr({Map<String, String>? args}) => easy.tr(this, namedArgs: args);
}

extension AppLocaleContext on BuildContext {
  Locale get appLocale =>
      easy.BuildContextEasyLocalizationExtension(this).locale;

  List<Locale> get appSupportedLocales =>
      easy.BuildContextEasyLocalizationExtension(this).supportedLocales;

  /// easy_localization's own translation delegate plus the Material /
  /// Cupertino / Widgets delegates from `material_ui`.
  ///
  /// easy_localization 3.0.8 still bundles `flutter_localizations`, whose
  /// delegates register the legacy `flutter/material` [MaterialLocalizations]
  /// type. Since Flutter 3.50 our widgets come from `material_ui` and look up
  /// *its* type, so with the bundled delegates every AppBar / TextField / Chip
  /// throws "No MaterialLocalizations found" in Bangla and Arabic. We keep only
  /// easy_localization's first delegate (its translations) and swap the rest.
  List<LocalizationsDelegate<dynamic>> get appLocalizationDelegates => [
        easy.BuildContextEasyLocalizationExtension(this)
            .localizationDelegates
            .first,
        ...GlobalMaterialLocalizations.delegates,
      ];

  Future<void> setAppLocale(Locale locale) =>
      easy.BuildContextEasyLocalizationExtension(this).setLocale(locale);
}
