import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'day_close_screen.dart';
import 'result_screen.dart';
import 'scenario_select_screen.dart';
import 'trading_screen.dart';

/// 게임 화면 진입점. 서버가 준 phase / closed_day 로 보여줄 화면을 정한다.
///   SELECT_SCENARIO + closed_day → S10 일 마감 (확인 후 S03) / SELECT_SCENARIO → S03 시나리오 선택
///   PLAYING / PAUSED → S04 시세 / FINISHED → S11 결과
/// 장중 뒤로가기는 경고(A7) 후 일시정지, 앱이 백그라운드로 가면 일시정지를 시도한다.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.sessionId});
  final int sessionId;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _game = GameController(widget.sessionId)..addListener(_onChange);
  late final AppLifecycleListener _lifecycle;
  ModalRoute<dynamic>? _route;
  String? _phase;
  int? _closeSeenDay; // 확인한 마감 일차 (S10 → S03 으로 넘어감)

  @override
  void initState() {
    super.initState();
    // 잠깐의 inactive(알림창 등)는 무시하고, 실제로 백그라운드로 갈 때(onPause)만 일시정지
    _lifecycle = AppLifecycleListener(onPause: _pauseQuietly, onResume: _game.refresh);
    _game.refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route ??= ModalRoute.of(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _game.dispose();
    super.dispose();
  }

  // 장이 끝나면(마감·완주) 위에 열린 종목 상세·주문창을 닫고 이 화면으로 돌아온다
  void _onChange() {
    final phase = _game.state?.phase;
    if (_phase != null && phase != _phase && !(_game.state?.isTrading ?? false)) {
      final route = _route;
      if (route != null && !route.isCurrent) Navigator.of(context).popUntil((r) => r == route);
    }
    _phase = phase;
    setState(() {});
  }

  void _pauseQuietly() {
    if (_game.state?.phase == 'PLAYING') _game.pause().catchError((_) {});
  }

  // A7 나가기 경고: 장중이면 일시정지 후 홈으로
  Future<void> _confirmExit() async {
    final leave = await showDialog<bool>(context: context, builder: (_) => const _ExitDialog());
    if (leave != true || !mounted) return;
    try {
      await _game.pause();
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _game.state;
    return PopScope(
      canPop: s?.phase != 'PLAYING',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(body: SafeArea(child: _body())),
    );
  }

  Widget _body() {
    final s = _game.state;
    if (s == null) {
      return Center(
        child: _game.error == null
            ? const CircularProgressIndicator()
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text(_game.error!, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                TextButton(onPressed: _game.refresh, child: const Text('다시 시도')),
              ]),
      );
    }
    switch (s.phase) {
      case 'SELECT_SCENARIO':
        final closed = s.closedDay;
        if (closed != null && closed.dayNo != _closeSeenDay) {
          return DayCloseScreen(
            key: ValueKey('close-${closed.dayNo}'),
            game: _game,
            dayNo: closed.dayNo,
            onContinue: () => setState(() => _closeSeenDay = closed.dayNo),
          );
        }
        return ScenarioSelectScreen(key: ValueKey('select-${s.dayNo}'), game: _game);
      case 'PLAYING':
      case 'PAUSED':
        return TradingScreen(game: _game);
      case 'FINISHED':
        return ResultScreen(game: _game);
      default:
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('포기한 게임이에요', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('홈으로')),
          ]),
        );
    }
  }
}

class _ExitDialog extends StatelessWidget {
  const _ExitDialog();

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('게임을 나갈까요?', textAlign: TextAlign.center),
        content: const Text('나가면 시간이 멈추고 지금 상태로 저장돼요.\n홈에서 이어할 수 있어요.',
            textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.5)),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.surfaceHigh, foregroundColor: AppColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('계속하기'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('나가기'))),
          ]),
        ],
      );
}
