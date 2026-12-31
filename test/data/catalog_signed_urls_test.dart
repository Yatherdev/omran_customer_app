// روابط الصور: نداء واحد لكل الصور، مش نداء لكل صورة.
//
// بيتقاس اللي على السلك: عدد الطلبات، ونص الطلب (المسارات والصلاحية)،
// والنتيجة بترجع لكل مسار، والفشل بيتصرف زي الأول.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:omran/data/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

CatalogRepository _repo(MockClient client) => CatalogRepository(
      SupabaseClient('https://example.supabase.co', 'anon', httpClient: client),
    );

http.Response _signed(List<String> paths, {String? badPath}) => http.Response(
      jsonEncode(<Map<String, dynamic>>[
        for (final p in paths)
          <String, dynamic>{
            'path': p,
            'signedURL': p == badPath
                ? null
                : '/object/sign/request-media/$p?token=t',
            'error': p == badPath ? 'not_found' : null,
          },
      ]),
      200,
      headers: <String, String>{'content-type': 'application/json'},
    );

void main() {
  test('١٢ صورة = طلب واحد، وكل رابط راجع لصورته', () async {
    final requests = <http.Request>[];
    final client = MockClient((req) async {
      requests.add(req);
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      return _signed((body['paths'] as List).cast<String>());
    });

    final paths = <String>[for (var i = 0; i < 12; i++) 'u/r/p$i.jpg'];
    final urls = await _repo(client).signedUrls('request-media', paths);

    expect(requests.length, 1, reason: 'لازم يبقى نداء واحد للصور ال١٢');
    final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
    expect(body['expiresIn'], 3600, reason: 'نفس الصلاحية زي الأول');
    expect((body['paths'] as List).length, 12);
    expect(urls.length, 12);
    for (final p in paths) {
      expect(urls[p], isNotEmpty, reason: p);
      expect(urls[p], contains(p), reason: 'الرابط بتاع صورته');
    }
  });

  test('صورة واحدة فشلت بتاخد سلسلة فاضية والباقي زي ما هو', () async {
    final client = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      return _signed((body['paths'] as List).cast<String>(), badPath: 'bad.jpg');
    });

    final urls = await _repo(client)
        .signedUrls('request-media', <String>['a.jpg', 'bad.jpg', 'b.jpg']);
    expect(urls['a.jpg'], isNotEmpty);
    expect(urls['b.jpg'], isNotEmpty);
    expect(urls['bad.jpg'], '');
  });

  test('فشل النداء كله بيرجع فاضي للكل من غير ما يرمي', () async {
    final client = MockClient((req) async => http.Response('boom', 500));
    final urls = await _repo(client)
        .signedUrls('request-media', <String>['a.jpg', 'b.jpg']);
    expect(urls, <String, String>{'a.jpg': '', 'b.jpg': ''});
  });

  test('المسار العام بيتساب زي ما هو، والفاضي بيتشال', () async {
    final requests = <http.Request>[];
    final client = MockClient((req) async {
      requests.add(req);
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      return _signed((body['paths'] as List).cast<String>());
    });

    final urls = await _repo(client).signedUrls(
      'request-media',
      <String>['https://cdn.example.com/x.jpg', '', 'a.jpg'],
    );
    expect(urls['https://cdn.example.com/x.jpg'],
        'https://cdn.example.com/x.jpg');
    expect(urls.containsKey(''), isFalse);
    expect(urls['a.jpg'], isNotEmpty);
    final body = jsonDecode(requests.single.body) as Map<String, dynamic>;
    expect((body['paths'] as List), <String>['a.jpg']);
  });
}
