import 'package:bluvault/features/legal/data/legal_markdown.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses headings, paragraphs with line breaks, bullets and rules', () {
    final blocks = parseLegalMarkdown('''
# Title

**Last updated: now**

## 1. Controller

neuraBlu AI S.L.
Málaga, Spain

- **Camera:** photos
- Files
---
### 3.1 Sub
''');
    expect(blocks[0], isA<LegalHeading>().having((h) => h.level, 'level', 1));
    expect((blocks[1] as LegalParagraph).text, '**Last updated: now**');
    expect((blocks[2] as LegalHeading).level, 2);
    expect(
      (blocks[3] as LegalParagraph).text,
      'neuraBlu AI S.L.\nMálaga, Spain',
    );
    expect((blocks[4] as LegalBullet).text, '**Camera:** photos');
    expect((blocks[5] as LegalBullet).text, 'Files');
    expect(blocks[6], isA<LegalRule>());
    expect((blocks[7] as LegalHeading).level, 3);
  });

  test('splits bold runs', () {
    expect(splitBold('a **b** c'), [('a ', false), ('b', true), (' c', false)]);
    expect(splitBold('**x**'), [('x', true)]);
    expect(splitBold('plain'), [('plain', false)]);
  });
}
