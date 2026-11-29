import 'package:bluvault/features/legal/data/legal_document.dart';
import 'package:bluvault/features/legal/data/legal_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('language: en/de as is, anything else English', () {
    expect(LegalDocument.languageFor('de'), 'de');
    expect(LegalDocument.languageFor('en'), 'en');
    expect(LegalDocument.languageFor('es'), 'en');
    expect(LegalDocument.privacy.assetPath('fr'), 'assets/legal/privacy_en.md');
  });

  test('online links point to the right language', () {
    expect(
      LegalDocument.privacy.onlineUrl('de').toString(),
      'https://neurablu.ai/de/products/bluvault/privacy/',
    );
    expect(
      LegalDocument.imprint.onlineUrl('es').toString(),
      'https://neurablu.ai/en/legalinformation/',
    );
  });

  test('all bundled texts load in their language', () async {
    final expected = {
      (LegalDocument.privacy, 'en'): 'Privacy Policy',
      (LegalDocument.privacy, 'de'): 'Datenschutzerklärung',
      (LegalDocument.imprint, 'en'): 'Legal information',
      (LegalDocument.imprint, 'de'): 'Impressum',
    };
    for (final MapEntry(key: (doc, lang), value: title) in expected.entries) {
      final blocks = parseLegalMarkdown(await doc.load(lang));
      final first = blocks.first as LegalHeading;
      expect(first.level, 1);
      expect(first.text, contains(title), reason: '$doc $lang');
      expect(blocks.length, greaterThan(10), reason: '$doc $lang');
    }
  });

  test('unsupported languages get the English text', () async {
    expect(
      await LegalDocument.imprint.load('es'),
      await LegalDocument.imprint.load('en'),
    );
  });

  test('the texts contain the key legal facts', () async {
    final imprint = await LegalDocument.imprint.load('de');
    expect(imprint, contains('B22825418'));
    expect(imprint, contains('Calle Guzmán el Bueno 10'));
    final privacy = await LegalDocument.privacy.load('en');
    expect(privacy, contains('privacy@neurablu.ai'));
    expect(privacy, contains('AEPD'));
    expect(privacy, isNot(contains('bluVault')));
  });
}
