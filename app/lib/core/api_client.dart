import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// 서버 공통 실패 응답 `{ok:false, error:{code, message, details?}}` 와
/// 앱 쪽 실패(NETWORK_ERROR: 연결 실패·시간 초과, BAD_RESPONSE: 공통 형식이 아닌 응답)를 하나로 다룬다.
class ApiException implements Exception {
  ApiException(this.code, this.message, {this.status = 0, this.details});

  final String code;
  final String message;
  final int status;
  final Map<String, dynamic>? details;

  @override
  String toString() => message;
}

/// 서버 API 호출. 성공하면 응답의 `data` 만 돌려주고, 실패하면 [ApiException] 을 던진다.
class ApiClient {
  ApiClient({String? baseUrl, http.Client? httpClient})
      : baseUrl = baseUrl ?? apiBaseUrl,
        _http = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _http;

  /// 로그인 후 설정하는 JWT. 있으면 `Authorization: Bearer` 로 보낸다.
  String? token;

  /// 401(토큰 없음·만료) 응답을 받았을 때 호출 (로그아웃 → 로그인 화면)
  void Function()? onUnauthorized;

  static const _timeout = Duration(seconds: 10);

  Future<dynamic> get(String path, {Map<String, Object?>? query}) => _send('GET', path, query: query);

  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path, {Map<String, Object?>? query, Object? body}) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null) {
      uri = uri.replace(queryParameters: {
        for (final e in query.entries)
          if (e.value != null) e.key: '${e.value}',
      });
    }
    final req = http.Request(method, uri)..headers['Accept'] = 'application/json';
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      req.headers['Content-Type'] = 'application/json; charset=utf-8';
      req.body = jsonEncode(body);
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await _http.send(req).timeout(_timeout));
    } catch (_) {
      throw ApiException('NETWORK_ERROR', '서버에 연결할 수 없습니다');
    }

    Object? json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      json = null;
    }
    if (json is! Map<String, dynamic> || json['ok'] is! bool) {
      throw ApiException('BAD_RESPONSE', '서버 응답을 해석할 수 없습니다', status: res.statusCode);
    }
    if (json['ok'] == true) return json['data'];

    final error = json['error'] is Map<String, dynamic> ? json['error'] as Map<String, dynamic> : const {};
    // 토큰을 보냈는데 401 = 만료·무효 토큰. (토큰 없이 받은 401 은 로그인 실패라 해당 없음)
    if (res.statusCode == 401 && req.headers.containsKey('Authorization')) onUnauthorized?.call();
    throw ApiException(
      error['code'] as String? ?? 'UNKNOWN',
      error['message'] as String? ?? '알 수 없는 오류가 발생했습니다',
      status: res.statusCode,
      details: error['details'] as Map<String, dynamic>?,
    );
  }
}

/// 앱 전체에서 쓰는 하나의 클라이언트
final api = ApiClient();
