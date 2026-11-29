// #4 GET /me  #5 GET /me/sessions
const express = require('express');
const { pool } = require('../db');
const { ok, asyncHandler } = require('../lib/http');
const { requireAuth } = require('../middleware/auth');
const { pct, getRebirthCount, getStartFund } = require('../services/gameService');

const router = express.Router();
router.use(requireAuth);

// #4 내 정보: 환생 횟수(v_user_rebirth), 제작 해금(환생 1회 이상), 최고 기록(v_ranking)
router.get(
  '/',
  asyncHandler(async (req, res) => {
    const userId = req.user.userId;
    const [[user]] = await pool.query('SELECT user_id, email, nickname, created_at FROM users WHERE user_id = ?', [userId]);
    const rebirth = await getRebirthCount(pool, userId);
    const [[best]] = await pool.query(
      'SELECT session_id, final_asset, profit_rate, trade_count, ranking_no FROM v_ranking WHERE user_id = ?',
      [userId]
    );
    const [[items]] = await pool.query('SELECT COUNT(*) AS n FROM items WHERE required_rebirth <= ?', [rebirth]);
    ok(res, {
      ...user,
      rebirth_count: rebirth,
      craft_unlocked: rebirth >= 1,
      unlocked_item_count: Number(items.n),
      best_record: best ? { ...best, ranking_no: Number(best.ranking_no) } : null,
    });
  })
);

// #5 지난 게임 목록 (최근 판부터). 마지막으로 마감된 날의 자산 기준 수익률
router.get(
  '/sessions',
  asyncHandler(async (req, res) => {
    const startFund = await getStartFund(pool);
    const [rows] = await pool.query(
      `SELECT gs.session_id, gs.status, gs.started_at, gs.finished_at,
              COUNT(sd.end_asset) AS closed_days,
              (SELECT d.end_asset FROM session_days d
                WHERE d.session_id = gs.session_id AND d.end_asset IS NOT NULL
                ORDER BY d.day_no DESC LIMIT 1) AS last_asset,
              r.ranking_no
         FROM game_sessions gs
         LEFT JOIN session_days sd ON sd.session_id = gs.session_id
         LEFT JOIN v_ranking r     ON r.session_id = gs.session_id
        WHERE gs.user_id = ?
        GROUP BY gs.session_id, r.ranking_no
        ORDER BY gs.session_id DESC`,
      [req.user.userId]
    );
    ok(res, {
      start_fund: startFund,
      sessions: rows.map((s) => {
        const asset = s.last_asset === null ? startFund : s.last_asset;
        return {
          session_id: s.session_id,
          status: s.status,
          started_at: s.started_at,
          finished_at: s.finished_at,
          closed_days: Number(s.closed_days),
          asset,
          profit_rate: pct(asset - startFund, startFund),
          ranking_no: s.ranking_no === null ? null : Number(s.ranking_no), // 랭킹 등록 기록(내 최고 기록)일 때만
        };
      }),
    });
  })
);

module.exports = router;
