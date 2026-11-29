import 'package:bluvault/l10n/generated/app_localizations.dart';
import 'package:bluvault/l10n/locale_resolution.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const supported = AppLocalizations.supportedLocales;
  Locale r(List<Locale>? preferred) => resolveAppLocale(preferred, supported);

  test('supported languages are used, region ignored', () {
    expect(r(const [Locale('de', 'AT')]).languageCode, 'de');
    expect(r(const [Locale('en', 'US')]).languageCode, 'en');
  });

  test('the first supported language in the device list wins', () {
    expect(r(const [Locale('es'), Locale('de')]).languageCode, 'de');
    expect(
      r(const [Locale('fr'), Locale('en'), Locale('de')]).languageCode,
      'en',
    );
  });

  test('unsupported or missing languages fall back to English, not German', () {
    expect(supported.first.languageCode, 'de'); // why the fallback is needed
    expect(r(const [Locale('es')]).languageCode, 'en');
    expect(r(const [Locale('fr'), Locale('it')]).languageCode, 'en');
    expect(r(null).languageCode, 'en');
    expect(r(const []).languageCode, 'en');
  });
}
