import 'package:flutter_test/flutter_test.dart';
import 'package:quick_keep/models.dart';

void main() {
  test('فحص روابط الويب والفيديو في نافذة تعديل الرابط', () {
    expect(Item.isWebUrl('https://iskansa.com'), isTrue);
    expect(Item.isWebUrl('iskansa.com'), isFalse);
    expect(Item.isWebUrl('نص عادي'), isFalse);
    expect(Item.isWebUrl('https://a.com وكلام'), isFalse);
    expect(Item.isVideoUrl('https://youtu.be/abc123'), isTrue);
    expect(Item.isVideoUrl('https://iskansa.com'), isFalse);
  });
}
