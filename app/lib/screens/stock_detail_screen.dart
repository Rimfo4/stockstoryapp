import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/market.dart';
import '../widgets/candle_chart.dart';
import '../widgets/common.dart';
import '../widgets/order_sheet.dart';
import 'trading_screen.dart';

/// S05 종목 상세: 현재가, 간이 캔들 분봉, 시가/고가/저가, 내 보유, 주문 (시나리오 카드 없음 — v0.9)
/// 게임 시각이 바뀔 때마다(GameController 폴링) 상세를 다시 받는다.
class StockDetailScreen extends StatefulWidget {
  const StockDetailScreen({super.key, required this.game, required this.stockId});
  final GameController game;
  final int stockId;

  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  final _detail = ValueNotifier<StockDetail?>(null);
  String? _error;
  int? _loadedTick;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGame);
    _load();
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGame);
    _detail.dispose();
    super.dispose();
  }

  void _onGame() {
    final s = widget.game.state;
    if (s != null && s.isTrading && s.tick != _loadedTick) _load();
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    final s = widget.game.state;
    _loadedTick = s?.tick;
    try {
      final data = await api.get('/sessions/${widget.game.sessionId}/stocks/${widget.stockId}') as Map<String, dynamic>;
      if (!mounted) return;
      _detail.value = StockDetail.fromJson(data);
      setState(() => _error = null);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _order(String side) async {
    final d = _detail.value;
    if (d == null) return;
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161618),
      showDragHandle: true,
      builder: (_) => OrderSheet(game: widget.game, detail: _detail, initialSide: side),
    );
    if (result == null || !mounted) return;
    showSnack(context, '${result['quantity']}주 ${result['side'] == 'BUY' ? '매수' : '매도'} 체결 · ${won(result['total'] as int)}');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.game.state!;
    final paused = state.phase == 'PAUSED';
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<StockDetail?>(
          valueListenable: _detail,
          builder: (context, d, _) {
            if (d == null) {
              return Center(child: _error == null ? const CircularProgressIndicator() : TextButton(onPressed: _load, child: Text('$_error · 다시 시도')));
            }
            final color = changeColor(d.change);
            return Column(children: [
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), children: [
                  Row(children: [
                    CircleIconButton(icon: Icons.chevron_left, onTap: () => Navigator.of(context).pop()),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.stock.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        Text('${d.stock.sector} · Day ${state.dayNo} ${d.time}', style: const TextStyle(color: AppColors.textSecondary)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  BigAmount(d.price, color: color),
                  const SizedBox(height: 8),
                  Row(children: [
                    Text('${d.change > 0 ? '▲' : d.change < 0 ? '▼' : ''} ${won(d.change.abs()).replaceAll('원', '')}',
                        style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    RateBadge(d.changeRate),
                    const SizedBox(width: 10),
                    Text('시가 ${won(d.openPrice).replaceAll('원', '')}', style: const TextStyle(color: AppColors.textSecondary)),
                  ]),
                  const SizedBox(height: 20),
                  CandleChart(prices: d.prices, times: d.times),
                  const SizedBox(height: 16),
                  _Card(
                    child: Row(children: [
                      _Stat('시가', d.openPrice, AppColors.textPrimary),
                      _Stat('고가', d.high, AppColors.up),
                      _Stat('저가', d.low, AppColors.down),
                    ]),
                  ),
                  if (d.holding != null) ...[
                    const SizedBox(height: 16),
                    _HoldingCard(holding: d.holding!, price: d.price),
                  ],
                ]),
              ),
              if (paused) Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 8), child: PausedBanner(game: widget.game)),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.surface))),
                // 매수/매도는 주문창 안에서 고른다
                child: FilledButton(onPressed: paused ? null : () => _order('BUY'), child: const Text('주문')),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20)),
        child: child,
      );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(won(value).replaceAll('원', ''), style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _HoldingCard extends StatelessWidget {
  const _HoldingCard({required this.holding, required this.price});
  final Holding holding;
  final int price;

  @override
  Widget build(BuildContext context) {
    final profit = (price - holding.avgPrice) * holding.quantity; // 평가손익 = (현재가 − 평균단가) × 수량
    final rate = (price - holding.avgPrice) / holding.avgPrice * 100;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(color: const Color(0xFF111113), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Expanded(
          child: Text('내 보유 ${holding.quantity}주 · 평균 ${won(holding.avgPrice).replaceAll('원', '')}',
              style: const TextStyle(color: AppColors.textSecondary)),
        ),
        Text('${signedWon(profit).replaceAll('원', '')} (${pct(rate)})',
            style: TextStyle(color: changeColor(profit), fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
