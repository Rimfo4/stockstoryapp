import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/game_state.dart';
import '../models/me.dart';
import '../widgets/common.dart';
import 'craft_screen.dart';
import 'game_screen.dart';
import 'my_page_screen.dart';
import 'ranking_screen.dart';

/// S02 홈: 내 게임 요약, 이어하기 / 새 게임(A5), 랭킹 Top3, 제작 잠금 상태
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Me? _me;
  GameState? _active; // 진행 중인 판 (없으면 null)
  List<RankingEntry> _top = const [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Future.wait([
        api.get('/me'),
        api.get('/sessions/active'),
        api.get('/rankings', query: {'limit': 3}),
      ]);
      if (!mounted) return;
      setState(() {
        _me = Me.fromJson(res[0] as Map<String, dynamic>);
        _active = res[1] == null ? null : GameState.fromJson(res[1] as Map<String, dynamic>);
        _top = [for (final r in (res[2]['rankings'] as List)) RankingEntry.fromJson(r as Map<String, dynamic>)];
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _openGame(int sessionId) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(sessionId: sessionId)));
    _load(); // 게임에서 돌아오면 홈 갱신
  }

  // 랭킹·제작·마이페이지에서 돌아오면 홈 갱신 (환생·창작물·로그인 상태가 바뀔 수 있다)
  Future<void> _go(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _load();
  }

  /// 새 게임 (#6). 진행 중인 판이 있으면 서버가 DUPLICATE → A5 확인 후 confirm_abandon 으로 다시 요청
  Future<void> _newGame() async {
    setState(() => _busy = true);
    try {
      Map<String, dynamic> created;
      try {
        created = await api.post('/sessions', {}) as Map<String, dynamic>;
      } on ApiException catch (e) {
        if (e.code != 'DUPLICATE' || !mounted) rethrow;
        final ok = await showDialog<bool>(context: context, builder: (_) => NewGameDialog(active: _active));
        if (ok != true) return;
        created = await api.post('/sessions', {'confirm_abandon': true}) as Map<String, dynamic>;
      }
      if (mounted) await _openGame(created['session_id'] as int);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    return Scaffold(
      body: SafeArea(
        child: me == null
            ? Center(
                child: _error == null
                    ? const CircularProgressIndicator()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_error!, style: const TextStyle(color: AppColors.textSecondary)),
                        const SizedBox(height: 12),
                        TextButton(onPressed: _load, child: const Text('다시 시도')),
                      ]),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    _Header(me: me, onGo: _go),
                    const SizedBox(height: 24),
                    Row(children: [
                      Flexible(
                        child: Text('${me.nickname} 님의 게임',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 17)),
                      ),
                      const SizedBox(width: 10),
                      RebirthBadge(me.rebirthCount),
                    ]),
                    const SizedBox(height: 8),
                    if (_active != null) ...[
                      BigAmount(_active!.totalAsset),
                      const SizedBox(height: 8),
                      _ProfitLine(_active!),
                      const SizedBox(height: 20),
                      _ActiveGameCard(game: _active!, onContinue: () => _openGame(_active!.sessionId)),
                    ] else
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('진행 중인 게임이 없어요', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                      ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _newGame,
                      icon: const Icon(Icons.add),
                      label: const Text('새 게임 시작'),
                    ),
                    const SizedBox(height: 32),
                    InkWell(
                      onTap: () => _go(const RankingScreen()),
                      child: const Row(children: [
                        Text('랭킹', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        Icon(Icons.chevron_right, color: AppColors.textSecondary),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    if (_top.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('아직 랭킹 기록이 없어요', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    for (final r in _top) RankingRow(r),
                    const SizedBox(height: 24),
                    _CraftCard(me: me, onTap: () => _go(const CraftScreen())),
                  ],
                ),
              ),
      ),
    );
  }
}

