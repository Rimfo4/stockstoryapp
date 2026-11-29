/// 내 정보 (GET /me)
class Me {
  Me({
    required this.nickname,
    required this.email,
    required this.rebirthCount,
    required this.craftUnlocked,
    required this.unlockedItemCount,
    required this.bestRecord,
  });

  factory Me.fromJson(Map<String, dynamic> j) {
    final best = j['best_record'] as Map<String, dynamic>?;
    return Me(
      nickname: j['nickname'] as String,
      email: j['email'] as String,
      rebirthCount: j['rebirth_count'] as int,
      craftUnlocked: j['craft_unlocked'] as bool,
      unlockedItemCount: j['unlocked_item_count'] as int,
      bestRecord: best == null ? null : BestRecord(best['ranking_no'] as int, best['final_asset'] as int, best['profit_rate'] as num),
    );
  }

  final String nickname;
  final String email;
  final int rebirthCount;
  final bool craftUnlocked; // 환생 1회 이상
  final int unlockedItemCount; // 지금 살 수 있는 상점 아이템 수
  final BestRecord? bestRecord; // 랭킹 등록 기록 (없으면 null)
}

class BestRecord {
  const BestRecord(this.rankingNo, this.finalAsset, this.profitRate);
  final int rankingNo;
  final int finalAsset;
  final num profitRate;
}

/// 랭킹 한 줄 (GET /rankings 의 rankings[], me)
class RankingEntry {
  RankingEntry({
    required this.rankingNo,
    required this.nickname,
    required this.finalAsset,
    required this.profitRate,
    required this.tradeCount,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> j) => RankingEntry(
        rankingNo: j['ranking_no'] as int,
        nickname: j['nickname'] as String,
        finalAsset: j['final_asset'] as int,
        profitRate: j['profit_rate'] as num,
        tradeCount: j['trade_count'] as int,
      );

  final int rankingNo;
  final String nickname;
  final int finalAsset;
  final num profitRate;
  final int tradeCount;
}

/// 랭킹 화면 (#23): 등록 인원, 상위 목록, 내 기록
class RankingBoard {
  RankingBoard({required this.total, required this.rankings, required this.me});

  factory RankingBoard.fromJson(Map<String, dynamic> j) => RankingBoard(
        total: j['total'] as int,
        rankings: [for (final r in (j['rankings'] as List).cast<Map<String, dynamic>>()) RankingEntry.fromJson(r)],
        me: j['me'] == null ? null : RankingEntry.fromJson(j['me'] as Map<String, dynamic>),
      );

  final int total;
  final List<RankingEntry> rankings;
  final RankingEntry? me;
}

/// 지난 게임 한 줄 (GET /me/sessions). 자산은 마지막으로 마감된 날 기준
class PastGame {
  PastGame({
    required this.sessionId,
    required this.status,
    required this.startedAt,
    required this.closedDays,
    required this.asset,
    required this.profitRate,
    required this.rankingNo,
  });

  factory PastGame.fromJson(Map<String, dynamic> j) => PastGame(
        sessionId: j['session_id'] as int,
        status: j['status'] as String,
        startedAt: j['started_at'] as String,
        closedDays: j['closed_days'] as int,
        asset: j['asset'] as int,
        profitRate: j['profit_rate'] as num,
        rankingNo: j['ranking_no'] as int?,
      );

  final int sessionId;
  final String status; // PLAYING / PAUSED / FINISHED / ABANDONED
  final String startedAt; // "2026-11-29 14:03:11"
  final int closedDays;
  final int asset;
  final num profitRate;
  final int? rankingNo; // 랭킹 등록 기록일 때만

  bool get canOpen => status != 'ABANDONED';

  String get statusLabel => switch (status) {
        'PLAYING' || 'PAUSED' => '진행 중',
        'FINISHED' => '7일 완주',
        _ => '포기',
      };
}
