import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/utils/byte_range.dart';

void main() {
  void expectPart(String header, int start, int end) {
    final r = ByteRange.parse(header, 1000) as PartialContent;
    expect((r.start, r.end), (start, end), reason: header);
  }

  test('parses start-end, open-ended and suffix ranges', () {
    expectPart('bytes=0-99', 0, 100);
    expectPart('bytes=900-', 900, 1000);
    expectPart('bytes=-10', 990, 1000);
    expectPart('bytes=990-5000', 990, 1000);
  });

  test('no or unusable header means the whole content', () {
    expect(ByteRange.parse(null, 1000), isA<WholeContent>());
    expect(ByteRange.parse('items=1-2', 1000), isA<WholeContent>());
    expect(ByteRange.parse('bytes=0-1,5-6', 1000), isA<WholeContent>());
  });

  test('ranges outside the content are unsatisfiable', () {
    expect(ByteRange.parse('bytes=1000-', 1000), isA<UnsatisfiableRange>());
    expect(ByteRange.parse('bytes=-0', 1000), isA<UnsatisfiableRange>());
  });
}
