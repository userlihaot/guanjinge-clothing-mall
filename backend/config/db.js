/**
 * 数据库连接配置 - SQL Server（mssql / tedious 驱动）
 *
 * 迁移自 MySQL 后，对外仍保留原来 mysql2 风格的调用方式，业务代码不用大改：
 *   const [rows]   = await pool.query('SELECT ... WHERE id = ?', [id]);
 *   const [result] = await pool.query('UPDATE ... WHERE id = ?', [id]); // result.affectedRows
 *   const [result] = await pool.query('INSERT ...', [...]);            // result.insertId
 *   const conn = await pool.getConnection();
 *   await conn.beginTransaction(); ... await conn.commit(); ... conn.rollback(); conn.release();
 *
 * 这一层只做三件事：
 *   1. 把 ? 占位符转成 mssql 的 @p0..@pN 命名参数，并把数组参数展开（原来的 IN (?) 写法）
 *   2. 把 INSERT 的结果包装成 { insertId, affectedRows }，UPDATE/DELETE 包装成 { affectedRows }
 *   3. BIGINT 列（id / user_id 等）转成 JS Number —— tedious 默认把 BIGINT 当字符串返回
 *
 * 注意：SQL 方言本身（OFFSET/FETCH、GETDATE()、MERGE 等）已经逐条改成 T-SQL。
 */
const sql = require('mssql');

const dbConfig = {
    server: process.env.DB_SERVER || 'localhost',
    port: Number(process.env.DB_PORT || 1433),
    database: process.env.DB_NAME || 'guanjinge',
    user: process.env.DB_USER || 'guanjinge_app',
    password: process.env.DB_PASSWORD || 'Guanjinge@2026',
    options: {
        encrypt: false,                 // 本地 SQL Server 未强制加密
        trustServerCertificate: true,
        enableArithAbort: true,
        useUTC: false,                  // 与原来 mysql2 一致：DATETIME 按本地时间读写
        appName: 'guanjinge-backend'
    },
    pool: { max: 10, min: 0, idleTimeoutMillis: 30000 },
    requestTimeout: 30000
};

let driverPool = null;
let connecting = null;

/** 懒连接：第一次执行查询时才建立连接池 */
function connect() {
    if (driverPool) return Promise.resolve(driverPool);
    if (!connecting) {
        connecting = new sql.ConnectionPool(dbConfig).connect()
            .then((p) => { driverPool = p; connecting = null; return p; })
            .catch((e) => { connecting = null; throw e; });
    }
    return connecting;
}

/** 把 ? 占位符转换成 @p0..@pN，并逐个绑定参数 */
function bindParams(request, text, params) {
    let i = 0;
    let n = 0;
    const add = (value) => {
        const name = 'p' + n++;
        const v = value === undefined ? null : value;
        if (v === null) request.input(name, sql.NVarChar, null);
        else request.input(name, v);
        return '@' + name;
    };
    const out = text.replace(/\?/g, () => {
        const value = params[i++];
        if (Array.isArray(value)) {
            // mysql2 习惯：IN (?) 传一个数组，这里展开为 @p0, @p1, ...
            if (value.length === 0) return 'NULL';
            return value.map((x) => add(x)).join(', ');
        }
        return add(value);
    });
    if (i < params.length) {
        throw new Error(`SQL 参数数量不匹配：占位符 ${i} 个，传入 ${params.length} 个`);
    }
    return out;
}

/** BIGINT 列转 Number（主键/外键数值都很小，前端接口仍保持原来的数字类型） */
function normalizeRecordset(recordset) {
    if (!Array.isArray(recordset) || !recordset.columns) return recordset;
    const bigCols = Object.keys(recordset.columns).filter(
        (k) => recordset.columns[k].type && recordset.columns[k].type.name === 'BigInt'
    );
    if (bigCols.length === 0) return recordset;
    for (const row of recordset) {
        for (const k of bigCols) {
            if (typeof row[k] === 'string') row[k] = Number(row[k]);
        }
    }
    return recordset;
}

const sumRowsAffected = (result) => (result.rowsAffected || []).reduce((a, b) => a + b, 0);

/**
 * 在一个连接池 / 事务上执行 SQL。
 * target 可以是 mssql.ConnectionPool（普通查询）或 mssql.Transaction（事务内查询）。
 */
async function runQuery(target, text, params = []) {
    const request = target instanceof sql.Transaction ? new sql.Request(target) : target.request();
    const trimmed = text.trim();
    const isInsert = /^insert\s/i.test(trimmed);
    const isSelect = /^(select|with)\s/i.test(trimmed);

    let sqlText = bindParams(request, text, params);
    if (isInsert) {
        // 取回自增主键，对应 mysql2 的 result.insertId
        sqlText += '; SELECT CAST(SCOPE_IDENTITY() AS BIGINT) AS __insertId';
    }

    const result = await request.query(sqlText);
    const recordsets = result.recordsets || [];

    if (isInsert) {
        const lastSet = recordsets[recordsets.length - 1] || [];
        const insertId = lastSet.length > 0 && lastSet[0].__insertId != null ? Number(lastSet[0].__insertId) : 0;
        return [{ insertId, affectedRows: sumRowsAffected(result) }];
    }
    if (isSelect) {
        const rows = normalizeRecordset(recordsets[0] || []);
        return [rows];
    }
    return [{ affectedRows: sumRowsAffected(result) }];
}

/**
 * 兼容 mysql2 的连接对象：beginTransaction / commit / rollback / release
 * 事务内部用同一个 mssql.Transaction，普通查询走连接池。
 */
async function getConnection() {
    const p = await connect();
    let tx = null;
    return {
        async query(text, params = []) {
            return runQuery(tx || p, text, params);
        },
        async beginTransaction() {
            tx = new sql.Transaction(p);
            await tx.begin(sql.ISOLATION_LEVEL.READ_COMMITTED);
        },
        async commit() {
            if (!tx) return;
            const t = tx;
            tx = null;
            await t.commit();
        },
        async rollback() {
            if (!tx) return;
            const t = tx;
            tx = null;
            try { await t.rollback(); } catch (e) { /* 事务可能已被 SQL Server 回滚 */ }
        },
        release() {
            const t = tx;
            tx = null;
            if (t) t.rollback().catch(() => {});
        }
    };
}

const pool = {
    query: async (text, params = []) => runQuery(await connect(), text, params),
    getConnection,
    async end() {
        if (driverPool) {
            const p = driverPool;
            driverPool = null;
            await p.close();
        }
    }
};

module.exports = pool;