/// 상단: 아바타(A4 마이페이지) + 홈/랭킹(S12)/제작(A6) 탭
class _Header extends StatelessWidget {
  const _Header({required this.me, required this.onGo});
  final Me me;
  final void Function(Widget screen) onGo;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, {bool selected = false, bool locked = false, VoidCallback? onTap}) => Padding(
          padding: const EdgeInsets.only(left: 10),
          child: Material(
            color: selected ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(28),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (locked) ...[
                    const Icon(Icons.lock_outline, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                  ],
                  Text(label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: selected ? AppColors.onPrimary : (locked ? AppColors.textSecondary : AppColors.textPrimary),
                      )),
                ]),
              ),
            ),
          ),
        );
    return Row(children: [
      GestureDetector(onTap: () => onGo(const MyPageScreen()), child: Avatar(me.nickname, size: 48)),
      tab('홈', selected: true),
      tab('랭킹', onTap: () => onGo(const RankingScreen())),
      // 잠겨 있어도 들어가면 해금 조건을 보여준다
      tab('제작', locked: !me.craftUnlocked, onTap: () => onGo(const CraftScreen())),
    ]);
  }
}

/// "+1,400  [+5.60%]  시작 자금 25,000원 대비"
class _ProfitLine extends StatelessWidget {
  const _ProfitLine(this.game);
  final GameState game;

  @override
  Widget build(BuildContext context) => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          Text(signedWon(game.profit).replaceAll('원', ''),
              style: TextStyle(color: changeColor(game.profit), fontSize: 18, fontWeight: FontWeight.w700)),
          RateBadge(game.profitRate),
          Text('시작 자금 ${won(game.startFund)} 대비', style: const TextStyle(color: AppColors.textSecondary)),
        ],
      );
}

class _ActiveGameCard extends StatelessWidget {
  const _ActiveGameCard({required this.game, required this.onContinue});
  final GameState game;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('진행 중인 게임', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(game.statusLabel, style: const TextStyle(color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 16),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text.rich(TextSpan(children: [
                  TextSpan(text: 'Day ${game.dayNo}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                  const TextSpan(
                      text: ' / ${GameState.totalDays}',
                      style: TextStyle(fontSize: 30, color: AppColors.textSecondary, fontWeight: FontWeight.w400)),
                ])),
                const SizedBox(height: 4),
                Text('오늘의 시나리오 · ${game.scenarioTitle ?? '선택 전'}',
                    overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              const Text('현재 수익률', style: TextStyle(color: AppColors.textSecondary)),
              Text(pct(game.profitRate),
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: changeColor(game.profitRate))),
            ]),
          ]),
          const SizedBox(height: 16),
          DayProgress(dayNo: game.dayNo),
          const SizedBox(height: 20),
          FilledButton(onPressed: onContinue, child: const Text('이어하기')),
        ],
      ),
    );
  }
}

/// 제작 잠금 카드 (환생 1회 이상이면 해금)
class _CraftCard extends StatelessWidget {
  const _CraftCard({required this.me, required this.onTap});
  final Me me;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = !me.craftUnlocked;
    return GestureDetector(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF111113),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: AppColors.surfaceHigh,
          child: Icon(locked ? Icons.lock_outline : Icons.construction, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(locked ? '제작 · 잠김' : '제작 · 해금됨', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(locked ? '7일 완주(환생 1회) 시 해금' : '종목과 시나리오를 직접 만들 수 있어요',
                style: const TextStyle(color: AppColors.textSecondary)),
          ]),
        ),
        Text('${me.rebirthCount.clamp(0, 1)}/1', style: const TextStyle(color: AppColors.textSecondary)),
      ]),
      ),
    );
  }
}

/// A5 새 게임 확인 모달: 진행 중인 게임이 사라진다는 경고
class NewGameDialog extends StatelessWidget {
  const NewGameDialog({super.key, required this.active});
  final GameState? active;

  @override
  Widget build(BuildContext context) {
    final a = active;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: Color(0xFF3A1D20),
            child: Icon(Icons.warning_amber_rounded, color: AppColors.up, size: 32),
          ),
          const SizedBox(height: 16),
          const Text('새 게임을 시작할까요?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text(
            '진행 중인 게임${a == null ? '' : '(Day ${a.dayNo})'}이 사라져요.\n지금까지의 매매 기록과 보유 주식은\n복구할 수 없어요.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
          ),
          if (a != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: const Color(0xFF111113), borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Text('사라지는 게임', style: TextStyle(color: AppColors.textSecondary)),
                const Spacer(),
                Text('Day ${a.dayNo}/${GameState.totalDays} · ${won(a.totalAsset)} '),
                Text(pct(a.profitRate), style: TextStyle(color: changeColor(a.profitRate))),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surfaceHigh, foregroundColor: AppColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('취소'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('새로 시작'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}
