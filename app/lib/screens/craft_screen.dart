import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/craft.dart';
import '../widgets/common.dart';
import 'craft_form_screen.dart';

/// A6 내 창작물: 만든 종목·시나리오 목록, 삭제, S13/S14 만들기로 이동.
/// 제작은 환생 1회 이상(서버가 FORBIDDEN 으로 막는다). 창작물을 쓴 판은 랭킹에서 빠진다.
class CraftScreen extends StatefulWidget {
  const CraftScreen({super.key});

  @override
  State<CraftScreen> createState() => _CraftScreenState();
}

class _CraftScreenState extends State<CraftScreen> {
  MyCraft? _craft;
  List<CraftStock> _allStocks = const []; // 시나리오 대상 종목 이름 표시용 (#24)
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Future.wait([api.get('/craft/mine'), api.get('/stocks')]);
      if (!mounted) return;
      setState(() {
        _craft = MyCraft.fromJson(res[0] as Map<String, dynamic>);
        _allStocks = [for (final s in (res[1]['stocks'] as List).cast<Map<String, dynamic>>()) CraftStock.fromJson(s)];
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _create(Widget form) async {
    final created = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => form));
    if (created == true) _load();
  }

  // 판에서 이미 쓰인 창작물은 서버가 IN_USE 로 거부한다
  Future<void> _delete(String path, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$name 삭제', textAlign: TextAlign.center),
        content: const Text('삭제하면 되돌릴 수 없어요.\n이미 게임에서 쓴 창작물은 삭제할 수 없어요.',
            textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.5)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('취소')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('삭제', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await api.delete(path);
      if (mounted) showSnack(context, '$name을(를) 삭제했어요');
      _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  String _target(CraftScenario s) {
    if (s.stockId != null) {
      final st = _allStocks.where((x) => x.id == s.stockId);
      return '종목 · ${st.isEmpty ? '#${s.stockId}' : st.first.name}';
    }
    if (s.sector != null) return '업종 · ${s.sector}';
    return '시장 전체';
  }

  @override
  Widget build(BuildContext context) {
    final c = _craft;
    return Scaffold(
      appBar: AppBar(title: const Text('제작')),
      body: c == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')))
          : !c.unlocked
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.lock_outline, size: 48, color: AppColors.textSecondary),
                      SizedBox(height: 16),
                      Text('7일 완주(환생 1회) 시 해금돼요', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const Text('내가 만든 종목·시나리오는 내 게임에만 나오고, 쓴 판은 랭킹에서 빠져요.',
                          style: TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _create(const CraftStockForm()),
                            icon: const Icon(Icons.add),
                            label: const Text('종목 만들기'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _create(CraftScenarioForm(stocks: _allStocks)),
                            icon: const Icon(Icons.add),
                            label: const Text('시나리오 만들기'),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 24),
                      _Section('내 종목 ${c.stocks.length}개'),
                      if (c.stocks.isEmpty) const _Empty('만든 종목이 없어요'),
                      for (final s in c.stocks)
                        _CraftRow(
                          title: s.name,
                          subtitle: '${s.sector} · 시작가 ${won(s.basePrice)} · 변동성 ${s.volatility}',
                          onDelete: () => _delete('/craft/stocks/${s.id}', s.name),
                        ),
                      const SizedBox(height: 24),
                      _Section('내 시나리오 ${c.scenarios.length}개'),
                      if (c.scenarios.isEmpty) const _Empty('만든 시나리오가 없어요'),
                      for (final s in c.scenarios)
                        _CraftRow(
                          title: 'Day ${s.dayNo} · ${s.title}',
                          subtitle: '${_target(s)} · ${pct(s.impactPct)} · 난이도 ${'★' * s.difficulty}',
                          onDelete: () => _delete('/craft/scenarios/${s.id}', s.title),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)));
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(text, style: const TextStyle(color: AppColors.textSecondary)));
}

class _CraftRow extends StatelessWidget {
  const _CraftRow({required this.title, required this.subtitle, required this.onDelete});
  final String title;
  final String subtitle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surface))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppColors.textSecondary)),
            ]),
          ),
          IconButton(onPressed: onDelete, icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary)),
        ]),
      );
}
