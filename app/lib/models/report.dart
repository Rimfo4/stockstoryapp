class DayStockChange {
  const DayStockChange(this.name, this.changeRate);

  factory DayStockChange.fromJson(Map<String, dynamic> j) => DayStockChange(j['name'] as String, j['change_rate'] as num);

  final String name;
  final num changeRate;
}

/// 일 마감 요약 (#19). 시나리오 영향 대상·영향률은 마감 후에도 공개하지 않는다 (v0.9).
/// best/worst 는 그날 등락률 최고·최저 종목(결과 수치)이라 공개한다.
class DaySummary {
  DaySummary({
    required this.dayNo,
    required this.title,
    required this.startAsset,
    required this.endAsset,
    required this.profit,
    required this.profitRate,
    required this.tradeCount,
    required this.itemNames,
    required this.best,
    required this.worst,
  });

  factory DaySummary.fromJson(Map<String, dynamic> j) {
    final txs = (j['transactions'] as List).cast<Map<String, dynamic>>();
    return DaySummary(
      dayNo: j['day_no'] as int,
      title: (j['scenario'] as Map<String, dynamic>)['title'] as String,
      startAsset: j['start_asset'] as int,
      endAsset: j['end_asset'] as int,
      profit: j['profit'] as int,
      profitRate: j['profit_rate'] as num,
      tradeCount: j['trade_count'] as int,
      itemNames: [for (final t in txs) if (t['type'] == 'ITEM') t['item_name'] as String],
      best: DayStockChange.fromJson(j['best_stock'] as Map<String, dynamic>),
      worst: DayStockChange.fromJson(j['worst_stock'] as Map<String, dynamic>),
    );
  }

  final int dayNo;
  final String title;
  final int startAsset;
  final int endAsset;
  final int profit;
  final num profitRate;
  final int tradeCount; // 매수·매도 체결 건수
  final List<String> itemNames; // 오늘 쓴 아이템
  final DayStockChange best; // 오늘의 효자 종목 (등락률 최고)
  final DayStockChange worst; // 오늘의 아픈 종목 (등락률 최저)
}

class ResultDay {
  const ResultDay(this.dayNo, this.title, this.endAsset, this.profit);
  final int dayNo;
  final String title;
  final int endAsset;
  final int profit; // 전날 마감 자산(1일차는 시작 자금) 대비
}

/// 7일 결과 (#20)
class GameResult {
  GameResult({
    required this.startFund,
    required this.finalAsset,
    required this.profit,
    required this.profitRate,
    required this.rebirthCount,
    required this.days,
    required this.isBestRecord,
    required this.rankingNo,
    required this.rankingTotal,
  });

  factory GameResult.fromJson(Map<String, dynamic> j) {
    final startFund = j['start_fund'] as int;
    final rk = j['ranking'] as Map<String, dynamic>;
    final days = <ResultDay>[];
    var prev = startFund;
    for (final d in (j['days'] as List).cast<Map<String, dynamic>>()) {
      final end = d['end_asset'] as int;
      days.add(ResultDay(d['day_no'] as int, d['scenario_title'] as String, end, end - prev));
      prev = end;
    }
    return GameResult(
      startFund: startFund,
      finalAsset: j['final_asset'] as int,
      profit: j['profit'] as int,
      profitRate: j['profit_rate'] as num,
      rebirthCount: j['rebirth_count'] as int,
      days: days,
      isBestRecord: rk['is_best_record'] as bool,
      rankingNo: rk['my_best_ranking_no'] as int?,
      rankingTotal: rk['total'] as int,
    );
  }

  final int startFund;
  final int finalAsset;
  final int profit;
  final num profitRate;
  final int rebirthCount; // 이 판 완주까지 포함한 환생 횟수
  final List<ResultDay> days;
  final bool isBestRecord; // 이 판이 내 최고 기록(랭킹 등록 기록)인지
  final int? rankingNo; // 내 최고 기록 순위 (창작물만 쓴 경우 null)
  final int rankingTotal;
}
