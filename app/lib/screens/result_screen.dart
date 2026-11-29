import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/report.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// S11 7일 결과 (#20) + A2 환생 안내.
/// 환생 횟수 = 7일 완주(FINISHED) 판 수라서, 이 화면에 왔을 때 이미 +1 되어 있다.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.game});
  final GameController game;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  GameResult? _result;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.get('/sessions/${widget.game.sessionId}/result') as Map<String, dynamic>;
      if (mounted) setState(() => _result = GameResult.fromJson(data));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  // A2 → 확인하면 새 판(#6) 시작
  Future<void> _rebirth(GameResult r) async {
    final go = await showDialog<bool>(context: context, builder: (_) => _RebirthDialog(result: r));
    if (go != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final created = await api.post('/sessions', {}) as Map<String, dynamic>;
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => GameScreen(sessionId: created['session_id'] as int)));
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    if (r == null) {
      return Center(child: _error == null ? const CircularProgressIndicator() : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')));
    }
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 24, 20, 16), children: [
          const Center(
            child: CircleAvatar(radius: 40, backgroundColor: Color(0xFF12301F), child: Icon(Icons.emoji_events_outlined, size: 40, color: AppColors.success)),
          ),
          const SizedBox(height: 12),
          const Text('7일 완주!', textAlign: TextAlign.center, style: TextStyle(color: AppColors.success, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('최종 자산', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Center(child: BigAmount(r.finalAsset)),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(signedWon(r.profit).replaceAll('원', ''), style: TextStyle(color: changeColor(r.profit), fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(width: 10),
            RateBadge(r.profitRate),
          ]),
          const SizedBox(height: 20),
          _RankingCard(result: r),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Text('7일 자산 추이', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Spacer(),
                Text('단위 천 원', style: TextStyle(color: AppColors.textSecondary)),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                height: 180,
                child: CustomPaint(size: Size.infinite, painter: _AssetLinePainter([r.startFund, for (final d in r.days) d.endAsset])),
              ),
              const SizedBox(height: 8),
              Row(children: [
                for (final label in ['시작', for (final d in r.days) 'D${d.dayNo}'])
                  Expanded(child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
              ]),
            ]),
          ),
          const SizedBox(height: 24),
          const Text('날짜별 시나리오와 손익', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final d in r.days) _DayRow(day: d),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(children: [
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.black),
            onPressed: _busy ? null : () => _rebirth(r),
            icon: const Icon(Icons.refresh),
            label: const Text('환생하기'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('홈으로')),
        ]),
      ),
    ]);
  }
}

class _RankingCard extends StatelessWidget {
  const _RankingCard({required this.result});
  final GameResult result;

  @override
  Widget build(BuildContext context) {
    final no = result.rankingNo;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B2E),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(result.isBestRecord ? '내 최고 기록 순위 · 신기록' : '내 최고 기록 순위',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              no == null ? '창작물을 쓴 판은 랭킹에 올라가지 않아요' : '${result.rankingTotal}명 중',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ]),
        ),
        if (no != null) Text('$no위', style: const TextStyle(color: AppColors.primary, fontSize: 32, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({required this.day});
  final ResultDay day;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surface))),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(8)),
            child: Text('D${day.dayNo}', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(day.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
          Text(signedWon(day.profit), style: TextStyle(color: changeColor(day.profit), fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
      );
}

/// 시작 자금 → D1~D7 마감 자산 꺾은선 (시작 자금 점선 기준)
class _AssetLinePainter extends CustomPainter {
  _AssetLinePainter(this.values);
  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final hi = values.reduce(math.max);
    final lo = values.reduce(math.min);
    final range = math.max(hi - lo, 1);
    const pad = 16.0;
    final slot = size.width / values.length;
    Offset at(int i) => Offset(slot * i + slot / 2, pad + (hi - values[i]) / range * (size.height - pad * 2));

    final baseY = at(0).dy;
    final dash = Paint()
      ..color = AppColors.textSecondary.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, baseY), Offset(x + 4, baseY), dash);
    }

    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(path, Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(at(values.length - 1), 5, Paint()..color = AppColors.primary);

    final label = TextPainter(
      text: TextSpan(
        text: (values.last / 1000).toStringAsFixed(2),
        style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final last = at(values.length - 1);
    label.paint(canvas, Offset(math.min(last.dx - label.width / 2, size.width - label.width), math.max(last.dy - 24, 0)));
  }

  @override
  bool shouldRepaint(_AssetLinePainter old) => old.values != values;
}

/// A2 환생 안내: 이번 완주로 해금된 것 / 초기화되는 것 / 유지되는 것
class _RebirthDialog extends StatefulWidget {
  const _RebirthDialog({required this.result});
  final GameResult result;

  @override
  State<_RebirthDialog> createState() => _RebirthDialogState();
}

class _RebirthDialogState extends State<_RebirthDialog> {
  List<(String, num)> _unlockedItems = const [];

  @override
  void initState() {
    super.initState();
    _loadUnlocks();
  }

  // 상점 목록(#21)에서 이번 환생 횟수로 막 해금된 아이템
  Future<void> _loadUnlocks() async {
    try {
      final data = await api.get('/shop/items') as Map<String, dynamic>;
      final n = widget.result.rebirthCount;
      if (!mounted) return;
      setState(() => _unlockedItems = [
            for (final i in (data['items'] as List).cast<Map<String, dynamic>>())
              if (i['required_rebirth'] == n) (i['name'] as String, i['effect_pct'] as num),
          ]);
    } on ApiException {
      // 해금 목록은 안내용이라 실패해도 환생은 진행할 수 있다
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.result.rebirthCount;
    final unlocks = [
      for (final (name, effect) in _unlockedItems) ('상점 · $name', pct(effect).replaceAll('.00', ''), changeColor(effect)),
      if (n == 1) ('제작 · 종목 만들기 / 시나리오 만들기', '', AppColors.textPrimary), // 제작은 환생 1회부터
    ];
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Center(child: CircleAvatar(radius: 40, backgroundColor: AppColors.success, child: Icon(Icons.refresh, size: 40, color: Colors.black))),
            const SizedBox(height: 16),
            const Text('7일 완주!', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            const Text('완주해서 환생 횟수가 +1 됐어요', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(16)),
                child: Text('환생 ${n - 1}회', style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w800, fontSize: 18)),
              ),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Icon(Icons.arrow_forward, color: AppColors.textSecondary)),
              RebirthBadge(n),
            ]),
            if (unlocks.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: const Color(0xFF0F2418), borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('새로 해금돼요', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w800)),
                  for (final (text, effect, color) in unlocks)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(children: [Expanded(child: Text(text)), Text(effect, style: TextStyle(color: color))]),
                    ),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _ListBox('초기화돼요', AppColors.up, ['현금 → ${won(widget.result.startFund)}', '보유 주식 → 없음'])),
              const SizedBox(width: 12),
              const Expanded(child: _ListBox('유지돼요', AppColors.success, ['환생 횟수', '기록 · 랭킹', '창작물'])),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.surfaceHigh, foregroundColor: AppColors.textPrimary),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('취소'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.black),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('새 판 시작'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _ListBox extends StatelessWidget {
  const _ListBox(this.title, this.color, this.lines);
  final String title;
  final Color color;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: const Color(0xFF111113), borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          for (final l in lines) Padding(padding: const EdgeInsets.only(top: 8), child: Text(l)),
        ]),
      );
}
