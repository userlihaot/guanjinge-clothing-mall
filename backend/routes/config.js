/**
 * 系统配置公开接口
 * 前台（购物车、下单页）读取运费与支付超时等配置，避免在前端硬编码
 */
const router = require('express').Router();
const pool = require('../config/db');

// GET /api/config - 读取公共配置（无需登录）
router.get('/', async (req, res) => {
    try {
        const [rows] = await pool.query(
            "SELECT config_key, config_value FROM sys_config WHERE config_key IN ('site_name','freight_free_threshold','freight_fee','order_pay_timeout')"
        );
        const map = {};
        rows.forEach(r => { map[r.config_key] = r.config_value; });
        res.json({
            code: 200, message: 'success',
            data: {
                siteName: map.site_name || '观锦阁',
                freightFreeThreshold: Number(map.freight_free_threshold ?? 299),
                freightFee: Number(map.freight_fee ?? 15),
                orderPayTimeout: Number(map.order_pay_timeout ?? 30)
            }
        });
    } catch (err) {
        console.error('获取系统配置失败:', err);
        res.json({ code: 500, message: '获取失败', data: null });
    }
});

module.exports = router;
