import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:stockstoryapp/core/api_client.dart';
import 'package:stockstoryapp/core/game_controller.dart';

Map<String, dynamic> stateJson(String phase, {int tick = 10}) => {
      'session_id': 1, 'status': phase == 'SELECT_SCENARIO' ? 'PAUSED' : phase, 'phase': phase,
      'day_no': 1, 'tick': tick, 'time': '09:50', 'sec_per_game_hour': 12,
      'start_fund': 25000, 'cash': 25000, 'holdings_value': 0, 'total_asset': 25000, 'profit': 0, 'profit_rate': 0,
      'scenario': phase == 'SELECT_SCENARIO' ? null : {'scenario_id': 1, 'title': 'T'},
      'closed_day': phase == 'SELECT_SCENARIO' ? {'day_no': 1, 'end_asset': 25000} : null,
      'auto_closed': false, 'started_at': null, 'finished_at': null,
    };

const marketJson = {
  'phase': 'PLAYING', 'day_no': 1, 'tick': 10, 'time': '09:50',
  'stocks': [
    {'stock_id': 1, 'name': 'A', 'sector': 'IT', 'volatility': 'LOW', 'is_custom': false, 'price': 1000, 'open_price': 990, 'change': 10, 'change_rate': 1.01},
  ],
};

http.Response ok(Object data) => http.Response.bytes(utf8.encode(jsonEncode({'ok': true, 'data': data})), 200,
    headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  test('장중에는 게임 5분마다 상태·시세를 다시 받고, 마감되면 멈춘다', () {
    fakeAsync((async) {
      var phase = 'PLAYING';
      final paths = <String>[];
      final client = ApiClient(
        baseUrl: 'http://t',
        httpClient: MockClient((req) async {
          paths.add(req.url.path);
          return req.url.path.endsWith('/market') ? ok(marketJson) : ok(stateJson(phase));
        }),
      );
      final c = GameController(1, client: client);
      c.refresh();
      async.flushMicrotasks();
      expect(c.state!.phase, 'PLAYING');
      expect(c.quotes.single.price, 1000);
      expect(paths, ['/sessions/1', '/sessions/1/market']);

      // sec_per_game_hour 12 → 게임 5분 = 1초
      paths.clear();
      async.elapse(const Duration(seconds: 1));
      expect(paths, ['/sessions/1', '/sessions/1/market']);

      // 서버가 15:30 마감을 처리하면 시나리오 선택 단계가 되고 더 이상 받아오지 않는다
      phase = 'SELECT_SCENARIO';
      async.elapse(const Duration(seconds: 1));
      expect(c.state!.phase, 'SELECT_SCENARIO');
      expect(c.state!.closedDay!.dayNo, 1);
      paths.clear();
      async.elapse(const Duration(seconds: 5));
      expect(paths, isEmpty);
      c.dispose();
    });
  });

  test('일시정지 응답을 받으면 폴링을 멈춘다', () {
    fakeAsync((async) {
      var calls = 0;
      final client = ApiClient(
        baseUrl: 'http://t',
        httpClient: MockClient((req) async {
          calls++;
          if (req.url.path.endsWith('/pause')) return ok(stateJson('PAUSED'));
          return req.url.path.endsWith('/market') ? ok(marketJson) : ok(stateJson('PLAYING'));
        }),
      );
      final c = GameController(1, client: client);
      c.refresh();
      async.flushMicrotasks();
      c.pause();
      async.flushMicrotasks();
      expect(c.state!.phase, 'PAUSED');
      calls = 0;
      async.elapse(const Duration(seconds: 5));
      expect(calls, 0);
      c.dispose();
    });
  });
}
