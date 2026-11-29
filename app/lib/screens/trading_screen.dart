import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../core/game_controller.dart';
import '../core/theme.dart';
import '../models/game_state.dart';
import '../models/market.dart';
import '../widgets/common.dart';
import 'stock_detail_screen.dart';

/// S04 장중 화면: 위쪽 시계 막대 + 아래 탭(시세 / 잔고 / 거래내역 / 상점)
class TradingScreen extends StatefulWidget {
  const TradingScreen({super.key, required this.game});
  final GameController game;

  @override
  State<TradingScreen> createState() => _TradingScreenState();
}

class _TradingScreenState extends State<TradingScreen> {
  int _tab = 0;

  static const _tabs = [
    (Icons.trending_up, '시세'),
    (Icons.account_balance_wallet_outlined, '잔고'),
    (Icons.format_list_bulleted, '거래내역'),
    (Icons.shopping_bag_outlined, '상점'),
  ];

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return Column(
      children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 8), child: ClockBar(game: game)),
        Expanded(
          child: switch (_tab) {
            0 => _MarketTab(game: game),
            // 잔고·거래내역·상점(S07·S08·A1)은 ⑤단계에서 연결
            _ => Center(child: Text('${_tabs[_tab].$2} 화면은 준비 중이에요', style: const TextStyle(color: AppColors.textSecondary))),
          },
        ),
        if (game.state!.phase == 'PAUSED') Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: PausedBanner(game: game)),
        NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          backgroundColor: const Color(0xFF111113),
          indicatorColor: AppColors.primaryDim,
          destinations: [for (final (icon, label) in _tabs) NavigationDestination(icon: Icon(icon), label: label)],
        ),
      ],
    );
  }
}

/// 시세 탭: 총자산 카드 + 오늘의 시나리오(제목만) + 종목 목록
class _MarketTab extends StatelessWidget {
  const _MarketTab({required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final s = game.state!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      children: [
        _AssetCard(state: s),
        const SizedBox(height: 12),
        if (s.scenarioTitle != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.surfaceHigh)),
            child: Row(children: [
              const Text('오늘의 시나리오', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
              const SizedBox(width: 12),
              Expanded(child: Text(s.scenarioTitle!, style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            ]),
          ),
        const SizedBox(height: 16),
        const Row(children: [
          Expanded(child: Text('종목', style: TextStyle(color: AppColors.textSecondary))),
          Text('현재가', style: TextStyle(color: AppColors.textSecondary)),
          SizedBox(width: 44),
          SizedBox(width: 80, child: Text('시가 대비', textAlign: TextAlign.right, style: TextStyle(color: AppColors.textSecondary))),
        ]),
        for (final q in game.quotes) _QuoteRow(quote: q, onTap: () => openStockDetail(context, game, q.id)),
      ],
    );
  }
}

void openStockDetail(BuildContext context, GameController game, int stockId) {
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => StockDetailScreen(game: game, stockId: stockId)));
}

class _AssetCard extends StatelessWidget {
  const _AssetCard({required this.state});
  final GameState state;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(28)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('총자산', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
            const SizedBox(height: 8),
            BigAmount(state.totalAsset, fontSize: 44),
            const SizedBox(height: 8),
            Row(children: [
              Text(signedWon(state.profit).replaceAll('원', ''),
                  style: TextStyle(color: changeColor(state.profit), fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              RateBadge(state.profitRate),
            ]),
            const Divider(height: 32, color: AppColors.surfaceHigh),
            Row(children: [
              const Text('현금', style: TextStyle(color: AppColors.textSecondary)),
              const Spacer(),
              Text(won(state.cash).replaceAll('원', '')),
              const SizedBox(width: 32),
              const Text('평가금액', style: TextStyle(color: AppColors.textSecondary)),
              const Spacer(),
              Text(won(state.holdingsValue).replaceAll('원', '')),
            ]),
          ],
        ),
      );
}

