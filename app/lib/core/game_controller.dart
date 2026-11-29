import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/game_state.dart';
import '../models/market.dart';
import 'api_client.dart';

/// 한 판의 상태를 들고 있는 컨트롤러.
/// 서버 시계는 요청이 올 때만 흐르므로(lazy) 장중(PLAYING)에는 게임 5분마다 상태·시세를 다시 받아온다.
/// 15:30 마감도 서버가 그 요청에서 처리하고, 화면은 바뀐 phase 를 보고 넘어간다.
class GameController extends ChangeNotifier {
  GameController(this.sessionId, {ApiClient? client}) : _api = client ?? api;

  final int sessionId;
  final ApiClient _api;

  GameState? state;
  List<StockQuote> quotes = const [];
  String? error;

  Timer? _timer;
  bool _polling = false;
  bool _disposed = false;

  String get _base => '/sessions/$sessionId';

  Future<void> refresh() async {
    try {
      final s = GameState.fromJson(await _api.get(_base) as Map<String, dynamic>);
      if (s.isTrading) {
        final m = await _api.get('$_base/market') as Map<String, dynamic>;
        quotes = [for (final q in m['stocks'] as List) StockQuote.fromJson(q as Map<String, dynamic>)];
      }
      _apply(s);
    } on ApiException catch (e) {
      error = e.message;
      _notify();
    }
  }

  /// #13 시나리오 선택 → 장 시작
  Future<void> chooseScenario(int scenarioId) async {
    await _api.post('$_base/scenario', {'scenario_id': scenarioId});
    await refresh();
  }

  /// #9 일시정지 (이미 정지 상태여도 성공)
  Future<void> pause() => _act('pause');

  /// #10 재개
  Future<void> resume() => _act('resume');

  /// #11 게임 포기
  Future<void> abandon() => _act('abandon');

  Future<void> _act(String action) async {
    _apply(GameState.fromJson(await _api.post('$_base/$action') as Map<String, dynamic>));
  }

  /// #16 시장가 주문. 성공하면 상태·시세를 다시 받는다.
  /// 15:30 이 지나 MARKET_CLOSED 가 오면 마감 처리된 상태를 받아 화면이 넘어가도록 한다.
  Future<Map<String, dynamic>> order({required String side, required int stockId, required int quantity}) async {
    try {
      final r = await _api.post('$_base/orders', {'side': side, 'stock_id': stockId, 'quantity': quantity});
      return r as Map<String, dynamic>;
    } finally {
      await refresh();
    }
  }

  /// #22 아이템 구매 (즉시 적용, 당일 마감까지). 성공·실패 모두 상태·시세를 다시 받는다.
  Future<Map<String, dynamic>> purchaseItem({required int itemId, required int stockId}) async {
    try {
      final r = await _api.post('$_base/items/purchase', {'item_id': itemId, 'stock_id': stockId});
      return r as Map<String, dynamic>;
    } finally {
      await refresh();
    }
  }

  void _apply(GameState s) {
    state = s;
    error = null;
    _schedule();
    _notify();
  }

  // 장중일 때만 게임 5분 간격(최소 1초)으로 다시 받아온다
  void _schedule() {
    final s = state;
    final playing = s != null && s.phase == 'PLAYING';
    if (!playing) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null) return;
    final ms = math.max(s.tickInterval.inMilliseconds, 1000);
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) async {
      if (_polling) return; // 이전 요청이 아직 안 끝났으면 건너뛴다
      _polling = true;
      await refresh();
      _polling = false;
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
