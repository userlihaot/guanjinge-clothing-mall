/**
 * 管理后台模块路由 - 管理员登录/数据统计/商品管理/订单管理/用户管理/优惠券/轮播图/评价审核/退款
 */
const router = require('express').Router();
const pool = require('../config/db');
const md5 = require('../utils/md5');
const jwtUtil = require('../utils/jwt');
const auth = require('../middleware/auth');
const adminAuth = require('../middleware/adminAuth');
const { restoreOrderStatusAfterRefund } = require('../utils/orderRestore');

// ==================== 管理员登录（公开） ====================
router.post('/login', async (req, res) => {
    try {
        const { username, password } = req.body;
        const [admins] = await pool.query('SELECT * FROM admin WHERE username = ? AND deleted = 0', [username]);
        if (admins.length === 0) return res.json({ code: 400, message: '管理员不存在', data: null });
        const admin = admins[0];
        if (admin.status === 0) return res.json({ code: 400, message: '账号已被禁用', data: null });
        if (admin.password !== md5(password)) return res.json({ code: 400, message: '密码错误', data: null });
        await pool.query('UPDATE admin SET last_login_time = GETDATE() WHERE id = ?', [admin.id]);
        const token = jwtUtil.generateToken(admin.id, 'admin');
        res.json({ code: 200, message: '登录成功', data: { token, userId: admin.id, nickname: admin.nickname, role: admin.role } });
    } catch (err) { res.json({ code: 500, message: '登录失败', data: null }); }
});

// ==================== 数据统计 ====================
router.get('/dashboard', auth, adminAuth, async (req, res) => {
    try {
        const [[todayOrders]] = await pool.query("SELECT COUNT(*) AS count FROM order_master WHERE CAST(create_time AS date) = CAST(GETDATE() AS date) AND deleted = 0");
        const [[todaySales]] = await pool.query("SELECT COALESCE(SUM(real_amount),0) AS amount FROM order_master WHERE CAST(create_time AS date) = CAST(GETDATE() AS date) AND status IN (1,2,3,7) AND deleted=0");
        const [[totalUsers]] = await pool.query('SELECT COUNT(*) AS count FROM [user] WHERE deleted=0');
        const [[activeProducts]] = await pool.query('SELECT COUNT(*) AS count FROM product WHERE status=1 AND deleted=0');
        const [salesTrend] = await pool.query("SELECT CONVERT(char(10), create_time, 23) AS [date], COALESCE(SUM(real_amount),0) AS amount FROM order_master WHERE create_time >= DATEADD(day, -6, CAST(GETDATE() AS date)) AND status IN (1,2,3,7) AND deleted=0 GROUP BY CONVERT(char(10), create_time, 23) ORDER BY [date]");
        const [orderStatus] = await pool.query("SELECT status, COUNT(*) AS count FROM order_master WHERE deleted=0 GROUP BY status");
        const [categorySales] = await pool.query("SELECT c.name, COALESCE(SUM(oi.quantity),0) AS count FROM order_item oi JOIN product p ON oi.product_id=p.id JOIN category c ON p.category_id=c.id JOIN order_master o ON oi.order_no=o.order_no WHERE o.status IN (1,2,3,7) AND o.deleted=0 GROUP BY c.name");
        const [recentOrders] = await pool.query('SELECT * FROM order_master WHERE deleted=0 ORDER BY create_time DESC OFFSET 0 ROWS FETCH NEXT 10 ROWS ONLY');
        for (const order of recentOrders) {
            const [items] = await pool.query('SELECT * FROM order_item WHERE order_no=?', [order.order_no]);
            order.itemList = items;
        }
        res.json({ code: 200, message: 'success', data: {
            todayOrders: todayOrders.count, todaySales: todaySales.amount,
            totalUsers: totalUsers.count, activeProducts: activeProducts.count,
            salesTrend, orderStatus, categorySales, recentOrders
        }});
    } catch (err) { console.error(err); res.json({ code: 500, message: '获取失败', data: null }); }
});

