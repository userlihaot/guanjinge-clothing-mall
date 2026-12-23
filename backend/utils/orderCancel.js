/**
 * 订单取消 / 超时回滚相关的公共方法
 */
const pool = require('../config/db');

/**
 * 回滚订单占用的库存与销量，并退回该订单用过的优惠券。
 * 仅在订单从“待付款”变为“已取消”（用户取消 / 支付超时自动取消）时调用。
 */
async function rollbackOrderStock(db, orderNo) {
    const [items] = await db.query('SELECT * FROM order_item WHERE order_no = ?', [orderNo]);
    for (const item of items) {
        if (item.sku_id) {
            await db.query('UPDATE product_sku SET stock = stock + ? WHERE id = ?', [item.quantity, item.sku_id]);
        } else {
            await db.query('UPDATE product SET stock = stock + ? WHERE id = ?', [item.quantity, item.product_id]);
        }
        await db.query('UPDATE product SET sales_count = CASE WHEN sales_count > ? THEN sales_count - ? ELSE 0 END WHERE id = ?', [item.quantity, item.quantity, item.product_id]);
    }
    // 优惠券退回：下单时把 user_coupon 标记为已使用(2) 并写入 order_no，取消后恢复为未使用
    await db.query(
        "UPDATE user_coupon SET status = 1, use_time = NULL, order_no = NULL WHERE order_no = ? AND status = 2",
        [orderNo]
    );
}

/**
 * 取消一个“待付款”订单并回滚库存（用户取消 / 超时自动取消共用）。
 * 只有状态仍为 0 的订单才会被取消，避免重复回滚。
 */
async function cancelUnpaidOrder(db, orderNo, reason) {
    const [r] = await db.query(
        "UPDATE order_master SET status = 4, cancel_time = GETDATE(), cancel_reason = ? WHERE order_no = ? AND status = 0 AND deleted = 0",
        [reason || '用户取消', orderNo]
    );
    if (r.affectedRows > 0) {
        await rollbackOrderStock(db, orderNo);
    }
    return r.affectedRows > 0;
}

/**
 * 订单查询时判定超时：把该用户已过支付截止时间的待付款订单自动取消并回滚库存。
 * 论文 1.2.5：超过支付截止时间未支付的订单，后端在订单查询时判定为超时并自动取消，库存回滚。
 */
async function cancelExpiredOrdersForUser(db, userId) {
    const [rows] = await db.query(
        "SELECT order_no FROM order_master WHERE user_id = ? AND status = 0 AND deleted = 0 AND pay_deadline IS NOT NULL AND pay_deadline < GETDATE()",
        [userId]
    );
    for (const r of rows) {
        const conn = await pool.getConnection();
        try {
            await conn.beginTransaction();
            await cancelUnpaidOrder(conn, r.order_no, '支付超时自动取消');
            await conn.commit();
        } catch (e) {
            await conn.rollback();
            console.error('超时自动取消失败:', r.order_no, e.message);
        } finally {
            conn.release();
        }
    }
    return rows.length;
}

module.exports = { rollbackOrderStock, cancelUnpaidOrder, cancelExpiredOrdersForUser };
