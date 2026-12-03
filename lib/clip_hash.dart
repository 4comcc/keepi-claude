import 'dart:convert';

import 'package:crypto/crypto.dart';

/// بصمة نص الحافظة: نخزّنها بدل النص نفسه كي لا يبقى نص منسوخ
/// (كلمة مرور أو رمز مثلاً) محفوظاً على الجهاز.
String clipHash(String text) => sha256.convert(utf8.encode(text)).toString();