// ==================== 商品管理 ====================
router.get('/products', auth, adminAuth, async (req, res) => {
    try {
        const { keyword, categoryId, status, minPrice, maxPrice, page=1, size=10 } = req.query;
        let where = 'WHERE p.deleted=0', p=[];
        if(keyword){ where+=' AND p.name LIKE ?'; p.push(`%${keyword}%`); }
        if(categoryId){ where+=' AND p.category_id=?'; p.push(categoryId); }
        if(status!==undefined&&status!==''){ where+=' AND p.status=?'; p.push(parseInt(status)); }
        if(minPrice!==undefined&&minPrice!==''){ where+=' AND COALESCE(p.promotion_price, p.price) >= ?'; p.push(parseFloat(minPrice)); }
        if(maxPrice!==undefined&&maxPrice!==''){ where+=' AND COALESCE(p.promotion_price, p.price) <= ?'; p.push(parseFloat(maxPrice)); }
        const [[{total}]] = await pool.query(`SELECT COUNT(*) AS total FROM product p ${where}`, p);
        const offset = (parseInt(page)-1)*parseInt(size);
        const [rows] = await pool.query(`SELECT p.*, c.name AS category_name FROM product p LEFT JOIN category c ON p.category_id=c.id ${where} ORDER BY p.create_time DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY`, [...p, offset, parseInt(size)]);
        res.json({ code:200, message:'success', data:{ total, page:parseInt(page), size:parseInt(size), records:rows } });
    } catch (err) { console.error(err); res.json({ code:500, message:'获取失败', data:null }); }
});

