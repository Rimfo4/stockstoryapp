import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/market.dart';
import 'common.dart';

/// S06 주문: 시장가 즉시 체결, 수수료·공매도·소수점 없음. 수량만 입력한다 (매매 이유 없음 — v0.9)
/// 주문 가능 수량은 표시용이고, 최종 검증은 서버(v_cash / v_holdings)가 한다.
class OrderSheet extends StatefulWidget {
  const OrderSheet({super.key, required this.game, required this.detail, required this.initialSide});
  final GameController game;
  final ValueNotifier<StockDetail?> detail; // 시세가 바뀌면 예상 금액도 바뀐다
  final String initialSide; // BUY / SELL

  static const buyColor = Color(0xFFD93A42);
  static const sellColor = Color(0xFF2F6FDE);

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  late String _side = widget.initialSide;
  int _qty = 1;
  bool _busy = false;
  String? _error;

  bool get _buy => _side == 'BUY';

  int _max(StockDetail d) => _buy ? (widget.game.state!.cash ~/ d.price) : (d.holding?.quantity ?? 0);

  Future<void> _submit(StockDetail d) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await widget.game.order(side: _side, stockId: d.stock.id, quantity: _qty);
      if (mounted) Navigator.of(context).pop(r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.detail, widget.game]),
      builder: (context, _) {
        final d = widget.detail.value!;
        final cash = widget.game.state!.cash;
        final max = _max(d);
        final qty = max == 0 ? 0 : _qty.clamp(1, max);
        final sideColor = _buy ? OrderSheet.buyColor : OrderSheet.sellColor;
        final label = _buy ? '매수' : '매도';
        return Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.stock.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                    Text.rich(TextSpan(children: [
                      const TextSpan(text: '현재가 ', style: TextStyle(color: AppColors.textSecondary)),
                      TextSpan(
                        text: '${won(d.price)} ${pct(d.changeRate)}',
                        style: TextStyle(color: changeColor(d.change), fontWeight: FontWeight.w700),
                      ),
                    ])),
                  ]),
                ),
                CircleIconButton(icon: Icons.close, onTap: () => Navigator.of(context).pop()),
              ]),
              const SizedBox(height: 16),
              _SideToggle(side: _side, onChanged: (s) => setState(() {
                    _side = s;
                    _qty = 1;
                    _error = null;
                  })),
              const SizedBox(height: 12),
              const _Row(label: '주문 유형', child: Text.rich(TextSpan(children: [
                TextSpan(text: '시장가', style: TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: ' · 즉시 체결', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              ]))),
              const SizedBox(height: 16),
              const Text('수량', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Row(children: [
                _RoundButton(icon: Icons.remove, onTap: qty > 1 ? () => setState(() => _qty = qty - 1) : null),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: '$qty', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w800)),
                      const TextSpan(text: ' 주', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                    ]),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: max == 0 ? AppColors.textSecondary : AppColors.textPrimary),
                  ),
                ),
                _RoundButton(icon: Icons.add, onTap: qty < max ? () => setState(() => _qty = qty + 1) : null),
              ]),
              const SizedBox(height: 12),
              if (max == 0)
                _Blocked(buy: _buy, cash: cash, price: d.price)
              else ...[
                Row(children: [
                  for (final (i, (text, ratio)) in [('10%', 0.1), ('25%', 0.25), ('50%', 0.5), ('최대', 1.0)].indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44), padding: EdgeInsets.zero),
                        onPressed: () => setState(() => _qty = (max * ratio).floor().clamp(1, max)),
                        child: Text(text),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    _Line('예상 금액', won(qty * d.price), bold: true),
                    _Line('주문 가능 현금', won(cash)),
                    _Line('매도 가능 수량', '${d.holding?.quantity ?? 0}주'),
                  ]),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 4),
                Text(_error!, style: const TextStyle(color: AppColors.up)),
              ],
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: sideColor, foregroundColor: Colors.white),
                onPressed: max == 0 || _busy ? null : () {
                  _qty = qty;
                  _submit(d);
                },
                child: Text(max == 0 ? '$label 불가' : '$qty주 시장가 $label'),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _SideToggle extends StatelessWidget {
  const _SideToggle({required this.side, required this.onChanged});
  final String side;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(32)),
        child: Row(children: [
          for (final (value, label, color) in [('BUY', '매수', OrderSheet.buyColor), ('SELL', '매도', OrderSheet.sellColor)])
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(value),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: side == value ? color : Colors.transparent, borderRadius: BorderRadius.circular(26)),
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700, color: side == value ? Colors.white : AppColors.textSecondary)),
                ),
              ),
            ),
        ]),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [Text(label, style: const TextStyle(color: AppColors.textSecondary)), const Spacer(), child]),
      );
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          const Spacer(),
          Text(value, style: TextStyle(fontSize: bold ? 20 : 15, fontWeight: bold ? FontWeight.w800 : FontWeight.w400)),
        ]),
      );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surfaceHigh,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 64,
            height: 64,
            child: Icon(icon, size: 28, color: onTap == null ? AppColors.textSecondary : AppColors.textPrimary),
          ),
        ),
      );
}

/// 주문할 수 없는 상태: 현금 부족(매수) / 보유 없음(매도)
class _Blocked extends StatelessWidget {
  const _Blocked({required this.buy, required this.cash, required this.price});
  final bool buy;
  final int cash;
  final int price;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF2A1416),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF5A2A2E)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(buy ? '현금이 부족해 매수할 수 없어요' : '보유 수량이 없어 매도할 수 없어요',
              style: const TextStyle(color: AppColors.up, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (buy)
            Text.rich(TextSpan(children: [
              TextSpan(text: '주문 가능 현금 ${won(cash)} · 1주 ${won(price)} · '),
              TextSpan(text: '${won(price - cash)} 부족', style: const TextStyle(fontWeight: FontWeight.w800)),
            ])),
          const SizedBox(height: 4),
          Text(buy ? '보유 종목을 매도하면 현금이 생겨요' : '먼저 매수해야 매도할 수 있어요 (공매도 없음)',
              style: const TextStyle(color: AppColors.textSecondary)),
        ]),
      );
}
