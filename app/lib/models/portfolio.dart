/// 잔고 (#17). 평가·손익은 서버가 계산한 값을 그대로 쓴다
class Portfolio {
  Portfolio({
    required this.startFund,
    required this.cash,
    required this.holdingsValue,
    required this.totalAsset,
    required this.profit,
    required this.profitRate,
    required this.holdings,
  });

  factory Portfolio.fromJson(Map<String, dynamic> j) => Portfolio(
        startFund: j['start_fund'] as int,
        cash: j['cash'] as int,
        holdingsValue: j['holdings_value'] as int,
        totalAsset: j['total_asset'] as int,
        profit: j['profit'] as int,
        profitRate: j['profit_rate'] as num,
        holdings: [for (final h in (j['holdings'] as List).cast<Map<String, dynamic>>()) PortfolioHolding.fromJson(h)],
      );

  final int startFund;
  final int cash;
  final int holdingsValue;
  final int totalAsset;
  final int profit;
  final num profitRate;
  final List<PortfolioHolding> holdings;
}

class PortfolioHolding {
  PortfolioHolding({
    required this.stockId,
    required this.name,
    required this.sector,
    required this.quantity,
    required this.avgPrice,
    required this.currentPrice,
    required this.evalAmount,
    required this.profit,
    required this.profitRate,
  });

  factory PortfolioHolding.fromJson(Map<String, dynamic> j) => PortfolioHolding(
        stockId: j['stock_id'] as int,
        name: j['name'] as String,
        sector: j['sector'] as String,
        quantity: j['quantity'] as int,
        avgPrice: j['avg_price'] as int,
        currentPrice: j['current_price'] as int,
        evalAmount: j['eval_amount'] as int,
        profit: j['profit'] as int,
        profitRate: j['profit_rate'] as num,
      );

  final int stockId;
  final String name;
  final String sector;
  final int quantity;
  final int avgPrice;
  final int currentPrice;
  final int evalAmount;
  final int profit;
  final num profitRate;
}

/// 거래 내역 한 줄 (#18). amount = 현금 변화 (매도 +, 매수·아이템 −)
class TxRecord {
  TxRecord({
    required this.id,
    required this.type,
    required this.stockName,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.amount,
    required this.dayNo,
    required this.time,
  });

  factory TxRecord.fromJson(Map<String, dynamic> j) => TxRecord(
        id: j['tx_id'] as int,
        type: j['type'] as String,
        stockName: j['stock_name'] as String,
        itemName: j['item_name'] as String?,
        quantity: j['quantity'] as int,
        unitPrice: j['unit_price'] as int?,
        amount: j['amount'] as int,
        dayNo: j['day_no'] as int,
        time: j['time'] as String,
      );

  final int id;
  final String type; // BUY / SELL / ITEM
  final String stockName; // 아이템이면 효과를 받은 종목
  final String? itemName;
  final int quantity;
  final int? unitPrice; // 아이템은 null
  final int amount;
  final int dayNo;
  final String time;

  String get typeLabel => switch (type) { 'BUY' => '매수', 'SELL' => '매도', _ => '아이템' };
}

/// 상점 아이템 (#21)
class ShopItem {
  ShopItem({
    required this.id,
    required this.name,
    required this.description,
    required this.effectPct,
    required this.price,
    required this.requiredRebirth,
    required this.locked,
  });

  factory ShopItem.fromJson(Map<String, dynamic> j) => ShopItem(
        id: j['item_id'] as int,
        name: j['name'] as String,
        description: j['description'] as String,
        effectPct: j['effect_pct'] as num,
        price: j['price'] as int,
        requiredRebirth: j['required_rebirth'] as int,
        locked: j['locked'] as bool,
      );

  final int id;
  final String name;
  final String description;
  final num effectPct; // 대상 종목 가격에 더해지는 % (당일 마감까지)
  final int price;
  final int requiredRebirth; // 0 = 일반
  final bool locked;
}
