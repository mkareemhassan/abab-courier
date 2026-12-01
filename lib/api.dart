import 'dart:convert';
import 'package:http/http.dart' as http;

/// نفس الـ endpoint بتاع الموقع ولوحة التحكم: POST /api، والتوكن بيتبعت جوه الجسم.
class Api {
  static const origin = 'https://bns-delivery.pages.dev';
  static String? token;

  static Future<Map<String, dynamic>> post(Map<String, dynamic> o) async {
    final body = {...o, if (token != null) 'token': token};
    try {
      final r = await http
          .post(Uri.parse('$origin/api'),
              headers: {'Content-Type': 'text/plain;charset=utf-8'}, body: jsonEncode(body))
          .timeout(const Duration(seconds: 20));
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (e) {
      return {'ok': false, 'err': 'net', 'dbg': e.toString()};
    }
  }

  static String statusError(dynamic e) => switch (e) {
        'locked' => 'الأوردر اتأكد ومينفعش يتلغي',
        'nocour' => 'لازم يتحدد مندوب الأول',
        'withcour' => 'الأوردر مع المندوب، هو اللي يدوس تم التسليم',
        'net' => 'في مشكلة في الاتصال، جرّب تاني',
        _ => 'مش ممكن تعمل كده دلوقتي',
      };
}
