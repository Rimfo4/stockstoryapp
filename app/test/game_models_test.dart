import 'package:flutter_test/flutter_test.dart';
import 'package:stockstoryapp/models/market.dart';
import 'package:stockstoryapp/models/report.dart';
import 'package:stockstoryapp/widgets/candle_chart.dart';

void main() {
  test('시나리오 후보: 영향 대상 없이 제목·설명·난이도·창작 여부만', () {
    final s = Scenario.fromJson({'scenario_id': 3, 'title': '신종 바이러스 확산', 'description': '설명', 'difficulty': 2, 'is_custom': false});
    expect(s.id, 3);
    expect(s.stars, '★★☆');
    expect(s.isCustom, isFalse);
  });

  test('시세 한 줄 (#14 stocks[])', () {
    final q = StockQuote.fromJson({
      'stock_id': 1, 'name': '한빛바이오', 'sector': '바이오', 'volatility': 'MID', 'is_custom': false,
      'price': 13200, 'open_price': 12550, 'change': 650, 'change_rate': 5.18,
    });
    expect(q.name, '한빛바이오');
    expect(q.change, 650);
    expect(q.changeRate, 5.18);
  });

  test('종목 상세 (#15): 보유 없음 + 5분봉 가격', () {
    final d = StockDetail.fromJson({
      'stock': {'stock_id': 1, 'name': '한빛바이오', 'sector': '바이오', 'volatility': 'MID', 'is_custom': false},
      'day_no': 3, 'tick': 2, 'time': '09:10',
      'price': 12600, 'open_price': 12550, 'high': 12600, 'low': 12500, 'change_rate': 0.4,
      'holding': null,
      'candles': [
        {'tick': 0, 'time': '09:00', 'price': 12550},
        {'tick': 1, 'time': '09:05', 'price': 12500},
        {'tick': 2, 'time': '09:10', 'price': 12600},
      ],
    });
    expect(d.holding, isNull);
    expect(d.prices, [12550, 12500, 12600]);
    expect(d.change, 50);
  });

  test('종목 상세: 보유 있음', () {
    final d = StockDetail.fromJson({
      'stock': {'stock_id': 1, 'name': 'A', 'sector': 'IT', 'volatility': 'LOW', 'is_custom': true},
      'day_no': 1, 'tick': 0, 'time': '09:00', 'price': 1000, 'open_price': 1000, 'high': 1000, 'low': 1000,
      'change_rate': 0, 'holding': {'quantity': 3, 'avg_price': 950}, 'candles': [{'tick': 0, 'time': '09:00', 'price': 1000}],
    });
    expect(d.holding!.quantity, 3);
    expect(d.holding!.avgPrice, 950);
    expect(d.stock.isCustom, isTrue);
  });

  test('일 마감 요약 (#19): 영향 대상 없음, 효자·아픈 종목은 서버가 준 값', () {
    final s = DaySummary.fromJson({
      'day_no': 3,
      'scenario': {'scenario_id': 7, 'title': '신종 바이러스 확산'},
      'start_asset': 25300, 'end_asset': 26050, 'profit': 750, 'profit_rate': 2.96, 'trade_count': 1,
      'best_stock': {'stock_id': 1, 'name': '한빛바이오', 'change_rate': 6.37},
      'worst_stock': {'stock_id': 2, 'name': '태양에너지', 'change_rate': -3.93},
      'transactions': [
        {'tx_id': 1, 'type': 'BUY', 'stock_name': '한빛바이오', 'item_name': null, 'quantity': 1, 'unit_price': 12450, 'time': '09:32'},
        {'tx_id': 2, 'type': 'ITEM', 'stock_name': '한빛바이오', 'item_name': '호재 소문', 'quantity': 1, 'unit_price': null, 'time': '10:40'},
      ],
    });
    expect(s.title, '신종 바이러스 확산');
    expect(s.itemNames, ['호재 소문']);
    expect(s.best.name, '한빛바이오');
    expect(s.worst.changeRate, -3.93);
  });

  test('7일 결과 (#20): 날짜별 손익은 전날 마감 자산 대비', () {
    final r = GameResult.fromJson({
      'session_id': 1, 'start_fund': 25000, 'final_asset': 25500, 'profit': 500, 'profit_rate': 2,
      'trade_count': 4, 'rebirth_count': 1,
      'days': [
        {'day_no': 1, 'scenario_title': 'A', 'end_asset': 25400},
        {'day_no': 2, 'scenario_title': 'B', 'end_asset': 25300},
        {'day_no': 3, 'scenario_title': 'C', 'end_asset': 25500},
      ],
      'ranking': {'is_best_record': true, 'ranking_no': 23, 'my_best_ranking_no': 23, 'total': 412},
    });
    expect(r.days.map((d) => d.profit), [400, -100, 200]);
    expect(r.rankingNo, 23);
    expect(r.rankingTotal, 412);
  });

  group('간이 캔들 (시가 = 직전 5분 가격, 종가 = 이번 5분 가격, 꼬리 없음)', () {
    test('첫 봉은 시가 = 종가', () {
      final c = toCandles([100]);
      expect(c.single.open, 100);
      expect(c.single.close, 100);
    });

    test('이후 봉은 직전 가격에서 시작', () {
      final c = toCandles([100, 110, 105]);
      expect([for (final x in c) (x.open, x.close)], [(100, 100), (100, 110), (110, 105)]);
      expect(c[1].isUp, isTrue);
      expect(c[2].isUp, isFalse);
    });

    test('빈 목록', () => expect(toCandles(const []), isEmpty));
  });
}
