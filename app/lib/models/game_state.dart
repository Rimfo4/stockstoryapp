/// 판 상태 (GET /sessions/:id, /sessions/active 등 서버의 상태 응답).
/// 화면 분기는 서버가 준 [phase] 와 [closedDay] 로만 결정하고, 앱에서 일차·가격을 계산하지 않는다.
class GameState {
  GameState({
    required this.sessionId,
    required this.status,
    required this.phase,
    required this.dayNo,
    required this.tick,
    required this.time,
    required this.secPerGameHour,
    required this.startFund,
    required this.cash,
    required this.holdingsValue,
    required this.totalAsset,
    required this.profit,
    required this.profitRate,
    required this.scenarioTitle,
    required this.closedDay,
    required this.autoClosed,
  });

  factory GameState.fromJson(Map<String, dynamic> j) {
    final scenario = j['scenario'] as Map<String, dynamic>?;
    final closed = j['closed_day'] as Map<String, dynamic>?;
    return GameState(
      sessionId: j['session_id'] as int,
      status: j['status'] as String,
      phase: j['phase'] as String,
      dayNo: j['day_no'] as int,
      tick: j['tick'] as int,
      time: j['time'] as String,
      secPerGameHour: j['sec_per_game_hour'] as int,
      startFund: j['start_fund'] as int,
      cash: j['cash'] as int,
      holdingsValue: j['holdings_value'] as int,
      totalAsset: j['total_asset'] as int,
      profit: j['profit'] as int,
      profitRate: j['profit_rate'] as num,
      scenarioTitle: scenario?['title'] as String?,
      closedDay: closed == null ? null : ClosedDay(closed['day_no'] as int, closed['end_asset'] as int),
      autoClosed: j['auto_closed'] as bool,
    );
  }

  static const totalDays = 7;
  static const tradingPhases = {'PLAYING', 'PAUSED'};
  static const closeTick = 78; // 15:30

  final int sessionId;
  final String status; // PLAYING / PAUSED / FINISHED / ABANDONED
  final String phase; // SELECT_SCENARIO / PLAYING / PAUSED / FINISHED / ABANDONED
  final int dayNo;
  final int tick;
  final String time; // "11:25"
  final int secPerGameHour;
  final int startFund;
  final int cash;
  final int holdingsValue;
  final int totalAsset;
  final int profit;
  final num profitRate;
  final String? scenarioTitle; // 오늘 고른 시나리오 제목 (선택 전이면 null). 서버는 {scenario_id, title}만 보낸다
  final ClosedDay? closedDay; // 마감된 날 (마감 화면 이동용)
  final bool autoClosed; // 이번 요청에서 15:30 자동 마감이 처리됨

  bool get isTrading => tradingPhases.contains(phase);

  /// 실제 시간으로 게임 5분(1 tick)이 지나는 간격
  Duration get tickInterval => Duration(milliseconds: secPerGameHour * 1000 ~/ 12);

  /// 홈 카드의 상태 문구
  String get statusLabel => switch (phase) {
        'PLAYING' => '진행 중 · $time',
        'PAUSED' => '일시정지됨 · $time',
        'SELECT_SCENARIO' => closedDay != null ? 'Day ${closedDay!.dayNo} 마감' : '시나리오 선택 전',
        'FINISHED' => '7일 완주',
        _ => '포기한 게임',
      };
}

class ClosedDay {
  const ClosedDay(this.dayNo, this.endAsset);
  final int dayNo;
  final int endAsset;
}
