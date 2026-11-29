import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/me.dart';
import '../widgets/common.dart';

/// S12 랭킹 (#23): 전체 기간 하나, 사용자별 최고 기록 1개, 창작물을 쓴 판은 제외 (서버 v_ranking)
class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  RankingBoard? _board;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.get('/rankings', query: {'limit': 100}) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _board = RankingBoard.fromJson(data);
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = _board;
    return Scaffold(
      appBar: AppBar(title: const Text('랭킹')),
      body: b == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _MyRankCard(me: b.me, total: b.total),
                  const SizedBox(height: 8),
                  const Text('7일 완주 기록 중 사용자별 최고 기록이에요. 내가 만든 종목·시나리오를 쓴 판은 빠져요.',
                      style: TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 12),
                  if (b.rankings.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Text('아직 랭킹 기록이 없어요', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  for (final r in b.rankings) RankingRow(r, highlight: b.me?.rankingNo == r.rankingNo && b.me?.nickname == r.nickname),
                ],
              ),
            ),
    );
  }
}

class _MyRankCard extends StatelessWidget {
  const _MyRankCard({required this.me, required this.total});
  final RankingEntry? me;
  final int total;

  @override
  Widget build(BuildContext context) {
    final m = me;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
      child: m == null
          ? const Text('7일을 완주하면 내 순위가 표시돼요', style: TextStyle(color: AppColors.textSecondary))
          : Row(children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('내 순위', style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text('$total명 중 ${m.rankingNo}위', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              ]),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(won(m.finalAsset), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                RateBadge(m.profitRate),
              ]),
            ]),
    );
  }
}

/// 랭킹 한 줄 (홈 Top3 와 랭킹 화면이 같이 쓴다)
class RankingRow extends StatelessWidget {
  const RankingRow(this.r, {super.key, this.highlight = false});
  final RankingEntry r;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: highlight ? AppColors.primaryDim : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(children: [
          SizedBox(
            width: 36,
            child: Text('${r.rankingNo}', style: const TextStyle(color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Avatar(r.nickname, size: 48),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.nickname, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${won(r.finalAsset)} · 거래 ${r.tradeCount}회', style: const TextStyle(color: AppColors.textSecondary)),
            ]),
          ),
          Text(pct(r.profitRate), style: TextStyle(color: changeColor(r.profitRate), fontSize: 18, fontWeight: FontWeight.w700)),
        ]),
      );
}
