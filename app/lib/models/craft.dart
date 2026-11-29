/// 종목 마스터 (#24) / 내 창작 종목 (#25)
class CraftStock {
  CraftStock({
    required this.id,
    required this.name,
    required this.sector,
    required this.basePrice,
    required this.volatility,
    required this.isCustom,
  });

  factory CraftStock.fromJson(Map<String, dynamic> j) => CraftStock(
        id: j['stock_id'] as int,
        name: j['name'] as String,
        sector: j['sector'] as String,
        basePrice: j['base_price'] as int,
        volatility: j['volatility'] as String,
        isCustom: j['is_custom'] as bool,
      );

  final int id;
  final String name;
  final String sector;
  final int basePrice;
  final String volatility; // LOW / MID / HIGH
  final bool isCustom;
}

/// 내 창작 시나리오 (#25). 영향 대상·영향률은 작성자 본인에게만 온다
class CraftScenario {
  CraftScenario({
    required this.id,
    required this.dayNo,
    required this.title,
    required this.description,
    required this.difficulty,
    required this.sector,
    required this.stockId,
    required this.impactPct,
  });

  factory CraftScenario.fromJson(Map<String, dynamic> j) => CraftScenario(
        id: j['scenario_id'] as int,
        dayNo: j['day_no'] as int,
        title: j['title'] as String,
        description: j['description'] as String,
        difficulty: j['difficulty'] as int,
        sector: j['sector'] as String?,
        stockId: j['stock_id'] as int?,
        impactPct: j['impact_pct'] as num,
      );

  final int id;
  final int dayNo;
  final String title;
  final String description;
  final int difficulty;
  final String? sector; // 업종 대상
  final int? stockId; // 종목 대상 (둘 다 null = 시장 전체)
  final num impactPct;
}

/// 내 창작물 (#25)
class MyCraft {
  MyCraft({required this.unlocked, required this.stocks, required this.scenarios});

  factory MyCraft.fromJson(Map<String, dynamic> j) => MyCraft(
        unlocked: j['craft_unlocked'] as bool,
        stocks: [for (final s in (j['stocks'] as List).cast<Map<String, dynamic>>()) CraftStock.fromJson(s)],
        scenarios: [for (final s in (j['scenarios'] as List).cast<Map<String, dynamic>>()) CraftScenario.fromJson(s)],
      );

  final bool unlocked;
  final List<CraftStock> stocks;
  final List<CraftScenario> scenarios;
}
