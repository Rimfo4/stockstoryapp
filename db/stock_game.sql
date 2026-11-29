-- =====================================================================
-- 시나리오 가상 주식 게임 DB 샘플
-- DBMS : MySQL 8.0.16 이상 (CHECK 제약, 윈도 함수 사용)
-- 구성 : 테이블 7개 + 뷰 4개 + 샘플 데이터
-- 변경(v0.5): transactions.reason(매매 이유) 컬럼 삭제
-- 변경(v0.6): 쓰지 않는 users.created_at, transactions.created_at, v_user_rebirth.nickname 삭제
-- =====================================================================

DROP DATABASE IF EXISTS stock_game;
CREATE DATABASE stock_game DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE stock_game;

-- ---------------------------------------------------------------------
-- 1. users : 회원
-- ---------------------------------------------------------------------
CREATE TABLE users (
  user_id       INT          NOT NULL AUTO_INCREMENT,
  email         VARCHAR(100) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  nickname      VARCHAR(20)  NOT NULL,
  PRIMARY KEY (user_id),
  UNIQUE KEY uq_users_email (email),
  UNIQUE KEY uq_users_nickname (nickname)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. stocks : 종목 (created_by NULL = 기본 종목, 값 있음 = 사용자 창작 종목)
-- ---------------------------------------------------------------------
CREATE TABLE stocks (
  stock_id   INT          NOT NULL AUTO_INCREMENT,
  name       VARCHAR(30)  NOT NULL,
  sector     VARCHAR(20)  NOT NULL,
  base_price INT          NOT NULL,
  volatility ENUM('LOW','MID','HIGH') NOT NULL,
  created_by INT          NULL,
  PRIMARY KEY (stock_id),
  UNIQUE KEY uq_stocks_name (name),
  CONSTRAINT fk_stocks_creator FOREIGN KEY (created_by) REFERENCES users (user_id),
  CONSTRAINT ck_stocks_price  CHECK (base_price BETWEEN 1000 AND 500000)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. scenarios : 일차별 시나리오 후보 = 주가 변동 요인 (created_by NULL = 기본 시나리오)
--    영향 대상: sector, stock_id 둘 다 NULL = 시장 전체 / sector만 = 업종 / stock_id만 = 종목
--    impact_pct: 선택한 날 장중에 대상 종목에 반영되는 변동률 %
--    sector, stock_id, impact_pct는 서버의 가격 계산에만 쓰고 플레이어에게는 공개하지 않음
-- ---------------------------------------------------------------------
CREATE TABLE scenarios (
  scenario_id INT          NOT NULL AUTO_INCREMENT,
  day_no      TINYINT      NOT NULL,
  title       VARCHAR(50)  NOT NULL,
  description VARCHAR(300) NOT NULL,
  difficulty  TINYINT      NOT NULL,
  sector      VARCHAR(20)  NULL,
  stock_id    INT          NULL,
  impact_pct  DECIMAL(5,2) NOT NULL,
  created_by  INT          NULL,
  PRIMARY KEY (scenario_id),
  -- session_days 복합 FK의 대상: "그 일차의 후보만 선택 가능"을 DB가 보장
  UNIQUE KEY uq_scenarios_id_day (scenario_id, day_no),
  CONSTRAINT fk_scenarios_stock   FOREIGN KEY (stock_id)   REFERENCES stocks (stock_id),
  CONSTRAINT fk_scenarios_creator FOREIGN KEY (created_by) REFERENCES users (user_id),
  CONSTRAINT ck_scenarios_day    CHECK (day_no BETWEEN 1 AND 7),
  CONSTRAINT ck_scenarios_diff   CHECK (difficulty BETWEEN 1 AND 3),
  CONSTRAINT ck_scenarios_target CHECK (sector IS NULL OR stock_id IS NULL),
  CONSTRAINT ck_scenarios_impact CHECK (impact_pct BETWEEN -30 AND 30)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. items : 상점 아이템 (required_rebirth 0 = 일반, N = 환생 N회 이상 구매 가능)
-- ---------------------------------------------------------------------
CREATE TABLE items (
  item_id          INT          NOT NULL AUTO_INCREMENT,
  name             VARCHAR(30)  NOT NULL,
  description      VARCHAR(200) NOT NULL,
  effect_pct       DECIMAL(5,2) NOT NULL,
  price            INT          NOT NULL,
  required_rebirth INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (item_id),
  UNIQUE KEY uq_items_name (name),
  CONSTRAINT ck_items_price   CHECK (price > 0),
  CONSTRAINT ck_items_rebirth CHECK (required_rebirth >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. game_sessions : 게임 한 판
--    FINISHED = 7일차까지 완주 = 환생 1회
--    active_flag: 사용자당 진행 중(PLAYING/PAUSED) 게임 1개만 허용하는 보조 가상 컬럼
-- ---------------------------------------------------------------------
CREATE TABLE game_sessions (
  session_id        INT      NOT NULL AUTO_INCREMENT,
  user_id           INT      NOT NULL,
  status            ENUM('PLAYING','PAUSED','FINISHED','ABANDONED') NOT NULL DEFAULT 'PAUSED',
  game_tick         TINYINT  NOT NULL DEFAULT 0,
  last_resumed_at   DATETIME NULL,
  sec_per_game_hour SMALLINT NOT NULL DEFAULT 30,
  started_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  finished_at       DATETIME NULL,
  active_flag       TINYINT AS (IF(status IN ('PLAYING','PAUSED'), 1, NULL)) VIRTUAL,
  PRIMARY KEY (session_id),
  UNIQUE KEY uq_sessions_one_active (user_id, active_flag),
  CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users (user_id),
  CONSTRAINT ck_sessions_tick  CHECK (game_tick BETWEEN 0 AND 78),
  CONSTRAINT ck_sessions_speed CHECK (sec_per_game_hour BETWEEN 5 AND 120),
  CONSTRAINT ck_sessions_clock CHECK (status = 'PLAYING' OR last_resumed_at IS NULL),
  CONSTRAINT ck_sessions_end   CHECK ((status = 'FINISHED') = (finished_at IS NOT NULL))
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. session_days : 한 판의 하루 (고른 시나리오 + 장 마감 정산 자산)
-- ---------------------------------------------------------------------
CREATE TABLE session_days (
  session_id  INT     NOT NULL,
  day_no      TINYINT NOT NULL,
  scenario_id INT     NOT NULL,
  end_asset   INT     NULL,
  PRIMARY KEY (session_id, day_no),
  CONSTRAINT fk_days_session  FOREIGN KEY (session_id) REFERENCES game_sessions (session_id),
  -- 고른 시나리오는 반드시 그 일차의 후보여야 함
  CONSTRAINT fk_days_scenario FOREIGN KEY (scenario_id, day_no) REFERENCES scenarios (scenario_id, day_no),
  CONSTRAINT ck_days_day   CHECK (day_no BETWEEN 1 AND 7),
  CONSTRAINT ck_days_asset CHECK (end_asset IS NULL OR end_asset >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. transactions : 지갑 원장 (매수 / 매도 / 아이템 구매)
-- ---------------------------------------------------------------------
CREATE TABLE transactions (
  tx_id      BIGINT      NOT NULL AUTO_INCREMENT,
  session_id INT         NOT NULL,
  tx_type    ENUM('BUY','SELL','ITEM') NOT NULL,
  stock_id   INT         NOT NULL,
  item_id    INT         NULL,
  quantity   INT         NOT NULL,
  unit_price INT         NULL,
  game_day   TINYINT     NOT NULL,
  game_tick  TINYINT     NOT NULL,
  PRIMARY KEY (tx_id),
  KEY ix_tx_session (session_id, game_day, game_tick),
  CONSTRAINT fk_tx_session FOREIGN KEY (session_id) REFERENCES game_sessions (session_id),
  CONSTRAINT fk_tx_stock   FOREIGN KEY (stock_id)   REFERENCES stocks (stock_id),
  CONSTRAINT fk_tx_item    FOREIGN KEY (item_id)    REFERENCES items (item_id),
  CONSTRAINT ck_tx_qty  CHECK (quantity > 0),
  CONSTRAINT ck_tx_day  CHECK (game_day BETWEEN 1 AND 7),
  CONSTRAINT ck_tx_tick CHECK (game_tick BETWEEN 0 AND 78),
  CONSTRAINT ck_tx_shape CHECK (
    (tx_type IN ('BUY','SELL') AND item_id IS NULL AND unit_price > 0)
    OR
    (tx_type = 'ITEM' AND item_id IS NOT NULL AND unit_price IS NULL AND quantity = 1)
  )
) ENGINE=InnoDB;


-- =====================================================================
-- 뷰 4개
-- 시작 자금 = 기본 종목(created_by IS NULL) 중 최저 base_price × 5
-- =====================================================================

-- 현재 현금
CREATE VIEW v_cash AS
SELECT gs.session_id,
       (SELECT MIN(base_price) * 5 FROM stocks WHERE created_by IS NULL)
       + COALESCE(SUM(CASE t.tx_type
                        WHEN 'SELL' THEN  t.quantity * t.unit_price
                        WHEN 'BUY'  THEN -t.quantity * t.unit_price
                        WHEN 'ITEM' THEN -i.price
                      END), 0) AS cash
FROM game_sessions gs
LEFT JOIN transactions t ON t.session_id = gs.session_id
LEFT JOIN items i        ON i.item_id    = t.item_id
GROUP BY gs.session_id;

-- 보유 종목 (평균단가 = 전체 매수 금액 ÷ 전체 매수 수량)
CREATE VIEW v_holdings AS
SELECT t.session_id,
       t.stock_id,
       s.name,
       s.sector,
       SUM(CASE t.tx_type WHEN 'BUY' THEN t.quantity ELSE -t.quantity END) AS quantity,
       ROUND(SUM(CASE WHEN t.tx_type = 'BUY' THEN t.quantity * t.unit_price ELSE 0 END)
             / NULLIF(SUM(CASE WHEN t.tx_type = 'BUY' THEN t.quantity ELSE 0 END), 0)) AS avg_price
FROM transactions t
JOIN stocks s ON s.stock_id = t.stock_id
WHERE t.tx_type IN ('BUY','SELL')
GROUP BY t.session_id, t.stock_id, s.name, s.sector
HAVING quantity > 0;

-- 환생 횟수 = 7일 완주(FINISHED)한 판의 수
CREATE VIEW v_user_rebirth AS
SELECT u.user_id,
       COUNT(gs.session_id) AS rebirth_count
FROM users u
LEFT JOIN game_sessions gs ON gs.user_id = u.user_id AND gs.status = 'FINISHED'
GROUP BY u.user_id;

-- 랭킹: 사용자별 최고 기록 1개만. 창작 종목/시나리오를 쓴 판은 제외
--   최고 기록 = 수익률이 가장 높은 판, 같으면 거래 횟수가 적은 판
CREATE VIEW v_ranking AS
SELECT b.session_id, b.user_id, b.nickname, b.final_asset, b.profit_rate, b.trade_count, b.finished_at,
       RANK() OVER (ORDER BY b.profit_rate DESC, b.trade_count ASC) AS ranking_no
FROM (
  SELECT r.*,
         ROW_NUMBER() OVER (PARTITION BY r.user_id
                            ORDER BY r.profit_rate DESC, r.trade_count ASC, r.finished_at ASC) AS best_no
  FROM (
    SELECT gs.session_id,
           u.user_id,
           u.nickname,
           sd.end_asset AS final_asset,
           ROUND((sd.end_asset - f.start_fund) / f.start_fund * 100, 2) AS profit_rate,
           (SELECT COUNT(*) FROM transactions t
             WHERE t.session_id = gs.session_id AND t.tx_type IN ('BUY','SELL')) AS trade_count,
           gs.finished_at
    FROM game_sessions gs
    JOIN users u         ON u.user_id = gs.user_id
    JOIN session_days sd ON sd.session_id = gs.session_id AND sd.day_no = 7
    CROSS JOIN (SELECT MIN(base_price) * 5 AS start_fund FROM stocks WHERE created_by IS NULL) f
    WHERE gs.status = 'FINISHED'
      AND NOT EXISTS (SELECT 1 FROM session_days d JOIN scenarios sc ON sc.scenario_id = d.scenario_id
                       WHERE d.session_id = gs.session_id AND sc.created_by IS NOT NULL)
      AND NOT EXISTS (SELECT 1 FROM transactions t JOIN stocks st ON st.stock_id = t.stock_id
                       WHERE t.session_id = gs.session_id AND st.created_by IS NOT NULL)
  ) r
) b
WHERE b.best_no = 1;


-- =====================================================================
-- 샘플 데이터
-- =====================================================================

-- 회원 (password_hash는 자리표시값. 실제 계정은 앱의 회원가입으로 bcrypt 해시 생성)
INSERT INTO users (user_id, email, password_hash, nickname) VALUES
 (1, 'jm@example.com',     '$2b$10$SAMPLEHASHxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', '투자왕JM'),
 (2, 'news@example.com',   '$2b$10$SAMPLEHASHxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', '뉴스헌터'),
 (3, 'value@example.com',  '$2b$10$SAMPLEHASHxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx', '가치투자곰');

-- 기본 종목 8개 (최저가 5,000원 → 시작 자금 25,000원, 최고가 24,000원은 최저가의 4.8배)
INSERT INTO stocks (stock_id, name, sector, base_price, volatility, created_by) VALUES
 (1, '태양에너지',   '에너지', 8700,  'MID',  NULL),
 (2, '한빛바이오',   '바이오', 12400, 'HIGH', NULL),
 (3, '미래모빌리티', '자동차', 19800, 'MID',  NULL),
 (4, '누리테크',     'IT',     23500, 'HIGH', NULL),
 (5, '한결식품',     '식품',   9600,  'LOW',  NULL),
 (6, '세움건설',     '건설',   7200,  'LOW',  NULL),
 (7, '맛나푸드',     '식품',   5000,  'LOW',  NULL),
 (8, '서진반도체',   'IT',     24000, 'HIGH', NULL);

-- 창작 종목 예시 (투자왕JM이 환생 후 제작)
INSERT INTO stocks (stock_id, name, sector, base_price, volatility, created_by) VALUES
 (9, '새봄제약', '바이오', 15000, 'MID', 1);

-- 기본 시나리오 21개 (일차별 3개). 시나리오 자체가 주가 변동 요인
INSERT INTO scenarios (scenario_id, day_no, title, description, difficulty, sector, stock_id, impact_pct, created_by) VALUES
 (1, 1, '금리 동결 발표', '중앙은행이 기준금리를 동결하며 시장에 안도감이 퍼졌다.', 1, NULL, NULL, 1.50, NULL),
 (2, 1, '반도체 수출 호조', '반도체 수출이 석 달 연속 증가했다는 발표가 나왔다.', 2, 'IT', NULL, 3.50, NULL),
 (3, 1, '소비 심리 위축', '소비자 심리지수가 하락하며 내수 업종에 경고등이 켜졌다.', 2, '식품', NULL, -2.00, NULL),
 (4, 2, '국제 유가 급등', '산유국 감산 합의 소식에 국제 유가가 하루 만에 급등했다.', 3, '에너지', NULL, 4.00, NULL),
 (5, 2, '전기차 보조금 확대', '정부가 전기차 구매 보조금을 대폭 늘리는 방안을 검토 중이다.', 1, '자동차', NULL, 3.00, NULL),
 (6, 2, '건설 경기 부양책', '정부가 사회간접자본 예산을 조기 집행하기로 했다.', 2, '건설', NULL, 4.00, NULL),
 (7, 3, '신종 바이러스 확산', '해외에서 시작된 신종 바이러스 확진자가 국내에서도 늘고 있다.', 2, '바이오', NULL, 5.00, NULL),
 (8, 3, '반도체 공급망 차질', '해외 주요 반도체 공장에 화재가 발생해 생산이 멈췄다.', 3, 'IT', NULL, -4.50, NULL),
 (9, 3, '식품 원자재 가격 하락', '밀과 옥수수 국제 가격이 크게 내렸다.', 1, '식품', NULL, 2.50, NULL),
 (10, 4, '임상 실패 소식', '한빛바이오의 신약 임상 3상이 실패했다는 소문이 돈다.', 3, NULL, 2, -6.00, NULL),
 (11, 4, 'AI 투자 붐', '글로벌 빅테크가 AI 인프라 투자를 확대한다고 밝혔다.', 2, 'IT', NULL, 4.00, NULL),
 (12, 4, '태양광 정책 발표', '정부가 신재생 에너지 비중 목표를 상향했다.', 1, '에너지', NULL, 3.00, NULL),
 (13, 5, '환율 급등', '원달러 환율이 급등하며 수출 완성차에 수혜가 기대된다.', 2, '자동차', NULL, 2.50, NULL),
 (14, 5, '부동산 규제 강화', '정부가 대출 규제를 강화하는 부동산 대책을 내놓았다.', 2, '건설', NULL, -4.00, NULL),
 (15, 5, '신차 출시 흥행', '미래모빌리티의 신형 전기차 사전 예약이 폭주했다.', 1, NULL, 3, 4.00, NULL),
 (16, 6, '식품 안전 사고', '맛나푸드 제품에서 이물질이 발견돼 리콜이 시작됐다.', 3, NULL, 7, -7.00, NULL),
 (17, 6, '백신 개발 성공', '한빛바이오 백신이 임상에서 높은 예방 효과를 보였다.', 2, NULL, 2, 6.00, NULL),
 (18, 6, '에너지 수요 감소', '온화한 날씨로 에너지 수요 전망이 하향됐다.', 2, '에너지', NULL, -3.00, NULL),
 (19, 7, '실적 시즌 개막', '주요 기업들의 분기 실적 발표가 시작됐다.', 2, NULL, NULL, 1.50, NULL),
 (20, 7, '글로벌 증시 급락', '미국 증시가 급락하며 아시아 시장에 충격이 번졌다.', 3, NULL, NULL, -3.00, NULL),
 (21, 7, '인프라 투자 발표', '대규모 국가 인프라 투자 계획이 발표됐다.', 1, '건설', NULL, 3.50, NULL);

-- 창작 시나리오 예시 (투자왕JM이 환생 후 제작)
INSERT INTO scenarios (scenario_id, day_no, title, description, difficulty, sector, stock_id, impact_pct, created_by) VALUES
 (22, 4, '새봄제약 신약 승인', '새봄제약의 신약이 식약처 허가를 받았다.', 1, NULL, 9, 5.00, 1);

-- 상점 아이템
INSERT INTO items (item_id, name, description, effect_pct, price, required_rebirth) VALUES
 (1, '호재 소문',     '고른 종목의 주가를 2% 올립니다.',  2.00,  2000, 0),
 (2, '악재 소문',     '고른 종목의 주가를 2% 내립니다.', -2.00,  2000, 0),
 (3, '기관 매수 유도','고른 종목의 주가를 4% 올립니다.',  4.00,  6000, 1),
 (4, '공매도 세력',   '고른 종목의 주가를 4% 내립니다.', -4.00,  6000, 1),
 (5, '대형 호재',     '고른 종목의 주가를 7% 올립니다.',  7.00, 12000, 2);

-- 게임 판: 1~3은 완주(FINISHED), 4는 진행 중
INSERT INTO game_sessions (session_id, user_id, status, game_tick, last_resumed_at, sec_per_game_hour, started_at, finished_at) VALUES
 (1, 1, 'FINISHED', 78, NULL, 30, '2026-11-23 20:00:00', '2026-11-23 20:25:00'),
 (2, 2, 'FINISHED', 78, NULL, 30, '2026-11-24 19:00:00', '2026-11-24 19:24:00'),
 (3, 3, 'FINISHED', 78, NULL, 30, '2026-11-25 21:00:00', '2026-11-25 21:23:00'),
 (4, 1, 'PAUSED',   28, NULL, 30, '2026-11-26 22:00:00', NULL);

INSERT INTO session_days (session_id, day_no, scenario_id, end_asset) VALUES
 (1,1,2,26200),(1,2,5,26200),(1,3,7,24750),(1,4,11,24900),(1,5,15,25200),(1,6,17,26150),(1,7,19,26150),
 (2,1,1,25000),(2,2,4,26000),(2,3,7,26600),(2,4,12,27400),(2,5,13,27800),(2,6,17,30600),(2,7,21,30600),
 (3,1,3,25450),(3,2,6,25650),(3,3,9,25900),(3,4,12,26200),(3,5,14,26150),(3,6,18,26150),(3,7,21,26150),
 (4,1,1,25100),(4,2,6,NULL);

-- 샘플 결과(시작 자금 25,000원): 2번 판 +22.4% 1위 / 1번·3번 판 +4.6% 동률 → 거래 4회인 1번 판이 2위, 6회인 3번 판이 3위
INSERT INTO transactions (session_id, tx_type, stock_id, item_id, quantity, unit_price, game_day, game_tick) VALUES
 (1, 'BUY',  8, NULL, 1, 24100, 1,  8),
 (1, 'SELL', 8, NULL, 1, 25300, 1, 44),
 (1, 'BUY',  2, NULL, 1, 12450, 3,  8),
 (1, 'ITEM', 2, 1,    1, NULL,  3, 10),
 (1, 'SELL', 2, NULL, 1, 14400, 6, 24),
 (2, 'BUY',  1, NULL, 2,  8800, 2,  4),
 (2, 'SELL', 1, NULL, 2,  9300, 2, 60),
 (2, 'BUY',  2, NULL, 2, 12500, 3,  4),
 (2, 'SELL', 2, NULL, 2, 14800, 6, 24),
 (3, 'BUY',  7, NULL, 3,  5000, 1,  2),
 (3, 'SELL', 7, NULL, 3,  5150, 1, 20),
 (3, 'BUY',  6, NULL, 2,  7300, 2, 10),
 (3, 'SELL', 6, NULL, 2,  7650, 5,  4),
 (3, 'BUY',  5, NULL, 1,  9600, 6,  6),
 (3, 'SELL', 5, NULL, 1,  9600, 6, 18),
 (4, 'BUY',  7, NULL, 2,  5050, 1,  6);
