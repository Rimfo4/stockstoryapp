import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/auth.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/me.dart';
import '../widgets/common.dart';
import 'game_screen.dart';
import 'login_screen.dart';

/// A4 마이페이지: 닉네임, 환생 횟수, 해금 현황, 지난 게임(#5), 로그아웃
class MyPageScreen extends StatefulWidget {
  const MyPageScreen({super.key});

  @override
  State<MyPageScreen> createState() => _MyPageScreenState();
}

class _MyPageScreenState extends State<MyPageScreen> {
  Me? _me;
  List<PastGame> _games = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await Future.wait([api.get('/me'), api.get('/me/sessions')]);
      if (!mounted) return;
      setState(() {
        _me = Me.fromJson(res[0] as Map<String, dynamic>);
        _games = [for (final s in (res[1]['sessions'] as List).cast<Map<String, dynamic>>()) PastGame.fromJson(s)];
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  // 진행 중인 판은 이어하기, 완주한 판은 결과 화면 (게임 화면이 phase 로 나눈다)
  Future<void> _open(PastGame g) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen(sessionId: g.sessionId)));
    _load();
  }

  Future<void> _logout() async {
    await clearLogin();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    return Scaffold(
      appBar: AppBar(title: const Text('마이페이지')),
      body: me == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Row(children: [
                    Avatar(me.nickname, size: 64),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(me.nickname, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text(me.email, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textSecondary)),
                      ]),
                    ),
                    RebirthBadge(me.rebirthCount),
                  ]),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
                    child: Column(children: [
                      _Line('제작', me.craftUnlocked ? '해금됨' : '환생 1회 필요'),
                      const SizedBox(height: 10),
                      _Line('상점 아이템', '${me.unlockedItemCount}개 사용 가능'),
                      const SizedBox(height: 10),
                      _Line(
                        '최고 기록',
                        me.bestRecord == null
                            ? '없음'
                            : '${me.bestRecord!.rankingNo}위 · ${won(me.bestRecord!.finalAsset)} (${pct(me.bestRecord!.profitRate)})',
                      ),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  const Text('지난 게임', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (_games.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('아직 플레이한 게임이 없어요', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  for (final g in _games) _PastGameRow(g: g, onTap: g.canOpen ? () => _open(g) : null),
                  const SizedBox(height: 24),
                  OutlinedButton(onPressed: _logout, child: const Text('로그아웃')),
                ],
              ),
            ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(width: 12),
        Expanded(child: Text(value, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700))),
      ]);
}

class _PastGameRow extends StatelessWidget {
  const _PastGameRow({required this.g, required this.onTap});
  final PastGame g;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surface))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('#${g.sessionId}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text(g.statusLabel, style: TextStyle(color: g.status == 'FINISHED' ? AppColors.success : AppColors.textSecondary)),
                  if (g.rankingNo != null) ...[
                    const SizedBox(width: 8),
                    Text('랭킹 ${g.rankingNo}위', style: const TextStyle(color: AppColors.primary)),
                  ],
                ]),
                const SizedBox(height: 2),
                Text('${g.startedAt.split(' ').first} · ${g.closedDays}일 마감', style: const TextStyle(color: AppColors.textSecondary)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(won(g.asset), style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(pct(g.profitRate), style: TextStyle(color: changeColor(g.profitRate))),
            ]),
          ]),
        ),
      );
}
