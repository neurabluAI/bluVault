import 'package:flutter/services.dart';

/// Legal texts shipped with the app (copies of the pages on neurablu.ai).
enum LegalDocument {
  /// BluVault privacy policy.
  privacy('privacy', 'products/bluvault/privacy/'),

  /// Legal information / Impressum.
  imprint('imprint', 'legalinformation/');

  const LegalDocument(this._file, this._path);

  final String _file;
  final String _path;

  /// Languages a bundled copy exists for.
  static const Set<String> languages = {'en', 'de'};

  /// Used for any other language.
  static const String fallbackLanguage = 'en';

  /// The language to show for [languageCode]: itself if available,
  /// otherwise English.
  static String languageFor(String languageCode) =>
      languages.contains(languageCode) ? languageCode : fallbackLanguage;

  /// Asset path of the bundled copy in [languageCode] (with fallback).
  String assetPath(String languageCode) =>
      'assets/legal/${_file}_${languageFor(languageCode)}.md';

  /// The online version in [languageCode] (with fallback).
  Uri onlineUrl(String languageCode) =>
      Uri.parse('https://neurablu.ai/${languageFor(languageCode)}/$_path');

  /// Loads the text in [languageCode]; falls back to English if that copy
  /// can't be loaded.
  Future<String> load(String languageCode, {AssetBundle? bundle}) async {
    final assets = bundle ?? rootBundle;
    try {
      return await assets.loadString(assetPath(languageCode));
    } on Object {
      return assets.loadString(assetPath(fallbackLanguage));
    }
  }
}
