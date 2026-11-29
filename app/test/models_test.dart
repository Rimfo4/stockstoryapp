import 'package:flutter_test/flutter_test.dart';
import 'package:stockstoryapp/models/game_state.dart';
import 'package:stockstoryapp/models/me.dart';

void main() {
  // 실서버 응답(GET /sessions/active, 샘플 4번 판)과 같은 모양
  final paused = {
    'session_id': 4, 'status': 'PAUSED', 'phase': 'PAUSED', 'day_no': 2, 'tick': 28, 'time': '11:20',
    'sec_per_game_hour': 30, 'start_fund': 25000, 'cash': 14900, 'holdings_value': 10020, 'total_asset': 24920,
    'profit': -80, 'profit_rate': -0.32,
    'scenario': {'scenario_id': 6, 'title': '정부 경기 부양책 발표'},
    'closed_day': null, 'auto_closed': false, 'started_at': '2026-11-26 22:00:00', 'finished_at': null,
  };

  test('GameState: 진행 중(일시정지) 판', () {
    final g = GameState.fromJson(paused);
    expect(g.dayNo, 2);
    expect(g.totalAsset, 24920);
    expect(g.profitRate, -0.32);
    expect(g.scenarioTitle, '정부 경기 부양책 발표');
    expect(g.closedDay, isNull);
    expect(g.statusLabel, '일시정지됨 · 11:20');
  });

  test('GameState: 장 마감 후 다음 시나리오 선택 전 (closed_day 있음)', () {
    final g = GameState.fromJson({
      ...paused,
      'phase': 'SELECT_SCENARIO', 'day_no': 2, 'tick': 0, 'time': '09:00', 'scenario': null,
      'closed_day': {'day_no': 1, 'end_asset': 25340}, 'auto_closed': true,
    });
    expect(g.scenarioTitle, isNull);
    expect(g.closedDay!.dayNo, 1);
    expect(g.closedDay!.endAsset, 25340);
    expect(g.autoClosed, isTrue);
    expect(g.statusLabel, 'Day 1 마감');
  });

  test('Me / RankingEntry', () {
    final me = Me.fromJson({'user_id': 1, 'email': 'jm@example.com', 'nickname': '투자왕JM', 'rebirth_count': 1, 'craft_unlocked': true,
      'unlocked_item_count': 3, 'best_record': null});
    expect(me.craftUnlocked, isTrue);
    final r = RankingEntry.fromJson({'session_id': 2, 'user_id': 2, 'nickname': '뉴스헌터', 'final_asset': 30600,
      'profit_rate': 22.4, 'trade_count': 4, 'finished_at': '2026-11-24 19:24:00', 'ranking_no': 1});
    expect(r.rankingNo, 1);
    expect(r.profitRate, 22.4);
  });
}
