/**
 * 退款申请被拒绝/撤销后，把订单恢复到申请前的状态。
 *
 * 退款只可能从 待发货(1)、待收货(2)、已完成(3) 发起：
 *  - 已完成(3)：确认收货后已评价过（finish_time 有值）
 *  - 待收货(2)：已发货未确认收货（有物流单号）
 *  - 待发货(1)：已付款未发货
 *
 * 之前代码在拒绝/撤销时统一写成 status=3（已完成），导致待发货、待收货的订单
 * 一被拒绝就直接变成“已完成”，这里改正。
 */
async function restoreOrderStatusAfterRefund(db, orderNo) {
    const [[order]] = await db.query('SELECT * FROM order_master WHERE order_no = ?', [orderNo]);
    if (!order) return null;
    let status = 1;
    if (order.finish_time) status = 3;
    else if (order.logistics_no) status = 2;
    await db.query('UPDATE order_master SET status = ? WHERE order_no = ?', [status, orderNo]);
    return status;
}

module.exports = { restoreOrderStatusAfterRefund };
