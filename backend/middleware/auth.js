/**
 * JWT认证中间件 - 验证用户身份
 * 从Authorization头中提取Bearer Token并验证，
 * 并确认账号仍然存在、未被禁用/删除（禁用后已登录的会话立即失效）。
 */
const jwtUtil = require('../utils/jwt');
const pool = require('../config/db');

module.exports = async function (req, res, next) {
    // 获取Authorization头
    const authHeader = req.headers['authorization'];
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return res.status(401).json({ code: 401, message: '未登录，请先登录', data: null });
    }

    const token = authHeader.split(' ')[1];
    let decoded;
    try {
        decoded = jwtUtil.verifyToken(token);
    } catch (err) {
        if (err.name === 'TokenExpiredError') {
            return res.status(401).json({ code: 401, message: '登录已过期，请重新登录', data: null });
        }
        return res.status(401).json({ code: 401, message: '无效的Token', data: null });
    }

    try {
        // 每次鉴权都确认账号仍存在且未被禁用：
        // 否则被禁用的用户拿着未过期的 token 仍能继续下单、评价（禁用只在下一次登录才生效）。
        // 管理员与普通用户是两张表，按 token 里的 role 区分。
        // SQL Server 里 user 是保留字，表名必须用 [user] 括起来
        const table = decoded.role === 'admin' ? 'admin' : '[user]';
        const [rows] = await pool.query(
            `SELECT status FROM ${table} WHERE id = ? AND deleted = 0`,
            [decoded.userId]
        );
        if (rows.length === 0) {
            return res.status(401).json({ code: 401, message: '账号不存在或已删除', data: null });
        }
        if (rows[0].status === 0) {
            return res.status(401).json({ code: 401, message: '账号已被禁用', data: null });
        }

        req.user = decoded;  // { userId, role } 存入请求对象
        next();
    } catch (err) {
        console.error('鉴权查询失败:', err);
        return res.status(500).json({ code: 500, message: '服务器内部错误', data: null });
    }
};
