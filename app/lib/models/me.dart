/// 내 정보 (GET /me)
class Me {
  Me({required this.nickname, required this.email, required this.rebirthCount, required this.craftUnlocked});

  factory Me.fromJson(Map<String, dynamic> j) => Me(
        nickname: j['nickname'] as String,
        email: j['email'] as String,
        rebirthCount: j['rebirth_count'] as int,
        craftUnlocked: j['craft_unlocked'] as bool,
      );

  final String nickname;
  final String email;
  final int rebirthCount;
  final bool craftUnlocked;
}

/// 랭킹 한 줄 (GET /rankings 의 rankings[], me)
class RankingEntry {
  RankingEntry({required this.rankingNo, required this.nickname, required this.profitRate, required this.tradeCount});

  factory RankingEntry.fromJson(Map<String, dynamic> j) => RankingEntry(
        rankingNo: j['ranking_no'] as int,
        nickname: j['nickname'] as String,
        profitRate: j['profit_rate'] as num,
        tradeCount: j['trade_count'] as int,
      );

  final int rankingNo;
  final String nickname;
  final num profitRate;
  final int tradeCount;
}
