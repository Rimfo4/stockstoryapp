import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/market.dart';
import '../widgets/common.dart';

/// S03 시나리오 선택: 그날 후보 정확히 3개 중 1개 (선택 후 변경 불가).
/// 영향 대상·영향률은 보여주지 않는다 — 시나리오를 읽고 직접 추론하는 것이 게임의 핵심 (v0.9: 마감 후에도 비공개)
class ScenarioSelectScreen extends StatefulWidget {
  const ScenarioSelectScreen({super.key, required this.game});
  final GameController game;

  @override
  State<ScenarioSelectScreen> createState() => _ScenarioSelectScreenState();
}

class _ScenarioSelectScreenState extends State<ScenarioSelectScreen> {
  List<Scenario>? _candidates;
  String? _error;
  int? _selected;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.get('/sessions/${widget.game.sessionId}/scenarios') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _candidates = [for (final c in data['candidates'] as List) Scenario.fromJson(c as Map<String, dynamic>)];
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _start() async {
    final id = _selected;
    if (id == null) return;
    setState(() => _busy = true);
    try {
      await widget.game.chooseScenario(id); // phase 가 PLAYING 으로 바뀌면 GameScreen 이 S04 로 전환
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayNo = widget.game.state!.dayNo;
    final candidates = _candidates;
    final chosen = candidates?.where((c) => c.id == _selected).firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            CircleIconButton(icon: Icons.close, onTap: () => Navigator.of(context).maybePop()),
            const SizedBox(width: 16),
            const Expanded(child: Text('시나리오 선택', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
            DayPill(dayNo: dayNo),
          ]),
          const SizedBox(height: 20),
          DayProgress(dayNo: dayNo),
          const SizedBox(height: 16),
          const Text('장 시작 전, 오늘 일어날 시나리오 1개를 고르세요. 선택한 시나리오가 오늘 하루 주가를 움직입니다.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5)),
          const SizedBox(height: 16),
          Expanded(
            child: candidates == null
                ? Center(
                    child: _error == null
                        ? const CircularProgressIndicator()
                        : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')),
                  )
                : ListView.separated(
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _ScenarioCard(
                      scenario: candidates[i],
                      selected: candidates[i].id == _selected,
                      onTap: () => setState(() => _selected = candidates[i].id),
                    ),
                  ),
          ),
          const Text('선택 후에는 변경할 수 없어요',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: chosen == null || _busy ? null : _start,
            child: Text(chosen == null ? '시나리오를 골라 주세요' : "'${chosen.title}'로 장 시작", overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _ScenarioCard extends StatelessWidget {
  const _ScenarioCard({required this.scenario, required this.selected, required this.onTap});
  final Scenario scenario;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceHigh, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(scenario.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? AppColors.primary : Colors.transparent,
                    border: Border.all(color: selected ? AppColors.primary : AppColors.border, width: 2),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Text(scenario.description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 15, height: 1.5)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                _Chip(Text.rich(TextSpan(children: [
                  const TextSpan(text: '난이도 ', style: TextStyle(color: AppColors.textSecondary)),
                  TextSpan(text: scenario.stars, style: const TextStyle(color: AppColors.primary)),
                ]))),
                if (scenario.isCustom) const _Chip(Text('내 창작 · 랭킹 제외', style: TextStyle(color: AppColors.textSecondary))),
              ]),
            ],
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(10)),
        child: child,
      );
}
