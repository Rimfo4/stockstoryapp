import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stockstoryapp/core/api_client.dart';

http.Response jsonRes(Object body, int status) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  test('성공 응답 {ok:true,data} 는 data 만 돌려준다 (한글 UTF-8 포함)', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async => jsonRes({'ok': true, 'data': {'nickname': '투자왕'}}, 200)),
    );
    final data = await api.get('/me');
    expect(data, {'nickname': '투자왕'});
  });

  test('실패 응답은 ApiException(code, message, status, details) 로 바뀐다', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async => jsonRes({
            'ok': false,
            'error': {'code': 'NOT_ENOUGH_CASH', 'message': '현금이 부족합니다', 'details': {'cash': 1000}},
          }, 409)),
    );
    await expectLater(
      api.post('/sessions/1/orders', {'side': 'BUY'}),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'NOT_ENOUGH_CASH')
          .having((e) => e.message, 'message', '현금이 부족합니다')
          .having((e) => e.status, 'status', 409)
          .having((e) => e.details?['cash'], 'details.cash', 1000)),
    );
  });

  test('토큰이 있으면 Bearer 헤더, 본문은 JSON, 쿼리는 URL 에 붙는다', () async {
    late http.Request seen;
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async {
        seen = req;
        return jsonRes({'ok': true, 'data': null}, 200);
      }),
    );
    api.token = 'abc';
    await api.post('/sessions', {'sec_per_game_hour': 30});
    expect(seen.method, 'POST');
    expect(seen.headers['Authorization'], 'Bearer abc');
    expect(seen.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(seen.body), {'sec_per_game_hour': 30});

    await api.get('/sessions/1/transactions', query: {'type': 'BUY', 'day_no': 2});
    expect(seen.url.toString(), 'http://test/sessions/1/transactions?type=BUY&day_no=2');
  });

  test('토큰이 없으면 Authorization 헤더를 보내지 않는다', () async {
    late http.Request seen;
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async {
        seen = req;
        return jsonRes({'ok': true, 'data': {}}, 200);
      }),
    );
    await api.get('/health');
    expect(seen.headers.containsKey('Authorization'), isFalse);
  });

  test('토큰을 보낸 요청이 401 이면 onUnauthorized 를 호출한다 (토큰 만료 → 로그인 화면)', () async {
    var called = 0;
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async => jsonRes({
            'ok': false,
            'error': {'code': 'UNAUTHORIZED', 'message': '토큰이 유효하지 않거나 만료되었습니다'},
          }, 401)),
    )
      ..token = 'expired'
      ..onUnauthorized = () => called++;
    await expectLater(api.get('/me'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'UNAUTHORIZED')));
    expect(called, 1);
  });

  test('토큰 없이 받은 401(로그인 실패)은 onUnauthorized 를 부르지 않는다', () async {
    var called = 0;
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async => jsonRes({
            'ok': false,
            'error': {'code': 'UNAUTHORIZED', 'message': '이메일 또는 비밀번호가 올바르지 않습니다'},
          }, 401)),
    )..onUnauthorized = () => called++;
    await expectLater(api.post('/auth/login', {}), throwsA(isA<ApiException>()));
    expect(called, 0);
  });

  test('서버에 연결하지 못하면 NETWORK_ERROR', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async => throw http.ClientException('connection refused')),
    );
    await expectLater(api.get('/me'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR')));
  });

  test('공통 형식이 아닌 응답(HTML 등)은 BAD_RESPONSE', () async {
    final api = ApiClient(
      baseUrl: 'http://test',
      httpClient: MockClient((req) async => http.Response('<html>502</html>', 502)),
    );
    await expectLater(api.get('/me'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'BAD_RESPONSE')));
  });
}
