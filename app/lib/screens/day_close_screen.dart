import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/report.dart';
import '../widgets/common.dart';

/// S10 일 마감 요약 (#19). 시나리오 영향 대상·영향률은 공개하지 않는다 (v0.9).
class DayCloseScreen extends StatefulWidget {
  const DayCloseScreen({super.key, required this.game, required this.dayNo, required this.onContinue});
  final GameController game;
  final int dayNo;
  final VoidCallback onContinue; // 다음 날 시나리오 선택으로

  @override
  State<DayCloseScreen> createState() => _DayCloseScreenState();
}

class _DayCloseScreenState extends State<DayCloseScreen> {
  DaySummary? _summary;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.get('/sessions/${widget.game.sessionId}/days/${widget.dayNo}/summary') as Map<String, dynamic>;
      if (mounted) setState(() => _summary = DaySummary.fromJson(data));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    if (s == null) {
      return Center(child: _error == null ? const CircularProgressIndicator() : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')));
    }
    final state = widget.game.state!;
    final color = changeColor(s.profit);
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 16), children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
              child: const Text('● 15:30 자동 마감 · 정산 완료', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 16),
          Text('Day ${s.dayNo} 마감', textAlign: TextAlign.center, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('오늘의 시나리오 · ${s.title}', textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 24),
          _Box(
            child: Column(children: [
              const Text('오늘 손익', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(children: [
                  TextSpan(text: signedWon(s.profit).replaceAll('원', ''), style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800)),
                  const TextSpan(text: ' 원', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ]),
                style: TextStyle(color: color),
              ),
              const SizedBox(height: 8),
              RateBadge(s.profitRate),
              const Divider(height: 36, color: AppColors.surfaceHigh),
              Row(children: [
                Expanded(child: _Pair('시작 자산', won(s.startAsset))),
                Expanded(child: _Pair('마감 자산', won(s.endAsset), end: true, bold: true)),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                // 다음 날 09:00 시가 = 오늘 종가라 지금 상태의 수익률 = 마감 기준 누적 수익률
                Expanded(child: _Pair('누적 수익률', pct(state.profitRate), color: changeColor(state.profitRate))),
                Expanded(
                  child: _Pair('체결 건수', '${s.tradeCount}건${s.itemNames.isEmpty ? '' : ' + 아이템 ${s.itemNames.length}'}', end: true),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _MoverCard('오늘의 효자 종목', s.best)),
            const SizedBox(width: 12),
            Expanded(child: _MoverCard('오늘의 아픈 종목', s.worst)),
          ]),
          if (s.itemNames.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF111113), borderRadius: BorderRadius.circular(16)),
              child: Text('● 오늘 적용한 아이템 효과(${s.itemNames.toSet().join(', ')})가 종료됐어요'),
            ),
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(children: [
          FilledButton(onPressed: widget.onContinue, child: Text('Day ${s.dayNo + 1}로 진행  ›')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('저장하고 홈으로')),
        ]),
      ),
    ]);
  }
}

class _Box extends StatelessWidget {
  const _Box({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(28)),
        child: child,
      );
}

class _Pair extends StatelessWidget {
  const _Pair(this.label, this.value, {this.end = false, this.bold = false, this.color = AppColors.textPrimary});
  final String label;
  final String value;
  final bool end;
  final bool bold;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 19, color: color, fontWeight: bold || color != AppColors.textPrimary ? FontWeight.w800 : FontWeight.w400)),
      ]);
}

class _MoverCard extends StatelessWidget {
  const _MoverCard(this.label, this.stock);
  final String label;
  final DayStockChange stock;

  @override
  Widget build(BuildContext context) => _Box(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 6),
          Text(stock.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(pct(stock.changeRate), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: changeColor(stock.changeRate))),
        ]),
      );
}
