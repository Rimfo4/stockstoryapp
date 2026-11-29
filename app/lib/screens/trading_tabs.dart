import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/portfolio.dart';
import '../widgets/common.dart';
import 'trading_screen.dart' show openStockDetail;

/// 장중 화면(S04) 아래 탭: S07 잔고 / S08 거래내역 / A1 상점.
/// 값은 모두 서버가 계산한 것을 받아 표시만 한다.

/// 로딩·오류 공통 표시
Widget _loadingOrError(String? error, VoidCallback retry) => Center(
      child: error == null
          ? const CircularProgressIndicator()
          : Column(mainAxisSize: MainAxisSize.min, children: [
              Text(error, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 12),
              TextButton(onPressed: retry, child: const Text('다시 시도')),
            ]),
    );

// ---------------------------------------------------------------- S07 잔고

class PortfolioTab extends StatefulWidget {
  const PortfolioTab({super.key, required this.game});
  final GameController game;

  @override
  State<PortfolioTab> createState() => _PortfolioTabState();
}

class _PortfolioTabState extends State<PortfolioTab> {
  Portfolio? _data;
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
    super.dispose();
  }

  // 게임 시각(tick)이 바뀌면 평가금액도 바뀌므로 다시 받는다
  void _onGame() {
    final s = widget.game.state;
    if (s != null && s.isTrading && s.tick != _loadedTick) _load();
  }

  Future<void> _load() async {
    _loadedTick = widget.game.state?.tick;
    try {
      final data = await api.get('/sessions/${widget.game.sessionId}/portfolio') as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _data = Portfolio.fromJson(data);
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _data;
    if (p == null) return _loadingOrError(_error, _load);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(28)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('총자산', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
              const SizedBox(height: 8),
              BigAmount(p.totalAsset, fontSize: 40),
              const SizedBox(height: 8),
              Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(signedWon(p.profit),
                    style: TextStyle(color: changeColor(p.profit), fontSize: 17, fontWeight: FontWeight.w700)),
                RateBadge(p.profitRate),
                Text('시작 자금 ${won(p.startFund)} 대비', style: const TextStyle(color: AppColors.textSecondary)),
              ]),
              const Divider(height: 32, color: AppColors.surfaceHigh),
              _KeyValue('현금', won(p.cash)),
              const SizedBox(height: 8),
              _KeyValue('평가금액', won(p.holdingsValue)),
            ]),
          ),
          const SizedBox(height: 20),
          const Text('보유 종목', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (p.holdings.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('보유한 종목이 없어요', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
            ),
          for (final h in p.holdings) _HoldingRow(h: h, onTap: () => openStockDetail(context, widget.game, h.stockId)),
        ],
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ]);
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({required this.h, required this.onTap});
  final PortfolioHolding h;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surface))),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(h.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${h.quantity}주 · 평균 ${won(h.avgPrice)}', style: const TextStyle(color: AppColors.textSecondary)),
              ]),
            ),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(won(h.evalAmount), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${signedWon(h.profit)} (${pct(h.profitRate)})', style: TextStyle(color: changeColor(h.profit))),
            ]),
          ]),
        ),
      );
}

// ---------------------------------------------------------------- S08 거래내역

class TransactionsTab extends StatefulWidget {
  const TransactionsTab({super.key, required this.game});
  final GameController game;

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  static const _filters = [(null, '전체'), ('BUY', '매수'), ('SELL', '매도'), ('ITEM', '아이템')];

  String? _type;
  List<TxRecord>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.get('/sessions/${widget.game.sessionId}/transactions', query: {'type': _type}) as Map<String, dynamic>;
      final rows = [for (final t in (data['transactions'] as List).cast<Map<String, dynamic>>()) TxRecord.fromJson(t)];
      if (mounted) {
        setState(() {
          _rows = rows;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _select(String? type) {
    setState(() {
      _type = type;
      _rows = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Column(children: [
      SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          children: [
            for (final (type, label) in _filters)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(label), selected: _type == type, onSelected: (_) => _select(type)),
              ),
          ],
        ),
      ),
      Expanded(
        child: rows == null
            ? _loadingOrError(_error, _load)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  children: [
                    if (rows.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('거래 내역이 없어요', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    // 최신 거래부터 오므로 일차가 바뀌는 곳에 머리글을 넣는다
                    for (var i = 0; i < rows.length; i++) ...[
                      if (i == 0 || rows[i - 1].dayNo != rows[i].dayNo)
                        Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 4),
                          child: Text('Day ${rows[i].dayNo}',
                              style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                        ),
                      _TxRow(rows[i]),
                    ],
                  ],
                ),
              ),
      ),
    ]);
  }
}

