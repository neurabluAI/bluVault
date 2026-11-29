/// One block of a legal text.
sealed class LegalBlock {
  const LegalBlock();
}

/// `#`, `##` or `###` heading.
final class LegalHeading extends LegalBlock {
  /// Creates the heading.
  const LegalHeading(this.level, this.text);

  /// 1–3.
  final int level;

  /// Heading text (may contain **bold**).
  final String text;
}

/// A paragraph; line breaks inside it are kept (addresses).
final class LegalParagraph extends LegalBlock {
  /// Creates the paragraph.
  const LegalParagraph(this.text);

  /// Text (may contain **bold** and line breaks).
  final String text;
}

/// A `-` list item.
final class LegalBullet extends LegalBlock {
  /// Creates the item.
  const LegalBullet(this.text);

  /// Text (may contain **bold**).
  final String text;
}

/// `---` divider.
final class LegalRule extends LegalBlock {
  /// Creates the divider.
  const LegalRule();
}

/// Parses the small Markdown subset used by the legal texts.
List<LegalBlock> parseLegalMarkdown(String source) {
  final blocks = <LegalBlock>[];
  final paragraph = <String>[];
  void flush() {
    if (paragraph.isNotEmpty) {
      blocks.add(LegalParagraph(paragraph.join('\n')));
      paragraph.clear();
    }
  }

  for (final raw in source.split('\n')) {
    final line = raw.trimRight();
    final heading = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(line);
    if (line.trim().isEmpty) {
      flush();
    } else if (heading != null) {
      flush();
      blocks.add(LegalHeading(heading.group(1)!.length, heading.group(2)!));
    } else if (line.trim() == '---') {
      flush();
      blocks.add(const LegalRule());
    } else if (line.startsWith('- ')) {
      flush();
      blocks.add(LegalBullet(line.substring(2).trim()));
    } else {
      paragraph.add(line.trim());
    }
  }
  flush();
  return blocks;
}

/// Splits [text] into (segment, isBold) runs at `**` markers.
List<(String, bool)> splitBold(String text) {
  final parts = text.split('**');
  return [
    for (var i = 0; i < parts.length; i++)
      if (parts[i].isNotEmpty) (parts[i], i.isOdd),
  ];
}
