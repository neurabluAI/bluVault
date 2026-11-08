import 'package:flutter_test/flutter_test.dart';
import 'package:mobilevault/features/vault/data/picker_service.dart';

void main() {
  const roots = ['/data/app/cache', '/data/app/tmp/'];

  test('files inside the app folders are temporary copies', () {
    expect(isInsideAny('/data/app/cache/image_picker/1.jpg', roots), isTrue);
    expect(isInsideAny('/data/app/tmp/x.pdf', roots), isTrue);
  });

  test('files elsewhere are never treated as temporary', () {
    expect(isInsideAny('/storage/emulated/0/DCIM/1.jpg', roots), isFalse);
    expect(isInsideAny('/data/app/cachedir/x', roots), isFalse);
    expect(isInsideAny('/data/app/cache/../../etc/x', roots), isFalse);
  });
}
