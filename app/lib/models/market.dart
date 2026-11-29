/// 시나리오 후보 (#12). 영향 대상·영향률은 어떤 응답에도 오지 않는다 (v0.9).
class Scenario {
  Scenario({required this.id, required this.title, required this.description, required this.difficulty, required this.isCustom});

  factory Scenario.fromJson(Map<String, dynamic> j) => Scenario(
        id: j['scenario_id'] as int,
        title: j['title'] as String,
        description: j['description'] as String,
        difficulty: j['difficulty'] as int,
        isCustom: j['is_custom'] as bool,
      );

  final int id;
  final String title;
  final String description;
  final int difficulty; // 1~3
  final bool isCustom; // 내가 만든 시나리오 (쓰면 그 판은 랭킹 제외)

  String get stars => '★' * difficulty + '☆' * (3 - difficulty);
}

/// 종목 기본 정보 (#14, #15 의 stock)
class StockInfo {
  StockInfo({required this.id, required this.name, required this.sector, required this.volatility, required this.isCustom});

  factory StockInfo.fromJson(Map<String, dynamic> j) => StockInfo(
        id: j['stock_id'] as int,
        name: j['name'] as String,
        sector: j['sector'] as String,
        volatility: j['volatility'] as String,
        isCustom: j['is_custom'] as bool,
      );

  final int id;
  final String name;
  final String sector;
  final String volatility; // LOW / MID / HIGH
  final bool isCustom;
}

/// 시세 한 줄 (#14 stocks[]). 등락은 그날 시가 대비
class StockQuote {
  StockQuote({required this.stock, required this.price, required this.change, required this.changeRate});

  factory StockQuote.fromJson(Map<String, dynamic> j) => StockQuote(
        stock: StockInfo.fromJson(j),
        price: j['price'] as int,
        change: j['change'] as int,
        changeRate: j['change_rate'] as num,
      );

  final StockInfo stock;
  final int price;
  final int change;
  final num changeRate;

  int get id => stock.id;
  String get name => stock.name;
}

class Holding {
  const Holding(this.quantity, this.avgPrice);
  final int quantity;
  final int avgPrice;
}

/// 종목 상세 + 5분봉 (#15). 현재 tick 까지의 가격만 온다.
class StockDetail {
  StockDetail({
    required this.stock,
    required this.time,
    required this.price,
    required this.openPrice,
    required this.high,
    required this.low,
    required this.changeRate,
    required this.holding,
    required this.prices,
    required this.times,
  });

  factory StockDetail.fromJson(Map<String, dynamic> j) {
    final h = j['holding'] as Map<String, dynamic>?;
    final candles = (j['candles'] as List).cast<Map<String, dynamic>>();
    return StockDetail(
      stock: StockInfo.fromJson(j['stock'] as Map<String, dynamic>),
      time: j['time'] as String,
      price: j['price'] as int,
      openPrice: j['open_price'] as int,
      high: j['high'] as int,
      low: j['low'] as int,
      changeRate: j['change_rate'] as num,
      holding: h == null ? null : Holding(h['quantity'] as int, h['avg_price'] as int),
      prices: [for (final c in candles) c['price'] as int],
      times: [for (final c in candles) c['time'] as String],
    );
  }

  final StockInfo stock;
  final String time;
  final int price;
  final int openPrice; // 그날 시가 = 전날 종가
  final int high;
  final int low;
  final num changeRate;
  final Holding? holding;
  final List<int> prices; // 09:00 부터 5분 단위
  final List<String> times; // prices 와 같은 순서의 "HH:MM"

  int get change => price - openPrice;
}