class _QuoteRow extends StatelessWidget {
  const _QuoteRow({required this.quote, required this.onTap});
  final StockQuote quote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = changeColor(quote.change);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surface))),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(quote.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(quote.stock.isCustom ? '${quote.stock.sector} · 내 창작' : quote.stock.sector,
                  style: const TextStyle(color: AppColors.textSecondary)),
            ]),
          ),
          Text(won(quote.price).replaceAll('원', ''), style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(width: 16),
          Container(
            width: 92,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: quote.change == 0 ? AppColors.surfaceHigh : color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(pct(quote.changeRate),
                textAlign: TextAlign.center, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}

/// 시계 막대: Day · 게임 시각 · 09:00~15:30 진행 · 일시정지/재개 버튼
class ClockBar extends StatelessWidget {
  const ClockBar({super.key, required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) {
    final s = game.state!;
    final paused = s.phase == 'PAUSED';
    return Row(children: [
      DayPill(dayNo: s.dayNo, compact: true),
      const SizedBox(width: 14),
      Text(s.time, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: s.tick / GameState.closeTick,
              minHeight: 8,
              backgroundColor: AppColors.surfaceHigh,
              color: paused ? AppColors.textSecondary : AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Row(children: [
            const Text('09:00', style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
            const Spacer(),
            Text(paused ? '정지됨' : '15:30 자동 마감', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
          ]),
        ]),
      ),
      const SizedBox(width: 14),
      Material(
        color: paused ? AppColors.textPrimary : AppColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => paused ? _resume(context, game) : _pause(context, game),
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded, color: paused ? Colors.black : AppColors.textPrimary),
          ),
        ),
      ),
    ]);
  }
}

Future<void> _resume(BuildContext context, GameController game) async {
  try {
    await game.resume();
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message);
  }
}

// 일시정지 → A3 메뉴 (계속하기 / 저장하고 홈으로 / 게임 포기)
Future<void> _pause(BuildContext context, GameController game) async {
  try {
    await game.pause();
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message);
    return;
  }
  if (!context.mounted) return;
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: const Color(0xFF161618),
    showDragHandle: true,
    isScrollControlled: true, // 화면이 낮아도 '게임 포기'까지 보이게
    builder: (_) => _PauseSheet(state: game.state!),
  );
  if (!context.mounted) return;
  switch (choice) {
    case 'resume':
      await _resume(context, game);
    case 'home':
      Navigator.of(context).pop(); // 이미 정지 상태라 그대로 저장됨
    case 'abandon':
      final sure = await showDialog<bool>(context: context, builder: (_) => const _AbandonDialog());
      if (sure != true || !context.mounted) return;
      try {
        await game.abandon();
        if (context.mounted) Navigator.of(context).pop();
      } on ApiException catch (e) {
        if (context.mounted) showSnack(context, e.message);
      }
  }
}

class _PauseSheet extends StatelessWidget {
  const _PauseSheet({required this.state});
  final GameState state;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(
            child: CircleAvatar(radius: 32, backgroundColor: AppColors.surfaceHigh, child: Icon(Icons.pause_rounded, size: 32, color: AppColors.textPrimary)),
          ),
          const SizedBox(height: 16),
          const Text('일시정지', textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Day ${state.dayNo} · ${state.time}에서 시간이 멈췄어요',
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          const _InfoBox(text: '정지 중에는 주문할 수 없어요'),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.of(context).pop('resume'), child: const Text('계속하기')),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => Navigator.of(context).pop('home'), child: const Text('저장하고 홈으로')),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop('abandon'),
            child: const Text('게임 포기', style: TextStyle(color: AppColors.up, fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFF221F33), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.error_outline, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(text),
        ]),
      );
}

class _AbandonDialog extends StatelessWidget {
  const _AbandonDialog();

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('게임을 포기할까요?', textAlign: TextAlign.center),
        content: const Text('포기한 게임은 이어할 수 없고\n랭킹에도 반영되지 않아요.',
            textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.5)),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.surfaceHigh, foregroundColor: AppColors.textPrimary),
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('취소'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('포기'),
              ),
            ),
          ]),
        ],
      );
}

/// 정지 중 주문 차단 안내 (S04 아래, S05 주문 버튼 위)
class PausedBanner extends StatelessWidget {
  const PausedBanner({super.key, required this.game});
  final GameController game;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
        decoration: BoxDecoration(color: const Color(0xFFF2F2F2), borderRadius: BorderRadius.circular(28)),
        child: Row(children: [
          const Icon(Icons.pause, color: Colors.black),
          const SizedBox(width: 12),
          const Expanded(child: Text('일시정지 중에는 주문할 수 없어요', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700))),
          TextButton(
            onPressed: () => _resume(context, game),
            child: const Text('재개',
                style: TextStyle(color: Color(0xFF5B4FD0), fontWeight: FontWeight.w800, decoration: TextDecoration.underline)),
          ),
        ]),
      );
}
