# 观锦阁 - 汉服电商平台

观锦阁是一个汉服主题的垂直电商平台，采用前后端分离架构。前端包含两套 Vue 3 SPA：前台商城提供首页推荐、多维度商品筛选、购物车、模拟支付、订单追踪等完整购物链路；后台管理系统提供 ECharts 数据仪表盘、商品管理、订单发货、优惠券与轮播图配置、评价审核等运营功能。后端基于 Node.js + Express，14 个路由模块覆盖全部业务，JWT 实现用户与管理员双 Token 认证。数据库采用 SQL Server，设计 20 张数据表，涵盖 SPU/SKU 规格模型、订单流转、营销工具等完整电商场景。

## 功能展示

| | | |
|:---:|:---:|:---:|
| ![](tupian/展示图片01.png) | ![](tupian/展示图片02.png) | ![](tupian/展示图片03.png) |
| ![](tupian/展示图片04.png) | ![](tupian/展示图片05.png) | ![](tupian/展示图片06.png) |
| ![](tupian/展示图片07.png) | ![](tupian/展示图片08.png) | ![](tupian/展示图片09.png) |
| ![](tupian/展示图片10.png) | ![](tupian/展示图片11.png) | ![](tupian/展示图片12.png) |

## 技术栈

| 层级 | 技术 |
|------|------|
| 前端 | Vue 3 + Element Plus + Vue Router + Pinia + Axios + Vite |
| 后端 | Node.js + Express + JWT + Multer |
| 数据库 | SQL Server（2016+，mssql 驱动）+ 20张数据表 |
| 图表 | ECharts 5 |

## 项目结构

```
├── backend/                # Node.js 后端 (端口8090)
│   ├── routes/             # 14个API路由模块
│   ├── middleware/          # JWT认证中间件
│   └── public/             # 传统HTML静态页面
├── frontend-customer/      # Vue3 前台客户端 (端口5173)
├── frontend-admin/         # Vue3 后台管理系统 (端口5174)
└── sqlserver_init.sql      # SQL Server 数据库初始化脚本（20张表 + 索引/外键/触发器 + 初始数据）
```

## 数据库（SQL Server）

后端使用 `mssql` 驱动连接本机 SQL Server（默认端口 1433，库名 `guanjinge`）。

**首次初始化数据库**（需要 Windows 管理员身份运行 sqlcmd，脚本会创建数据库并重建全部表）：

```powershell
cd D:\实训\观锦阁
sqlcmd -S localhost -E -C -f 65001 -i sqlserver_init.sql
```

**连接账号**：数据库登录 `guanjinge_app`（密码 `Guanjinge@2026`，已授予 `guanjinge` 库的 db_owner 权限）。
代码里默认使用该账号，也可用环境变量覆盖：`DB_SERVER`、`DB_PORT`、`DB_NAME`、`DB_USER`、`DB_PASSWORD`。

**启动后端**：

```powershell
cd D:\实训\观锦阁\backend
node app.js
```

> SQL 已全部改为 T-SQL（`OFFSET … FETCH` 分页、`GETDATE()`、`DATEADD`、`MERGE` 等）；
> 保留字表名 `user` 一律写成 `[user]`。连接池封装了 `?` 占位符 → `@pN` 的转换，
> 路由代码仍然可以写 `pool.query(sql, params)`。