class _TxRow extends StatelessWidget {
  const _TxRow(this.t);
  final TxRecord t;

  @override
  Widget build(BuildContext context) {
    final typeColor = switch (t.type) { 'BUY' => AppColors.up, 'SELL' => AppColors.down, _ => AppColors.primary };
    final detail = t.type == 'ITEM' ? '${t.itemName} → ${t.stockName}' : '${t.stockName} ${t.quantity}주 · ${won(t.unitPrice!)}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surface))),
      child: Row(children: [
        Container(
          width: 56,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(color: typeColor.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(8)),
          child: Text(t.typeLabel, textAlign: TextAlign.center, style: TextStyle(color: typeColor, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(detail, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(t.time, style: const TextStyle(color: AppColors.textSecondary)),
          ]),
        ),
        Text(signedWon(t.amount), style: TextStyle(color: changeColor(t.amount), fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- A1 상점

class ShopTab extends StatefulWidget {
  const ShopTab({super.key, required this.game});
  final GameController game;

  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  List<ShopItem>? _items;
  int _rebirth = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.get('/shop/items') as Map<String, dynamic>;
      final items = [for (final i in (data['items'] as List).cast<Map<String, dynamic>>()) ShopItem.fromJson(i)];
      if (mounted) {
        setState(() {
          _items = items;
          _rebirth = data['rebirth_count'] as int;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  // 대상 종목을 고른 뒤 구매. 장중(PLAYING)에만 가능하고 최종 검증은 서버가 한다
  Future<void> _buy(ShopItem item) async {
    final stockId = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF161618),
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _TargetSheet(game: widget.game, item: item),
    );
    if (stockId == null || !mounted) return;
    try {
      final r = await widget.game.purchaseItem(itemId: item.id, stockId: stockId);
      final stock = r['stock'] as Map<String, dynamic>;
      if (mounted) showSnack(context, '${item.name} 적용 · ${stock['name']} ${won(stock['price'] as int)}');
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    if (items == null) return _loadingOrError(_error, _load);
    return ListenableBuilder(
      listenable: widget.game,
      builder: (context, _) {
        final s = widget.game.state!;
        final playing = s.phase == 'PLAYING';
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          children: [
            Row(children: [
              const Text('상점', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(width: 10),
              RebirthBadge(_rebirth),
              const Spacer(),
              Text('현금 ${won(s.cash)}', style: const TextStyle(color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 6),
            const Text('고른 종목의 가격에 바로 반영되고, 오늘 장 마감까지 유지돼요',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 16),
            for (final item in items)
              _ItemCard(
                item: item,
                // 잠김 · 정지 중 · 현금 부족이면 구매 버튼을 막는다 (서버도 같은 기준으로 거부)
                onBuy: item.locked || !playing || item.price > s.cash ? null : () => _buy(item),
                blockedReason: item.locked
                    ? '환생 ${item.requiredRebirth}회 필요'
                    : !playing
                        ? '장중에만 살 수 있어요'
                        : item.price > s.cash
                            ? '현금 부족'
                            : null,
              ),
          ],
        );
      },
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onBuy, required this.blockedReason});
  final ShopItem item;
  final VoidCallback? onBuy;
  final String? blockedReason;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.surfaceHigh,
            child: item.locked
                ? const Icon(Icons.lock_outline, color: AppColors.textSecondary)
                : Text(pct(item.effectPct).replaceAll('.00', ''),
                    style: TextStyle(color: changeColor(item.effectPct), fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(item.description, style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Text(won(item.price), style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            SizedBox(
              width: 76,
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(76, 44), padding: EdgeInsets.zero),
                onPressed: onBuy,
                child: const Text('구매'),
              ),
            ),
            if (blockedReason != null) ...[
              const SizedBox(height: 6),
              Text(blockedReason!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            ],
          ]),
        ]),
      );
}

/// 아이템을 적용할 종목 선택 (오늘 시세 목록에서)
class _TargetSheet extends StatelessWidget {
  const _TargetSheet({required this.game, required this.item});
  final GameController game;
  final ShopItem item;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text('${item.name}을(를) 쓸 종목', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            Flexible(
              child: ListView(shrinkWrap: true, children: [
                for (final q in game.quotes)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    title: Text(q.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(q.stock.sector, style: const TextStyle(color: AppColors.textSecondary)),
                    trailing: Text(won(q.price), style: TextStyle(color: changeColor(q.change), fontWeight: FontWeight.w700)),
                    onTap: () => Navigator.of(context).pop(q.id),
                  ),
              ]),
            ),
          ]),
        ),
      );
}
