import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/game_state.dart';

void showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// 수익률·등락률 배지: "+5.60%" (상승 빨강 / 하락 파랑 배경)
class RateBadge extends StatelessWidget {
  const RateBadge(this.rate, {super.key, this.fontSize = 16});
  final num rate;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final bg = rate == 0 ? AppColors.surfaceHigh : changeColor(rate);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        pct(rate),
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: rate == 0 ? AppColors.textPrimary : AppColors.onPrimary),
      ),
    );
  }
}

/// "환생 N회" 초록 배지
class RebirthBadge extends StatelessWidget {
  const RebirthBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: AppColors.success, borderRadius: BorderRadius.circular(20)),
        child: Text('환생 $count회', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800)),
      );
}

/// 7일 진행 막대: 지난 날 = 보라, 오늘 = 흐린 보라, 남은 날 = 회색
class DayProgress extends StatelessWidget {
  const DayProgress({super.key, required this.dayNo, this.totalDays = 7});
  final int dayNo;
  final int totalDays;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var d = 1; d <= totalDays; d++) ...[
            if (d > 1) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: d < dayNo
                      ? AppColors.primary
                      : d == dayNo
                          ? AppColors.primary.withValues(alpha: 0.45)
                          : AppColors.surfaceHigh,
                ),
              ),
            ),
          ],
        ],
      );
}

/// 알약 모양 2~3칸 전환 탭 (로그인/회원가입, 매수/매도 등)
class PillToggle extends StatelessWidget {
  const PillToggle({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(32)),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: i == index ? AppColors.primaryDim : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: i == index ? AppColors.textPrimary : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// 위에 작은 이름표가 붙은 입력칸
class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          const SizedBox(height: 8),
          child,
        ],
      );
}

/// 닉네임 첫 글자 동그라미 (와이어프레임의 회색 아바타 자리)
class Avatar extends StatelessWidget {
  const Avatar(this.nickname, {super.key, this.size = 40});
  final String nickname;
  final double size;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: size / 2,
        backgroundColor: AppColors.surfaceHigh,
        child: Text(
          nickname.isEmpty ? '' : nickname.characters.first,
          style: TextStyle(fontSize: size * 0.4, fontWeight: FontWeight.w700, color: AppColors.textSecondary),
        ),
      );
}

/// 큰 금액 "26,400 원"
class BigAmount extends StatelessWidget {
  const BigAmount(this.amount, {super.key, this.fontSize = 52, this.color = AppColors.textPrimary});
  final int amount;
  final double fontSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = won(amount);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: text.substring(0, text.length - 1), style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800)),
        TextSpan(text: ' 원', style: TextStyle(fontSize: fontSize * 0.5, fontWeight: FontWeight.w700)),
      ]),
      style: TextStyle(color: color, height: 1.1),
    );
  }
}

/// 동그란 아이콘 버튼 (뒤로, 닫기)
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onTap, this.size = 52});
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, color: AppColors.textPrimary)),
        ),
      );
}

/// "Day 3 / 7" 보라 알약
class DayPill extends StatelessWidget {
  const DayPill({super.key, required this.dayNo, this.compact = false});
  final int dayNo;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 16, vertical: compact ? 8 : 6),
        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
        child: Text(
          compact ? 'Day $dayNo/${GameState.totalDays}' : 'Day $dayNo / ${GameState.totalDays}',
          style: const TextStyle(color: AppColors.onPrimary, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      );
}
