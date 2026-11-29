import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';

/// 간이 캔들 1개. 가격은 5분마다 1개라 시가 = 직전 5분 가격, 종가 = 이번 5분 가격 (꼬리 없음)
class Candle {
  const Candle(this.open, this.close);
  final int open;
  final int close;
  bool get isUp => close >= open;
}

List<Candle> toCandles(List<int> prices) => [
      for (var i = 0; i < prices.length; i++) Candle(i == 0 ? prices[0] : prices[i - 1], prices[i]),
    ];

/// S05 분봉 차트: 간이 캔들 + 현재가 선 + 고가/저가 눈금 + 시간 축
class CandleChart extends StatelessWidget {
  const CandleChart({super.key, required this.prices, required this.times});
  final List<int> prices;
  final List<String> times;

  @override
  Widget build(BuildContext context) {
    final mid = times.length ~/ 2;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0E0E10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.surfaceHigh),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Text('분봉 · 5분', style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('${times.first} – ${times.last}', style: const TextStyle(color: AppColors.textSecondary)),
          ]),
          const SizedBox(height: 12),
          SizedBox(height: 300, child: CustomPaint(size: Size.infinite, painter: _CandlePainter(toCandles(prices)))),
          const SizedBox(height: 8),
          DefaultTextStyle(
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            child: Padding(
              padding: const EdgeInsets.only(right: _CandlePainter.axisWidth),
              child: Row(children: [
                Text(times.first),
                const Spacer(),
                if (times.length > 2) Text(times[mid]),
                const Spacer(),
                if (times.length > 1) Text(times.last),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter(this.candles);
  final List<Candle> candles;

  static const axisWidth = 64.0; // 오른쪽 가격 눈금 자리
  static const _minSlots = 24; // 봉이 적을 때 너무 굵어지지 않게

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;
    final chartW = size.width - axisWidth;
    final values = candles.expand((c) => [c.open, c.close]);
    final hi = values.reduce(math.max);
    final lo = values.reduce(math.min);
    final range = math.max(hi - lo, 1);
    const padY = 12.0;
    double y(int price) => padY + (hi - price) / range * (size.height - padY * 2);

    // 가로 보조선 4줄
    final grid = Paint()
      ..color = AppColors.surfaceHigh
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final gy = padY + (size.height - padY * 2) * i / 3;
      for (var x = 0.0; x < chartW; x += 8) {
        canvas.drawLine(Offset(x, gy), Offset(x + 4, gy), grid);
      }
    }

    final slot = chartW / math.max(candles.length, _minSlots);
    final bodyW = math.max(slot * 0.6, 2.0);
    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final cx = slot * i + slot / 2;
      final top = y(math.max(c.open, c.close));
      final bottom = math.max(y(math.min(c.open, c.close)), top + 2); // 보합도 얇게 보이도록
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(cx - bodyW / 2, top, cx + bodyW / 2, bottom), const Radius.circular(1.5)),
        Paint()..color = c.isUp ? AppColors.up : AppColors.down,
      );
    }

    // 현재가 선 + 오른쪽 가격표
    final last = candles.last.close;
    final ly = y(last);
    canvas.drawLine(Offset(0, ly), Offset(chartW, ly), Paint()
      ..color = AppColors.up.withValues(alpha: 0.7)
      ..strokeWidth = 1);
    final tag = _text(_comma(last), const TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w800, fontSize: 12));
    final tagRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(chartW + 4, ly - tag.height / 2 - 4, tag.width + 12, tag.height + 8),
      const Radius.circular(6),
    );
    final open = candles.first.open;
    canvas.drawRRect(tagRect, Paint()..color = last > open ? AppColors.up : last < open ? AppColors.down : AppColors.textSecondary);
    tag.paint(canvas, Offset(chartW + 10, ly - tag.height / 2));

    // 최고·최저 눈금 (현재가 표와 겹치면 생략)
    const axisStyle = TextStyle(color: AppColors.textSecondary, fontSize: 12);
    for (final (price, py) in [(hi, y(hi)), (lo, y(lo))]) {
      if ((py - ly).abs() < 20) continue;
      final t = _text(_comma(price), axisStyle);
      t.paint(canvas, Offset(chartW + 8, py - t.height / 2));
    }
  }

  TextPainter _text(String s, TextStyle style) => TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();

  String _comma(int n) => won(n).replaceAll('원', '');

  @override
  bool shouldRepaint(_CandlePainter old) => old.candles.length != candles.length || old.candles.last.close != candles.last.close;
}
