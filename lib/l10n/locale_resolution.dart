import 'dart:ui';

/// Language used when none of the device's languages is supported.
const Locale fallbackLocale = Locale('en');

/// Picks the app language: the first of the device's [preferred] languages
/// that the app supports (by language code), otherwise English.
///
/// Flutter's default would fall back to the *first* supported locale, which
/// is German because the generated list is sorted alphabetically.
Locale resolveAppLocale(List<Locale>? preferred, Iterable<Locale> supported) {
  for (final locale in preferred ?? const <Locale>[]) {
    for (final candidate in supported) {
      if (candidate.languageCode == locale.languageCode) return candidate;
    }
  }
  return supported.firstWhere(
    (l) => l.languageCode == fallbackLocale.languageCode,
    orElse: () => fallbackLocale,
  );
}