// 商品详情
router.get('/products/:id', auth, adminAuth, async (req, res) => {
    try {
        const [[product]] = await pool.query('SELECT p.*, c.name AS category_name FROM product p LEFT JOIN category c ON p.category_id=c.id WHERE p.id=? AND p.deleted=0', [req.params.id]);
        if(!product) return res.json({ code:400, message:'商品不存在', data:null });
        const [images] = await pool.query('SELECT * FROM product_image WHERE product_id=? AND deleted=0', [req.params.id]);
        const [skus] = await pool.query('SELECT * FROM product_sku WHERE product_id=? AND deleted=0', [req.params.id]);
        product.imageList = images; product.skuList = skus;
        res.json({ code:200, message:'success', data:product });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

// 保存商品规格与图片（新增/编辑商品共用）
async function saveProductExtras(conn, productId, body) {
    const { skuList, mainImages, detailImages } = body || {};
    // 规格：先软删除旧规格，再写入新规格（保留旧记录以免影响历史订单的 sku_id）
    if (Array.isArray(skuList)) {
        await conn.query('UPDATE product_sku SET deleted=1 WHERE product_id=?', [productId]);
        for (const sku of skuList) {
            const skuName = String(sku.skuName || sku.sku_name || '').trim();
            if (!skuName) continue;
            await conn.query(
                'INSERT INTO product_sku (product_id, sku_name, price, stock, image, status) VALUES (?,?,?,?,?,1)',
                [productId, skuName, Number(sku.price) || 0, Number(sku.stock) || 0, sku.image || null]
            );
        }
    }
    // 图片：主图 type=1，详情图 type=2
    if (Array.isArray(mainImages) || Array.isArray(detailImages)) {
        await conn.query('DELETE FROM product_image WHERE product_id=?', [productId]);
        const mains = Array.isArray(mainImages) ? mainImages : [];
        const details = Array.isArray(detailImages) ? detailImages : [];
        let sort = 1;
        for (const url of mains) {
            if (!url) continue;
            await conn.query('INSERT INTO product_image (product_id, image_url, type, sort_order) VALUES (?,?,1,?)', [productId, url, sort++]);
        }
        sort = 1;
        for (const url of details) {
            if (!url) continue;
            await conn.query('INSERT INTO product_image (product_id, image_url, type, sort_order) VALUES (?,?,2,?)', [productId, url, sort++]);
        }
    }
}

// 新增商品
router.post('/products', auth, adminAuth, async (req, res) => {
    const conn = await pool.getConnection();
    try {
        await conn.beginTransaction();
        const { name, categoryId, price, promotionPrice, stock, description, dynasty, fabric, coverImage, status, isHot, isNew, isRecommend } = req.body;
        const [result] = await conn.query(
            'INSERT INTO product (name, category_id, price, promotion_price, stock, description, dynasty, fabric, cover_image, status, is_hot, is_new, is_recommend) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)',
            [name, categoryId, price, promotionPrice, stock, description, dynasty, fabric, coverImage, status!==undefined?status:1, isHot?1:0, isNew?1:0, isRecommend?1:0]
        );
        await saveProductExtras(conn, result.insertId, req.body);
        await conn.commit();
        res.json({ code:200, message:'创建成功', data:{ id:result.insertId } });
    } catch (err) {
        await conn.rollback();
        console.error(err); res.json({ code:500, message:'创建失败', data:null });
    } finally { conn.release(); }
});

// 修改商品
router.put('/products/:id', auth, adminAuth, async (req, res) => {
    const conn = await pool.getConnection();
    try {
        await conn.beginTransaction();
        const { name, categoryId, price, promotionPrice, stock, description, dynasty, fabric, coverImage, status, isHot, isNew, isRecommend } = req.body;
        await conn.query(
            'UPDATE product SET name=?, category_id=?, price=?, promotion_price=?, stock=?, description=?, dynasty=?, fabric=?, cover_image=?, status=?, is_hot=?, is_new=?, is_recommend=? WHERE id=?',
            [name, categoryId, price, promotionPrice, stock, description, dynasty, fabric, coverImage, status, isHot?1:0, isNew?1:0, isRecommend?1:0, req.params.id]
        );
        await saveProductExtras(conn, req.params.id, req.body);
        await conn.commit();
        res.json({ code:200, message:'修改成功', data:null });
    } catch (err) {
        await conn.rollback();
        console.error(err); res.json({ code:500, message:'修改失败', data:null });
    } finally { conn.release(); }
});

// 批量删除商品（软删除）—— 必须放在 /products/:id 之前，避免 "batch" 被当成 :id
router.delete('/products/batch', auth, adminAuth, async (req, res) => {
    try {
        const ids = Array.isArray(req.body && req.body.ids) ? req.body.ids : [];
        if (ids.length === 0) return res.json({ code: 400, message: '请选择要删除的商品', data: null });
        await pool.query('UPDATE product SET deleted=1 WHERE id IN (?)', [ids]);
        res.json({ code: 200, message: '删除成功', data: null });
    } catch (err) { console.error(err); res.json({ code: 500, message: '删除失败', data: null }); }
});

// 删除商品（软删除）
router.delete('/products/:id', auth, adminAuth, async (req, res) => {
    try {
        const [r] = await pool.query('UPDATE product SET deleted=1 WHERE id=? AND deleted=0', [req.params.id]);
        if (r.affectedRows === 0) {
            return res.json({ code: 400, message: '商品不存在或已删除', data: null });
        }
        res.json({ code: 200, message: '删除成功', data: null });
    } catch (err) { console.error(err); res.json({ code: 500, message: '删除失败', data: null }); }
});

// 修改库存
router.put('/products/:id/stock', auth, adminAuth, async (req, res) => {
    try {
        await pool.query('UPDATE product SET stock=? WHERE id=?', [req.body.stock, req.params.id]);
        res.json({ code:200, message:'库存已更新', data:null });
    } catch (err) { res.json({ code:500, message:'更新失败', data:null }); }
});

// 上架
router.put('/products/:id/shelve', auth, adminAuth, async (req, res) => {
    await pool.query('UPDATE product SET status=1 WHERE id=?', [req.params.id]);
    res.json({ code:200, message:'已上架', data:null });
});

// 下架
router.put('/products/:id/unshelve', auth, adminAuth, async (req, res) => {
    await pool.query('UPDATE product SET status=0 WHERE id=?', [req.params.id]);
    res.json({ code:200, message:'已下架', data:null });
});

// ==================== 订单管理 ====================
router.get('/orders', auth, adminAuth, async (req, res) => {
    try {
        const { orderNo, status, page=1, size=10 } = req.query;
        let where='WHERE o.deleted=0', p=[];
        if(orderNo){ where+=' AND o.order_no LIKE ?'; p.push(`%${orderNo}%`); }
        if(status!==undefined&&status!==''){ where+=' AND o.status=?'; p.push(parseInt(status)); }
        const [[{total}]] = await pool.query(`SELECT COUNT(*) AS total FROM order_master o ${where}`, p);
        const offset = (parseInt(page)-1)*parseInt(size);
        // 带上下单用户；商品件数由明细汇总
        const [rows] = await pool.query(
            `SELECT o.*, u.username, u.nickname FROM order_master o LEFT JOIN [user] u ON o.user_id = u.id ${where} ORDER BY o.create_time DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY`,
            [...p, offset, parseInt(size)]
        );
        for (const order of rows) {
            const [items] = await pool.query('SELECT * FROM order_item WHERE order_no=?', [order.order_no]);
            order.itemList = items;
            order.itemCount = items.reduce((sum, it) => sum + (Number(it.quantity) || 0), 0);
        }
        res.json({ code:200, message:'success', data:{ total, page:parseInt(page), size:parseInt(size), records:rows } });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

// 订单统计（按状态汇总数量与金额）
router.get('/orders/stats', auth, adminAuth, async (req, res) => {
    try {
        const names = { 0: 'pending', 1: 'shipping', 2: 'delivered', 3: 'completed', 4: 'cancelled', 5: 'refunding', 6: 'refunded', 7: 'pendingReview' };
        const [rows] = await pool.query(
            'SELECT status, COUNT(*) AS count, COALESCE(SUM(real_amount),0) AS amount FROM order_master WHERE deleted=0 GROUP BY status'
        );
        const data = { pending:0, shipping:0, delivered:0, completed:0, pendingReview:0, cancelled:0, refunding:0, refunded:0, amounts:{} };
        for (const r of rows) {
            const key = names[r.status];
            if (!key) continue;
            data[key] = r.count;
            data.amounts[key] = Number(r.amount);
        }
        if (!data.amounts.pending) data.amounts.pending = 0;
        res.json({ code:200, message:'success', data });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

router.get('/orders/:orderNo', auth, adminAuth, async (req, res) => {
    try {
        const [[order]] = await pool.query('SELECT * FROM order_master WHERE order_no=? AND deleted=0', [req.params.orderNo]);
        if(!order) return res.json({ code:400, message:'订单不存在', data:null });
        const [items] = await pool.query('SELECT * FROM order_item WHERE order_no=?', [order.order_no]);
        order.itemList = items;
        res.json({ code:200, message:'success', data:order });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

// 发货
router.put('/orders/:orderNo/deliver', auth, adminAuth, async (req, res) => {
    try {
        const { company, logisticsNo } = req.body;
        const [r] = await pool.query('UPDATE order_master SET status=2, logistics_company=?, logistics_no=? WHERE order_no=? AND status=1', [company, logisticsNo, req.params.orderNo]);
        if(r.affectedRows===0) return res.json({ code:400, message:'订单状态不正确', data:null });
        res.json({ code:200, message:'发货成功', data:null });
    } catch (err) { res.json({ code:500, message:'发货失败', data:null }); }
});

// 备注
router.put('/orders/:orderNo/remark', auth, adminAuth, async (req, res) => {
    try {
        await pool.query('UPDATE order_master SET admin_note=? WHERE order_no=?', [req.body.remark, req.params.orderNo]);
        res.json({ code:200, message:'备注成功', data:null });
    } catch (err) { res.json({ code:500, message:'备注失败', data:null }); }
});

// 删除订单（软删除，已完成/已取消/退款中/已退款状态可删除）
router.delete('/orders/:orderNo', auth, adminAuth, async (req, res) => {
    try {
        const [r] = await pool.query(
            'UPDATE order_master SET deleted=1 WHERE order_no=? AND status IN (3,4,5,6,7)',
            [req.params.orderNo]
        );
        if (r.affectedRows === 0) {
            return res.json({ code:400, message:'仅已完成、已取消或已退款的订单可删除', data:null });
        }
        res.json({ code:200, message:'删除成功', data:null });
    } catch (err) { res.json({ code:500, message:'删除失败', data:null }); }
});

// ==================== 用户管理 ====================
router.get('/users', auth, adminAuth, async (req, res) => {
    try {
        const { keyword, status, startDate, endDate, page=1, size=10 } = req.query;
        let where='WHERE deleted=0', p=[];
        if(keyword){ where+=' AND (username LIKE ? OR nickname LIKE ? OR phone LIKE ?)'; p.push(`%${keyword}%`,`%${keyword}%`,`%${keyword}%`); }
        if(status !== undefined && status !== ''){ where+=' AND status=?'; p.push(parseInt(status)); }
        if(startDate){ where+=' AND create_time >= CONVERT(datetime2, ?, 126)'; p.push(`${startDate}T00:00:00`); }
        if(endDate){ where+=' AND create_time <= CONVERT(datetime2, ?, 126)'; p.push(`${endDate}T23:59:59`); }
        const [[{total}]] = await pool.query(`SELECT COUNT(*) AS total FROM [user] ${where}`, p);
        const offset = (parseInt(page)-1)*parseInt(size);
        const [rows] = await pool.query(`SELECT id,username,phone,email,nickname,avatar,gender,status,create_time,last_login_time FROM [user] ${where} ORDER BY create_time DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY`, [...p, offset, parseInt(size)]);
        res.json({ code:200, message:'success', data:{ total, page:parseInt(page), size:parseInt(size), records:rows } });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

router.put('/users/:id/status', auth, adminAuth, async (req, res) => {
    try {
        // 优先按客户端指定的目标状态写入（幂等）。
        // 原先无论请求体是什么都执行 "status=1 THEN 0 ELSE 1" 取反，
        // 导致重复请求会把状态又翻回去 —— 点了两次看起来就像没生效。
        const raw = req.body ? req.body.status : undefined;
        const target = Number(raw);
        if (raw !== undefined && raw !== null && raw !== '' && (target === 0 || target === 1)) {
            await pool.query('UPDATE [user] SET status=? WHERE id=? AND deleted=0', [target, req.params.id]);
        } else {
            // 兼容不传 status 的调用：按当前值取反
            await pool.query('UPDATE [user] SET status=CASE WHEN status=1 THEN 0 ELSE 1 END WHERE id=? AND deleted=0', [req.params.id]);
        }
        res.json({ code:200, message:'状态已更新', data:null });
    } catch (err) { res.json({ code:500, message:'操作失败', data:null }); }
});

router.get('/users/:id', auth, adminAuth, async (req, res) => {
    try {
        const [[user]] = await pool.query('SELECT id,username,phone,email,nickname,avatar,gender,status,create_time,last_login_time FROM [user] WHERE id=?', [req.params.id]);
        if(!user) return res.json({ code:400, message:'用户不存在', data:null });
        const [[{count:orderCount}]] = await pool.query('SELECT COUNT(*) AS count FROM order_master WHERE user_id=?', [user.id]);
        const [[{amount:totalSpent}]] = await pool.query('SELECT COALESCE(SUM(real_amount),0) AS amount FROM order_master WHERE user_id=? AND status IN (1,2,3,7)', [user.id]);
        const [[{count:favoriteCount}]] = await pool.query('SELECT COUNT(*) AS count FROM favorite WHERE user_id=?', [user.id]);
        const [addresses] = await pool.query('SELECT * FROM address WHERE user_id=? AND deleted=0', [user.id]);
        user.orderCount = orderCount; user.totalSpent = totalSpent; user.favoriteCount = favoriteCount; user.addresses = addresses;
        user.addressCount = addresses.length;
        res.json({ code:200, message:'success', data:user });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

// 重置用户密码为初始密码 123456
router.put('/users/:id/reset-password', auth, adminAuth, async (req, res) => {
    try {
        const md5 = require('../utils/md5');
        const [r] = await pool.query('UPDATE [user] SET password=? WHERE id=? AND deleted=0', [md5('123456'), req.params.id]);
        if (r.affectedRows === 0) return res.json({ code: 400, message: '用户不存在', data: null });
        res.json({ code: 200, message: '密码已重置为 123456', data: null });
    } catch (err) { res.json({ code: 500, message: '重置失败', data: null }); }
});

// 删除用户（软删除）
router.delete('/users/:id', auth, adminAuth, async (req, res) => {
    try {
        const [r] = await pool.query('UPDATE [user] SET deleted=1 WHERE id=? AND deleted=0', [req.params.id]);
        if (r.affectedRows === 0) return res.json({ code: 400, message: '用户不存在或已删除', data: null });
        res.json({ code: 200, message: '删除成功', data: null });
    } catch (err) { res.json({ code: 500, message: '删除失败', data: null }); }
});

// ==================== 优惠券管理 ====================
// 优惠券保存校验：满减金额不能大于门槛、折扣率需在合理区间、有效期结束需晚于开始
function validateCoupon(body) {
    const { name, type, fullAmount, reduceAmount, startTime, endTime } = body || {};
    if (!name || !String(name).trim()) return '优惠券名称不能为空';
    const t = Number(type);
    if (![1, 2, 3].includes(t)) return '优惠券类型不正确';
    const full = Number(fullAmount) || 0;
    const reduce = Number(reduceAmount) || 0;
    if (t === 1) {
        if (full <= 0) return '满减券的门槛金额必须大于 0';
        if (reduce <= 0) return '减免金额必须大于 0';
        if (reduce > full) return '满减金额不能大于门槛金额';
    } else if (t === 2) {
        if (!(reduce > 0 && reduce < 10)) return '折扣率必须在 1 到 9.9 折之间';
    } else {
        if (reduce <= 0) return '无门槛券的金额必须大于 0';
    }
    if (!startTime) return '请填写有效期开始时间';
    if (!endTime) return '请填写有效期结束时间';
    if (new Date(String(endTime).replace(/-/g, '/')) <= new Date(String(startTime).replace(/-/g, '/'))) {
        return '有效期结束时间必须晚于开始时间';
    }
    return null;
}

// 前端日期选择器传 'YYYY-MM-DD HH:mm:ss'（编辑回填时可能是 ISO 字符串），
// 统一成 ISO 8601 的 'YYYY-MM-DDTHH:mm:ss'，SQL Server 用 CONVERT(datetime2, ?, 126) 接收
function toSqlDateTime(v) {
    if (!v) return v;
    return String(v).trim().replace(' ', 'T').slice(0, 19);
}

router.get('/coupons', auth, adminAuth, async (req, res) => {
    const { status } = req.query;
    let sql = 'SELECT * FROM coupon WHERE deleted=0';
    const p = [];
    if (status !== undefined && status !== '') { sql += ' AND status=?'; p.push(parseInt(status)); }
    sql += ' ORDER BY create_time DESC';
    const [rows] = await pool.query(sql, p);
    res.json({ code:200, message:'success', data:rows });
});

router.get('/coupons/:id/stats', auth, adminAuth, async (req, res) => {
    const [[stats]] = await pool.query('SELECT received_count, used_count, total_count FROM coupon WHERE id=?', [req.params.id]);
    res.json({ code:200, message:'success', data:stats||{received_count:0,used_count:0,total_count:0} });
});

router.post('/coupons', auth, adminAuth, async (req, res) => {
    try {
        const err = validateCoupon(req.body);
        if (err) return res.json({ code: 400, message: err, data: null });
        const { name, type, fullAmount, reduceAmount, totalCount, startTime, endTime, description, perLimit } = req.body;
        await pool.query('INSERT INTO coupon (name,type,full_amount,reduce_amount,total_count,per_limit,start_time,end_time,description) VALUES (?,?,?,?,?,?,CONVERT(datetime2, ?, 126),CONVERT(datetime2, ?, 126),?)',
            [name, type, fullAmount, reduceAmount, totalCount, perLimit || 1, toSqlDateTime(startTime), toSqlDateTime(endTime), description]);
        res.json({ code:200, message:'创建成功', data:null });
    } catch (err) { res.json({ code:500, message:'创建失败', data:null }); }
});

router.put('/coupons/:id', auth, adminAuth, async (req, res) => {
    try {
        const body = req.body || {};
        // 仅传 status 时按启停处理，不校验其它字段
        if (body.name === undefined && body.status !== undefined) {
            await pool.query('UPDATE coupon SET status=? WHERE id=?', [Number(body.status) === 0 ? 0 : 1, req.params.id]);
            return res.json({ code: 200, message: '状态已更新', data: null });
        }
        const err = validateCoupon(body);
        if (err) return res.json({ code: 400, message: err, data: null });
        const { name, type, fullAmount, reduceAmount, totalCount, startTime, endTime, status, description, perLimit } = body;
        await pool.query('UPDATE coupon SET name=?,type=?,full_amount=?,reduce_amount=?,total_count=?,per_limit=?,start_time=CONVERT(datetime2, ?, 126),end_time=CONVERT(datetime2, ?, 126),status=?,description=? WHERE id=?',
            [name, type, fullAmount, reduceAmount, totalCount, perLimit || 1, toSqlDateTime(startTime), toSqlDateTime(endTime), status === undefined ? 1 : status, description, req.params.id]);
        res.json({ code:200, message:'更新成功', data:null });
    } catch (err) { res.json({ code:500, message:'更新失败', data:null }); }
});

router.delete('/coupons/:id', auth, adminAuth, async (req, res) => {
    await pool.query('UPDATE coupon SET deleted=1 WHERE id=?', [req.params.id]);
    res.json({ code:200, message:'删除成功', data:null });
});

// ==================== 轮播图管理 ====================
router.get('/banners', auth, adminAuth, async (req, res) => {
    const [rows] = await pool.query('SELECT * FROM banner WHERE deleted=0 ORDER BY sort_order ASC');
    res.json({ code:200, message:'success', data:rows });
});

router.post('/banners', auth, adminAuth, async (req, res) => {
    try {
        const { title, imageUrl, linkUrl, sortOrder, status } = req.body;
        await pool.query('INSERT INTO banner (title,image_url,link_url,sort_order,status) VALUES (?,?,?,?,?)',
            [title, imageUrl, linkUrl, sortOrder||0, status!==undefined?status:1]);
        res.json({ code:200, message:'创建成功', data:null });
    } catch (err) { res.json({ code:500, message:'创建失败', data:null }); }
});

router.put('/banners/:id', auth, adminAuth, async (req, res) => {
    try {
        const { title, imageUrl, linkUrl, sortOrder, status } = req.body;
        await pool.query('UPDATE banner SET title=?,image_url=?,link_url=?,sort_order=?,status=? WHERE id=?',
            [title, imageUrl, linkUrl, sortOrder, status, req.params.id]);
        res.json({ code:200, message:'更新成功', data:null });
    } catch (err) { res.json({ code:500, message:'更新失败', data:null }); }
});

router.delete('/banners/:id', auth, adminAuth, async (req, res) => {
    await pool.query('UPDATE banner SET deleted=1 WHERE id=?', [req.params.id]);
    res.json({ code:200, message:'删除成功', data:null });
});

// ==================== 评价审核 ====================
router.get('/reviews', auth, adminAuth, async (req, res) => {
    try {
        const { isAudited, keyword, page=1, size=10 } = req.query;
        let where='WHERE r.deleted=0', p=[];
        if(isAudited!==undefined&&isAudited!==''){ where+=' AND r.is_audited=?'; p.push(parseInt(isAudited)); }
        if(keyword){ where+=' AND p.name LIKE ?'; p.push(`%${keyword}%`); }
        const [[{total}]] = await pool.query(`SELECT COUNT(*) AS total FROM review r JOIN product p ON r.product_id=p.id ${where}`, p);
        const offset = (parseInt(page)-1)*parseInt(size);
        const [rows] = await pool.query(`SELECT r.*, u.nickname, p.name AS product_name FROM review r LEFT JOIN [user] u ON r.user_id=u.id JOIN product p ON r.product_id=p.id ${where} ORDER BY r.create_time DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY`, [...p, offset, parseInt(size)]);
        res.json({ code:200, message:'success', data:{ total, page:parseInt(page), size:parseInt(size), records:rows } });
    } catch (err) { console.error(err); res.json({ code:500, message:'获取失败', data:null }); }
});

// 审核（驳回时可记录驳回原因）
router.put('/reviews/:id/audit', auth, adminAuth, async (req, res) => {
    try {
        const { isAudited, rejectReason } = req.body || {};
        if (Number(isAudited) === 2) {
            await pool.query('UPDATE review SET is_audited=?, reject_reason=? WHERE id=?',
                [isAudited, rejectReason || null, req.params.id]);
        } else {
            await pool.query('UPDATE review SET is_audited=?, reject_reason=NULL WHERE id=?', [isAudited, req.params.id]);
        }
        res.json({ code:200, message:'审核完成', data:null });
    } catch (err) { res.json({ code:500, message:'审核失败', data:null }); }
});

// 商家回复
router.put('/reviews/:id/reply', auth, adminAuth, async (req, res) => {
    try {
        await pool.query('UPDATE review SET seller_reply=?, reply_time=GETDATE() WHERE id=?', [req.body.reply, req.params.id]);
        res.json({ code:200, message:'回复成功', data:null });
    } catch (err) { res.json({ code:500, message:'回复失败', data:null }); }
});

// 登记退货物流（管理员收到退货后填写快递公司与单号）
router.put('/refunds/:id/return-logistics', auth, adminAuth, async (req, res) => {
    try {
        const { company, logisticsNo } = req.body || {};
        if (!company || !logisticsNo) {
            return res.json({ code: 400, message: '请填写退货快递公司与单号', data: null });
        }
        await pool.query('UPDATE refund SET return_logistics_company=?, return_logistics_no=? WHERE id=? AND deleted=0',
            [company, logisticsNo, req.params.id]);
        res.json({ code: 200, message: '退货物流已登记', data: null });
    } catch (err) { res.json({ code: 500, message: '登记失败', data: null }); }
});

// ==================== 退款处理 ====================
router.get('/refunds', auth, adminAuth, async (req, res) => {
    try {
        const { status, page=1, size=10 } = req.query;
        let where='WHERE deleted=0', p=[];
        if(status!==undefined&&status!==''){ where+=' AND status=?'; p.push(parseInt(status)); }
        const [[{total}]] = await pool.query(`SELECT COUNT(*) AS total FROM refund ${where}`, p);
        const offset = (parseInt(page)-1)*parseInt(size);
        const [rows] = await pool.query(`SELECT * FROM refund ${where} ORDER BY create_time DESC OFFSET ? ROWS FETCH NEXT ? ROWS ONLY`, [...p, offset, parseInt(size)]);
        res.json({ code:200, message:'success', data:{ total, page:parseInt(page), size:parseInt(size), records:rows } });
    } catch (err) { res.json({ code:500, message:'获取失败', data:null }); }
});

router.put('/refunds/:id/handle', auth, adminAuth, async (req, res) => {
    const conn = await pool.getConnection();
    try {
        await conn.beginTransaction();
        const { status, refuseReason } = req.body; // status: 1-同意 2-拒绝
        const [[refund]] = await conn.query('SELECT * FROM refund WHERE id=? AND deleted=0', [req.params.id]);
        if(!refund) throw new Error('退款申请不存在');
        if(status===1){
            // 同意即完成：直接落到 status=3（已退款）。
            // 原先这里先写 status=1，紧接着又无条件覆盖成 3，导致 1 永远不可达，
            // 而删除接口的守卫是 status IN (1,2)，于是"已同意"的退款永远删不掉。
            // 现在合并为一次写入，handle_time 与 finish_time 同时记录。
            await conn.query('UPDATE refund SET status=3, handle_time=GETDATE(), finish_time=GETDATE() WHERE id=?', [req.params.id]);
            await conn.query('UPDATE order_master SET status=6 WHERE order_no=?', [refund.order_no]);
        } else {
            await conn.query('UPDATE refund SET status=2, refuse_reason=?, handle_time=GETDATE() WHERE id=?', [refuseReason, req.params.id]);
            // 拒绝退款：把订单恢复到申请前的状态（待发货/待收货/已完成），不能一律写成已完成
            await restoreOrderStatusAfterRefund(conn, refund.order_no);
        }
        await conn.commit();
        res.json({ code:200, message:'处理完成', data:null });
    } catch (err) {
        await conn.rollback();
        res.json({ code:500, message:err.message, data:null });
    } finally { conn.release(); }
});

// 删除退款申请（软删除，仅已处理的可删除）
router.delete('/refunds/:id', auth, adminAuth, async (req, res) => {
    try {
        // 守卫改为"非待处理即可删除"，与前端删除按钮的显示条件保持一致。
        // 原写法 status IN (1,2) 漏掉了同意退款实际落到的 status=3。
        const [r] = await pool.query('UPDATE refund SET deleted=1 WHERE id=? AND status <> 0', [req.params.id]);
        if(r.affectedRows===0) return res.json({ code:400, message:'仅已处理的退款可删除', data:null });
        res.json({ code:200, message:'删除成功', data:null });
    } catch (err) { res.json({ code:500, message:'删除失败', data:null }); }
});

// ==================== 分类管理 ====================
router.get('/categories', auth, adminAuth, async (req, res) => {
    const [rows] = await pool.query('SELECT * FROM category WHERE deleted = 0 ORDER BY sort_order ASC');
    res.json({ code: 200, message: 'success', data: rows });
});

router.post('/categories', auth, adminAuth, async (req, res) => {
    try {
        const { name, icon, sortOrder, status } = req.body;
        const nm = String(name || '').trim();
        if (!nm) return res.json({ code: 400, message: '分类名称不能为空', data: null });
        // 同一父级下名称不允许重复
        const [dup] = await pool.query('SELECT id FROM category WHERE name=? AND deleted=0 AND (parent_id=0 OR parent_id IS NULL)', [nm]);
        if (dup.length > 0) return res.json({ code: 400, message: '该分类名称已存在', data: null });
        await pool.query('INSERT INTO category (name, icon, sort_order, status) VALUES (?, ?, ?, ?)',
            [nm, icon || '', Number(sortOrder) || 0, Number(status) === 0 ? 0 : 1]);
        res.json({ code: 200, message: '创建成功', data: null });
    } catch (err) { res.json({ code: 500, message: '创建失败', data: null }); }
});

router.put('/categories/:id', auth, adminAuth, async (req, res) => {
    try {
        const body = req.body || {};
        // 仅传 status 时按启停处理
        if (body.name === undefined && body.status !== undefined) {
            await pool.query('UPDATE category SET status=? WHERE id=?', [Number(body.status) === 0 ? 0 : 1, req.params.id]);
            return res.json({ code: 200, message: '状态已更新', data: null });
        }
        const { name, icon, sortOrder, status } = body;
        const nm = String(name || '').trim();
        if (!nm) return res.json({ code: 400, message: '分类名称不能为空', data: null });
        const [dup] = await pool.query('SELECT id FROM category WHERE name=? AND id<>? AND deleted=0 AND (parent_id=0 OR parent_id IS NULL)', [nm, req.params.id]);
        if (dup.length > 0) return res.json({ code: 400, message: '该分类名称已存在', data: null });
        const [cur] = await pool.query('SELECT status FROM category WHERE id=?', [req.params.id]);
        const st = status === undefined ? (cur[0] ? cur[0].status : 1) : (Number(status) === 0 ? 0 : 1);
        await pool.query('UPDATE category SET name=?, icon=?, sort_order=?, status=? WHERE id=?',
            [nm, icon || '', Number(sortOrder) || 0, st, req.params.id]);
        res.json({ code: 200, message: '更新成功', data: null });
    } catch (err) { res.json({ code: 500, message: '更新失败', data: null }); }
});

router.delete('/categories/:id', auth, adminAuth, async (req, res) => {
    try {
        const [[{ count }]] = await pool.query('SELECT COUNT(*) AS count FROM product WHERE category_id=? AND deleted=0', [req.params.id]);
        if (count > 0) return res.json({ code: 400, message: '该分类下还有商品，不能删除', data: null });
        await pool.query('UPDATE category SET deleted=1 WHERE id=?', [req.params.id]);
        res.json({ code: 200, message: '删除成功', data: null });
    } catch (err) { res.json({ code: 500, message: '删除失败', data: null }); }
});

// ==================== 系统设置 ====================
router.get('/settings', auth, adminAuth, async (req, res) => {
    const [rows] = await pool.query('SELECT * FROM sys_config');
    res.json({ code:200, message:'success', data:rows });
});

router.put('/settings', auth, adminAuth, async (req, res) => {
    try {
        const configs = req.body;
        for(const [key, value] of Object.entries(configs)){
            await pool.query('UPDATE sys_config SET config_value=? WHERE config_key=?', [value, key]);
        }
        res.json({ code:200, message:'保存成功', data:null });
    } catch (err) { res.json({ code:500, message:'保存失败', data:null }); }
});

module.exports = router;
