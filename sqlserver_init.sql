-- ============================================================
-- 观锦阁古装服饰商城 - SQL Server 数据库初始化脚本
-- 适用：SQL Server 2016 及以上（本机验证：SQL Server 2025）
-- 用法：sqlcmd -S localhost -E -C -i sqlserver_init.sql   或  在 SSMS 中打开执行
-- 说明：包含 20 张表、主键/唯一索引/外键、update_time 自动更新触发器，以及当前库中的数据快照
-- ============================================================

IF DB_ID(N'guanjinge') IS NULL
BEGIN
    CREATE DATABASE [guanjinge];
END
GO

USE [guanjinge];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ------------------------------------------------------------
-- 0. 清理旧对象（先删外键，再删表；触发器随表一起删除）
-- ------------------------------------------------------------
DECLARE @dropFk NVARCHAR(MAX) = N'';
SELECT @dropFk += N'ALTER TABLE ' + QUOTENAME(OBJECT_SCHEMA_NAME(parent_object_id)) + N'.' + QUOTENAME(OBJECT_NAME(parent_object_id)) + N' DROP CONSTRAINT ' + QUOTENAME(name) + N';' FROM sys.foreign_keys;
EXEC sp_executesql @dropFk;
GO
DECLARE @dropTbl NVARCHAR(MAX) = N'';
SELECT @dropTbl += N'DROP TABLE ' + QUOTENAME(OBJECT_SCHEMA_NAME(object_id)) + N'.' + QUOTENAME(name) + N';' FROM sys.tables WHERE is_ms_shipped = 0;
EXEC sp_executesql @dropTbl;
GO

-- ------------------------------------------------------------
-- 1. 表结构
-- ------------------------------------------------------------
DROP TABLE IF EXISTS [admin];
CREATE TABLE [admin] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [username] NVARCHAR(100) NOT NULL,
    [password] NVARCHAR(256) NOT NULL,
    [nickname] NVARCHAR(100) NULL,
    [avatar] NVARCHAR(510) NULL,
    [phone] NVARCHAR(40) NULL,
    [email] NVARCHAR(200) NULL,
    [role] NVARCHAR(40) NULL DEFAULT (N'admin'),
    [status] SMALLINT NULL DEFAULT ((1)),
    [last_login_time] DATETIME2(0) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__admin] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [banner];
CREATE TABLE [banner] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [title] NVARCHAR(200) NULL,
    [image_url] NVARCHAR(510) NOT NULL,
    [link_url] NVARCHAR(510) NULL,
    [sort_order] INT NULL DEFAULT ((0)),
    [status] SMALLINT NULL DEFAULT ((1)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__banner] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [category];
CREATE TABLE [category] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [name] NVARCHAR(100) NOT NULL,
    [parent_id] BIGINT NULL,
    [level] INT NULL DEFAULT ((1)),
    [icon] NVARCHAR(510) NULL,
    [banner_url] NVARCHAR(510) NULL,
    [sort_order] INT NULL DEFAULT ((0)),
    [status] SMALLINT NULL DEFAULT ((1)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__category] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [coupon];
CREATE TABLE [coupon] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [name] NVARCHAR(200) NOT NULL,
    [type] SMALLINT NULL DEFAULT ((1)),
    [full_amount] DECIMAL(10,2) NULL DEFAULT ((0.00)),
    [reduce_amount] DECIMAL(10,2) NULL DEFAULT ((0.00)),
    [total_count] INT NULL DEFAULT ((0)),
    [received_count] INT NULL DEFAULT ((0)),
    [used_count] INT NULL DEFAULT ((0)),
    [per_limit] INT NULL DEFAULT ((1)),
    [start_time] DATETIME2(0) NOT NULL,
    [end_time] DATETIME2(0) NOT NULL,
    [status] SMALLINT NULL DEFAULT ((1)),
    [description] NVARCHAR(1000) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__coupon] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [sms_code];
CREATE TABLE [sms_code] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [phone] NVARCHAR(40) NOT NULL,
    [code] NVARCHAR(20) NOT NULL,
    [type] NVARCHAR(40) NULL DEFAULT (N'login'),
    [used] SMALLINT NULL DEFAULT ((0)),
    [expire_time] DATETIME2(0) NOT NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__sms_code] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [sys_config];
CREATE TABLE [sys_config] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [config_key] NVARCHAR(200) NOT NULL,
    [config_value] NVARCHAR(MAX) NULL,
    [description] NVARCHAR(510) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__sys_config] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [user];
CREATE TABLE [user] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [username] NVARCHAR(100) NOT NULL,
    [password] NVARCHAR(256) NOT NULL,
    [phone] NVARCHAR(40) NOT NULL,
    [nickname] NVARCHAR(100) NULL,
    [avatar] NVARCHAR(510) NULL,
    [gender] SMALLINT NULL DEFAULT ((0)),
    [birthday] DATE NULL,
    [email] NVARCHAR(200) NULL,
    [status] SMALLINT NULL DEFAULT ((1)),
    [last_login_time] DATETIME2(0) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__user] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [address];
CREATE TABLE [address] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [receiver_name] NVARCHAR(100) NOT NULL,
    [receiver_phone] NVARCHAR(40) NOT NULL,
    [province] NVARCHAR(100) NOT NULL,
    [city] NVARCHAR(100) NOT NULL,
    [district] NVARCHAR(100) NOT NULL,
    [detail] NVARCHAR(510) NOT NULL,
    [zip_code] NVARCHAR(20) NULL,
    [is_default] SMALLINT NULL DEFAULT ((0)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__address] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [order_master];
CREATE TABLE [order_master] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [order_no] NVARCHAR(64) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [total_amount] DECIMAL(10,2) NOT NULL,
    [freight] DECIMAL(10,2) NULL DEFAULT ((0.00)),
    [coupon_discount] DECIMAL(10,2) NULL DEFAULT ((0.00)),
    [real_amount] DECIMAL(10,2) NOT NULL,
    [pay_method] NVARCHAR(40) NULL,
    [pay_no] NVARCHAR(128) NULL,
    [pay_time] DATETIME2(0) NULL,
    [pay_deadline] DATETIME2(0) NULL,
    [status] SMALLINT NULL DEFAULT ((0)),
    [receiver_name] NVARCHAR(100) NULL,
    [receiver_phone] NVARCHAR(40) NULL,
    [receiver_address] NVARCHAR(1000) NULL,
    [invoice_type] SMALLINT NULL DEFAULT ((0)),
    [invoice_title] NVARCHAR(400) NULL,
    [invoice_tax_no] NVARCHAR(100) NULL,
    [logistics_company] NVARCHAR(100) NULL,
    [logistics_no] NVARCHAR(100) NULL,
    [buyer_message] NVARCHAR(1000) NULL,
    [admin_note] NVARCHAR(1000) NULL,
    [finish_time] DATETIME2(0) NULL,
    [cancel_time] DATETIME2(0) NULL,
    [cancel_reason] NVARCHAR(1000) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__order_master] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [product];
CREATE TABLE [product] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [name] NVARCHAR(400) NOT NULL,
    [subtitle] NVARCHAR(400) NULL,
    [category_id] BIGINT NOT NULL,
    [brand] NVARCHAR(100) NULL DEFAULT (N'观锦阁'),
    [description] NVARCHAR(MAX) NULL,
    [price] DECIMAL(10,2) NOT NULL,
    [promotion_price] DECIMAL(10,2) NULL,
    [stock] INT NULL DEFAULT ((0)),
    [sales_count] INT NULL DEFAULT ((0)),
    [cover_image] NVARCHAR(510) NULL,
    [dynasty] NVARCHAR(40) NULL,
    [fabric] NVARCHAR(200) NULL,
    [craft] NVARCHAR(200) NULL,
    [color] NVARCHAR(100) NULL,
    [size_info] NVARCHAR(MAX) NULL,
    [keyword] NVARCHAR(1000) NULL,
    [is_hot] SMALLINT NULL DEFAULT ((0)),
    [is_new] SMALLINT NULL DEFAULT ((0)),
    [is_recommend] SMALLINT NULL DEFAULT ((0)),
    [status] SMALLINT NULL DEFAULT ((1)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__product] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [user_coupon];
CREATE TABLE [user_coupon] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [coupon_id] BIGINT NOT NULL,
    [status] SMALLINT NULL DEFAULT ((1)),
    [use_time] DATETIME2(0) NULL,
    [order_no] NVARCHAR(64) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__user_coupon] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [favorite];
CREATE TABLE [favorite] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [product_id] BIGINT NOT NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__favorite] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [footprint];
CREATE TABLE [footprint] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [product_id] BIGINT NOT NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__footprint] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [product_image];
CREATE TABLE [product_image] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [product_id] BIGINT NOT NULL,
    [image_url] NVARCHAR(510) NOT NULL,
    [type] SMALLINT NULL DEFAULT ((1)),
    [sort_order] INT NULL DEFAULT ((0)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__product_image] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [product_sku];
CREATE TABLE [product_sku] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [product_id] BIGINT NOT NULL,
    [sku_name] NVARCHAR(200) NOT NULL,
    [spec_json] NVARCHAR(1000) NULL,
    [price] DECIMAL(10,2) NOT NULL,
    [stock] INT NULL DEFAULT ((0)),
    [image] NVARCHAR(510) NULL,
    [status] SMALLINT NULL DEFAULT ((1)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__product_sku] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [refund];
CREATE TABLE [refund] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [order_no] NVARCHAR(64) NOT NULL,
    [order_id] BIGINT NOT NULL,
    [user_id] BIGINT NOT NULL,
    [refund_no] NVARCHAR(64) NOT NULL,
    [refund_amount] DECIMAL(10,2) NOT NULL,
    [reason] NVARCHAR(1000) NOT NULL,
    [type] SMALLINT NULL DEFAULT ((1)),
    [images] NVARCHAR(2000) NULL,
    [status] SMALLINT NULL DEFAULT ((0)),
    [refuse_reason] NVARCHAR(1000) NULL,
    [return_logistics_company] NVARCHAR(100) NULL,
    [return_logistics_no] NVARCHAR(100) NULL,
    [handle_time] DATETIME2(0) NULL,
    [finish_time] DATETIME2(0) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__refund] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [review];
CREATE TABLE [review] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [order_id] BIGINT NOT NULL,
    [product_id] BIGINT NOT NULL,
    [sku_name] NVARCHAR(200) NULL,
    [star] SMALLINT NOT NULL,
    [content] NVARCHAR(MAX) NULL,
    [images] NVARCHAR(2000) NULL,
    [is_anonymous] SMALLINT NULL DEFAULT ((0)),
    [is_audited] SMALLINT NULL DEFAULT ((0)),
    [reject_reason] NVARCHAR(1000) NULL,
    [seller_reply] NVARCHAR(MAX) NULL,
    [reply_time] DATETIME2(0) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__review] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [cart];
CREATE TABLE [cart] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [user_id] BIGINT NOT NULL,
    [product_id] BIGINT NOT NULL,
    [sku_id] BIGINT NULL,
    [quantity] INT NULL DEFAULT ((1)),
    [selected] SMALLINT NULL DEFAULT ((1)),
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__cart] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [order_item];
CREATE TABLE [order_item] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [order_id] BIGINT NOT NULL,
    [order_no] NVARCHAR(64) NOT NULL,
    [product_id] BIGINT NOT NULL,
    [sku_id] BIGINT NULL,
    [product_name] NVARCHAR(400) NOT NULL,
    [product_image] NVARCHAR(510) NULL,
    [sku_name] NVARCHAR(200) NULL,
    [price] DECIMAL(10,2) NOT NULL,
    [quantity] INT NOT NULL,
    [total_price] DECIMAL(10,2) NOT NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    CONSTRAINT [PK__order_item] PRIMARY KEY CLUSTERED (id)
);
GO

DROP TABLE IF EXISTS [review_append];
CREATE TABLE [review_append] (
    [id] BIGINT IDENTITY(1,1) NOT NULL,
    [review_id] BIGINT NOT NULL,
    [content] NVARCHAR(MAX) NOT NULL,
    [images] NVARCHAR(2000) NULL,
    [is_audited] SMALLINT NULL DEFAULT ((0)),
    [seller_reply] NVARCHAR(MAX) NULL,
    [reply_time] DATETIME2(0) NULL,
    [create_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [update_time] DATETIME2(0) NULL DEFAULT (sysdatetime()),
    [deleted] SMALLINT NULL DEFAULT ((0)),
    CONSTRAINT [PK__review_append] PRIMARY KEY CLUSTERED (id)
);
GO

-- ------------------------------------------------------------
-- 2. 索引
-- ------------------------------------------------------------
CREATE INDEX [idx_user_id] ON [address] (user_id);
CREATE UNIQUE INDEX [uk_username] ON [admin] (username);
CREATE INDEX [fk_cart_product] ON [cart] (product_id);
CREATE INDEX [fk_cart_sku] ON [cart] (sku_id);
CREATE UNIQUE INDEX [uk_user_product_sku] ON [cart] (user_id, product_id, sku_id) WHERE ([sku_id] IS NOT NULL);
CREATE INDEX [fk_category_parent] ON [category] (parent_id);
CREATE INDEX [fk_favorite_product] ON [favorite] (product_id);
CREATE UNIQUE INDEX [uk_user_product] ON [favorite] (user_id, product_id);
CREATE INDEX [fk_footprint_product] ON [footprint] (product_id);
CREATE INDEX [idx_create_time] ON [footprint] (create_time);
CREATE INDEX [idx_user_id] ON [footprint] (user_id);
CREATE UNIQUE INDEX [uk_user_product] ON [footprint] (user_id, product_id);
CREATE INDEX [fk_item_product] ON [order_item] (product_id);
CREATE INDEX [fk_item_sku] ON [order_item] (sku_id);
CREATE INDEX [idx_order_id] ON [order_item] (order_id);
CREATE INDEX [idx_order_no] ON [order_item] (order_no);
CREATE INDEX [idx_pay_deadline] ON [order_master] (pay_deadline);
CREATE INDEX [idx_status] ON [order_master] (status);
CREATE INDEX [idx_user_id] ON [order_master] (user_id);
CREATE UNIQUE INDEX [uk_order_no] ON [order_master] (order_no);
CREATE INDEX [idx_category_id] ON [product] (category_id);
CREATE INDEX [idx_dynasty] ON [product] (dynasty);
CREATE INDEX [idx_price] ON [product] (price);
CREATE INDEX [idx_status] ON [product] (status);
CREATE INDEX [idx_product_id] ON [product_image] (product_id);
CREATE INDEX [idx_product_id] ON [product_sku] (product_id);
CREATE INDEX [fk_refund_order] ON [refund] (order_id);
CREATE INDEX [idx_order_no] ON [refund] (order_no);
CREATE INDEX [idx_user_id] ON [refund] (user_id);
CREATE UNIQUE INDEX [uk_refund_no] ON [refund] (refund_no);
CREATE INDEX [fk_review_order] ON [review] (order_id);
CREATE INDEX [idx_product_id] ON [review] (product_id);
CREATE INDEX [idx_user_id] ON [review] (user_id);
CREATE INDEX [idx_review_id] ON [review_append] (review_id);
CREATE INDEX [idx_phone_type] ON [sms_code] (phone, type);
CREATE UNIQUE INDEX [uk_config_key] ON [sys_config] (config_key);
CREATE UNIQUE INDEX [uk_email] ON [user] (email) WHERE ([email] IS NOT NULL);
CREATE UNIQUE INDEX [uk_phone] ON [user] (phone);
CREATE UNIQUE INDEX [uk_username] ON [user] (username);
CREATE INDEX [idx_coupon_id] ON [user_coupon] (coupon_id);
CREATE INDEX [idx_user_id] ON [user_coupon] (user_id);
GO

-- ------------------------------------------------------------
-- 3. 外键
-- ------------------------------------------------------------
ALTER TABLE [address] ADD CONSTRAINT [fk_address_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [review_append] ADD CONSTRAINT [fk_append_review] FOREIGN KEY ([review_id]) REFERENCES [review] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [cart] ADD CONSTRAINT [fk_cart_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [cart] ADD CONSTRAINT [fk_cart_sku] FOREIGN KEY ([sku_id]) REFERENCES [product_sku] ([id]);
ALTER TABLE [cart] ADD CONSTRAINT [fk_cart_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [category] ADD CONSTRAINT [fk_category_parent] FOREIGN KEY ([parent_id]) REFERENCES [category] ([id]);
ALTER TABLE [favorite] ADD CONSTRAINT [fk_favorite_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [favorite] ADD CONSTRAINT [fk_favorite_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [footprint] ADD CONSTRAINT [fk_footprint_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [footprint] ADD CONSTRAINT [fk_footprint_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [product_image] ADD CONSTRAINT [fk_image_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [order_item] ADD CONSTRAINT [fk_item_order] FOREIGN KEY ([order_id]) REFERENCES [order_master] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [order_item] ADD CONSTRAINT [fk_item_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON UPDATE CASCADE;
ALTER TABLE [order_item] ADD CONSTRAINT [fk_item_sku] FOREIGN KEY ([sku_id]) REFERENCES [product_sku] ([id]) ON DELETE SET NULL;
ALTER TABLE [order_master] ADD CONSTRAINT [fk_order_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]) ON UPDATE CASCADE;
ALTER TABLE [product] ADD CONSTRAINT [fk_product_category] FOREIGN KEY ([category_id]) REFERENCES [category] ([id]) ON UPDATE CASCADE;
ALTER TABLE [refund] ADD CONSTRAINT [fk_refund_order] FOREIGN KEY ([order_id]) REFERENCES [order_master] ([id]) ON UPDATE CASCADE;
ALTER TABLE [refund] ADD CONSTRAINT [fk_refund_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]);
ALTER TABLE [review] ADD CONSTRAINT [fk_review_order] FOREIGN KEY ([order_id]) REFERENCES [order_master] ([id]) ON UPDATE CASCADE;
ALTER TABLE [review] ADD CONSTRAINT [fk_review_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON UPDATE CASCADE;
ALTER TABLE [review] ADD CONSTRAINT [fk_review_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]);
ALTER TABLE [product_sku] ADD CONSTRAINT [fk_sku_product] FOREIGN KEY ([product_id]) REFERENCES [product] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [user_coupon] ADD CONSTRAINT [fk_user_coupon_coupon] FOREIGN KEY ([coupon_id]) REFERENCES [coupon] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE [user_coupon] ADD CONSTRAINT [fk_user_coupon_user] FOREIGN KEY ([user_id]) REFERENCES [user] ([id]) ON DELETE CASCADE ON UPDATE CASCADE;
GO

-- ------------------------------------------------------------
-- 4. 触发器（模拟 MySQL 的 ON UPDATE CURRENT_TIMESTAMP：每次更新自动刷新 update_time）
-- ------------------------------------------------------------
CREATE TRIGGER [TR__address__on_update_timestamp] ON [dbo].[address] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[address] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__admin__on_update_timestamp] ON [dbo].[admin] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[admin] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__banner__on_update_timestamp] ON [dbo].[banner] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[banner] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__cart__on_update_timestamp] ON [dbo].[cart] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[cart] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__category__on_update_timestamp] ON [dbo].[category] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[category] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__coupon__on_update_timestamp] ON [dbo].[coupon] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[coupon] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__order_item__on_update_timestamp] ON [dbo].[order_item] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[order_item] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__order_master__on_update_timestamp] ON [dbo].[order_master] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[order_master] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__product__on_update_timestamp] ON [dbo].[product] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[product] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__product_image__on_update_timestamp] ON [dbo].[product_image] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[product_image] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__product_sku__on_update_timestamp] ON [dbo].[product_sku] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[product_sku] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__refund__on_update_timestamp] ON [dbo].[refund] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[refund] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__review__on_update_timestamp] ON [dbo].[review] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[review] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__review_append__on_update_timestamp] ON [dbo].[review_append] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[review_append] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__sys_config__on_update_timestamp] ON [dbo].[sys_config] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[sys_config] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__user__on_update_timestamp] ON [dbo].[user] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[user] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

CREATE TRIGGER [TR__user_coupon__on_update_timestamp] ON [dbo].[user_coupon] AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t
    SET t.[update_time] = SYSDATETIME()
    FROM [dbo].[user_coupon] AS t
    INNER JOIN inserted AS i ON t.[id] = i.[id]
    INNER JOIN deleted AS d ON t.[id] = d.[id]
    WHERE (t.[update_time] = d.[update_time] OR (t.[update_time] IS NULL AND d.[update_time] IS NULL));
END;
GO

-- ------------------------------------------------------------
-- 5. 数据
-- ------------------------------------------------------------
-- admin（1 行）
SET IDENTITY_INSERT [admin] ON;
INSERT INTO [admin] ([id], [username], [password], [nickname], [avatar], [phone], [email], [role], [status], [last_login_time], [create_time], [update_time], [deleted]) VALUES (1, N'admin', N'0192023a7bbd73250516f069df18b500', N'观锦阁管理员', NULL, N'13800000000', NULL, N'super_admin', 1, '2026-12-15 15:34:26.000', '2026-06-22 08:55:37.000', '2026-12-15 15:34:26.000', 0);
SET IDENTITY_INSERT [admin] OFF;
GO

-- banner（3 行）
SET IDENTITY_INSERT [banner] ON;
INSERT INTO [banner] ([id], [title], [image_url], [link_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (1, N'新品上市 唐风齐胸襦裙', N'/image/碧落星辰唐制大袖衫.webp', N'/product/1', 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:30:12.000', 0);
INSERT INTO [banner] ([id], [title], [image_url], [link_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (2, N'宋制汉服 清雅上新', N'/image/清平调宋制长褙子.png', N'/products?categoryId=2', 2, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:31:13.000', 0);
INSERT INTO [banner] ([id], [title], [image_url], [link_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (3, N'明制婚服 凤冠霞帔', N'/image/凤冠霞帔明制婚服.png', N'/product/3', 3, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:30:12.000', 0);
SET IDENTITY_INSERT [banner] OFF;
GO

-- category（7 行）
SET IDENTITY_INSERT [category] ON;
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (1, N'唐制汉服', NULL, 1, N'👘', NULL, 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (2, N'宋制汉服', NULL, 1, N'🎋', NULL, 2, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (3, N'明制汉服', NULL, 1, N'🏮', NULL, 3, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (4, N'古风婚服', NULL, 1, N'💒', NULL, 4, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (5, N'古风配饰', NULL, 1, N'💎', NULL, 5, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (6, N'改良古装', NULL, 1, N'✨', NULL, 6, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
INSERT INTO [category] ([id], [name], [parent_id], [level], [icon], [banner_url], [sort_order], [status], [create_time], [update_time], [deleted]) VALUES (7, N'古风演出服', NULL, 1, N'🎭', NULL, 7, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:32:23.000', 0);
SET IDENTITY_INSERT [category] OFF;
GO

-- coupon（3 行）
SET IDENTITY_INSERT [coupon] ON;
INSERT INTO [coupon] ([id], [name], [type], [full_amount], [reduce_amount], [total_count], [received_count], [used_count], [per_limit], [start_time], [end_time], [status], [description], [create_time], [update_time], [deleted]) VALUES (1, N'新人大礼包', 2, 0, 8.5, 1000, 1, 0, 1, '2025-01-01 00:00:00.000', '2027-12-31 23:59:59.000', 1, N'新用户专享85折，不限品类', '2026-06-22 08:55:37.000', '2026-11-09 13:42:43.000', 0);
INSERT INTO [coupon] ([id], [name], [type], [full_amount], [reduce_amount], [total_count], [received_count], [used_count], [per_limit], [start_time], [end_time], [status], [description], [create_time], [update_time], [deleted]) VALUES (2, N'满减券-满200减30', 1, 200, 30, 500, 1, 0, 1, '2025-01-01 00:00:00.000', '2027-12-31 23:59:59.000', 1, N'全场通用，满200减30', '2026-06-22 08:55:37.000', '2026-11-09 14:15:59.000', 0);
INSERT INTO [coupon] ([id], [name], [type], [full_amount], [reduce_amount], [total_count], [received_count], [used_count], [per_limit], [start_time], [end_time], [status], [description], [create_time], [update_time], [deleted]) VALUES (3, N'唐风专场-满500减80', 1, 500, 80, 300, 1, 0, 1, '2025-01-01 00:00:00.000', '2027-12-31 23:59:59.000', 1, N'唐制汉服专享，满500减80', '2026-06-22 08:55:37.000', '2026-11-09 14:16:00.000', 0);
SET IDENTITY_INSERT [coupon] OFF;
GO

-- sys_config（4 行）
SET IDENTITY_INSERT [sys_config] ON;
INSERT INTO [sys_config] ([id], [config_key], [config_value], [description], [create_time], [update_time]) VALUES (1, N'freight_free_threshold', N'299', N'免运费门槛(元)', '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000');
INSERT INTO [sys_config] ([id], [config_key], [config_value], [description], [create_time], [update_time]) VALUES (2, N'freight_fee', N'15', N'基础运费(元)', '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000');
INSERT INTO [sys_config] ([id], [config_key], [config_value], [description], [create_time], [update_time]) VALUES (3, N'order_pay_timeout', N'30', N'订单支付超时(分钟)', '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000');
INSERT INTO [sys_config] ([id], [config_key], [config_value], [description], [create_time], [update_time]) VALUES (4, N'site_name', N'观锦阁', N'网站名称', '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000');
SET IDENTITY_INSERT [sys_config] OFF;
GO

-- user（3 行）
SET IDENTITY_INSERT [user] ON;
INSERT INTO [user] ([id], [username], [password], [phone], [nickname], [avatar], [gender], [birthday], [email], [status], [last_login_time], [create_time], [update_time], [deleted]) VALUES (1, N'zhangsan', N'e10adc3949ba59abbe56e057f20f883e', N'13800000001', N'古风爱好者张三', NULL, 1, NULL, NULL, 1, '2026-12-15 15:27:16.000', '2026-06-22 08:55:37.000', '2026-12-15 15:27:16.000', 0);
INSERT INTO [user] ([id], [username], [password], [phone], [nickname], [avatar], [gender], [birthday], [email], [status], [last_login_time], [create_time], [update_time], [deleted]) VALUES (2, N'lisi', N'e10adc3949ba59abbe56e057f20f883e', N'13800000002', N'汉服小李', NULL, 1, NULL, NULL, 1, '2026-11-06 14:15:09.000', '2026-06-22 08:55:37.000', '2026-11-06 14:15:09.000', 0);
INSERT INTO [user] ([id], [username], [password], [phone], [nickname], [avatar], [gender], [birthday], [email], [status], [last_login_time], [create_time], [update_time], [deleted]) VALUES (3, N'123456', N'e10adc3949ba59abbe56e057f20f883e', N'12345678912', N'123456', NULL, 0, NULL, NULL, 1, '2026-09-10 15:12:14.000', '2026-08-26 08:42:44.000', '2026-09-10 15:12:14.000', 0);
SET IDENTITY_INSERT [user] OFF;
GO

-- address（3 行）
SET IDENTITY_INSERT [address] ON;
INSERT INTO [address] ([id], [user_id], [receiver_name], [receiver_phone], [province], [city], [district], [detail], [zip_code], [is_default], [create_time], [update_time], [deleted]) VALUES (1, 1, N'张三', N'13800000001', N'浙江省', N'杭州市', N'西湖区', N'古墩路888号汉服大厦1201室', NULL, 0, '2026-06-22 08:55:37.000', '2026-06-22 22:50:36.000', 1);
INSERT INTO [address] ([id], [user_id], [receiver_name], [receiver_phone], [province], [city], [district], [detail], [zip_code], [is_default], [create_time], [update_time], [deleted]) VALUES (2, 1, N'李浩', N'12312312313', N'湖南省', N'长沙市', N'天心区', N'湖南科技职业学院天心北院 新校区', N'', 1, '2026-06-22 22:50:29.000', '2026-07-04 14:42:34.000', 0);
INSERT INTO [address] ([id], [user_id], [receiver_name], [receiver_phone], [province], [city], [district], [detail], [zip_code], [is_default], [create_time], [update_time], [deleted]) VALUES (3, 3, N'李浩', N'15116877257', N'湖南省', N'长沙市', N'天心区', N'天心大道', N'', 1, '2026-09-10 15:13:17.000', '2026-09-10 15:13:17.000', 0);
SET IDENTITY_INSERT [address] OFF;
GO

-- order_master（10 行）
SET IDENTITY_INSERT [order_master] ON;
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (1, N'202606232145427741', 1, 1635, 0, 0, 1635, N'wechat', N'PAY17822226792615496', '2026-06-23 21:51:19.000', '2026-06-23 22:15:43.000', 1, N'李浩', N'15116877257', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, NULL, NULL, N'', NULL, NULL, NULL, NULL, '2026-06-23 21:45:42.000', '2026-06-23 21:51:19.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (2, N'202606232147232790', 1, 199, 15, 0, 214, N'wechat', N'PAY1782222665664138', '2026-06-23 21:51:05.000', '2026-06-23 22:17:23.000', 6, N'李浩', N'15116877257', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, NULL, NULL, N'', NULL, NULL, NULL, NULL, '2026-06-23 21:47:23.000', '2026-08-26 09:25:52.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (3, N'202606261412457650', 1, 199, 15, 0, 214, N'wechat', N'PAY17824543716954185', '2026-06-26 14:12:51.000', '2026-06-26 14:42:46.000', 1, N'李浩', N'15116877257', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, NULL, NULL, N'', NULL, NULL, NULL, NULL, '2026-06-26 14:12:45.000', '2026-06-26 14:12:51.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (4, N'202606261431316531', 1, 459, 0, 0, 459, N'wechat', N'PAY17824555082643916', '2026-06-26 14:31:48.000', '2026-06-26 15:01:31.000', 1, N'李浩', N'15116877257', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, NULL, NULL, N'', NULL, NULL, NULL, NULL, '2026-06-26 14:31:31.000', '2026-06-26 14:31:48.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (5, N'202607021610565964', 1, 957, 0, 0, 957, N'wechat', N'PAY17829798777826917', '2026-07-02 16:11:17.000', '2026-07-02 16:40:56.000', 2, N'李浩', N'15116877257', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, N'顺丰速运', N'dada', N'', NULL, NULL, NULL, NULL, '2026-07-02 16:10:56.000', '2026-09-10 15:17:21.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (6, N'202607041442467927', 1, 258, 15, 0, 273, NULL, NULL, NULL, '2026-07-04 15:12:47.000', 4, N'李浩', N'12312312313', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, NULL, NULL, N'', NULL, NULL, '2026-12-15 13:41:52.000', N'用户取消', '2026-07-04 14:42:46.000', '2026-12-15 13:41:52.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (7, N'202607041948496634', 1, 774, 0, 0, 774, N'wechat', N'PAY17831657356991230', '2026-07-04 19:48:55.000', '2026-07-04 20:18:49.000', 3, N'李浩', N'12312312313', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, N'顺丰速运', N'123456', N'', NULL, '2026-08-26 09:25:58.000', NULL, NULL, '2026-07-04 19:48:49.000', '2026-08-26 09:26:19.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (8, N'202609101513204887', 3, 129, 15, 0, 144, N'wechat', N'PAY17890245465511001', '2026-09-10 15:15:46.000', '2026-09-10 15:43:20.000', 7, N'李浩', N'15116877257', N'湖南省长沙市天心区天心大道', 0, NULL, NULL, N'顺丰速运', N'123456', N'', NULL, '2026-09-10 15:16:44.000', NULL, NULL, '2026-09-10 15:13:20.000', '2026-09-10 15:16:44.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (9, N'202609111413022515', 1, 359, 0, 0, 359, N'alipay', N'PAY17891071880733603', '2026-09-11 14:13:08.000', '2026-09-11 14:43:03.000', 2, N'李浩', N'12312312313', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, N'顺丰速运', N'adadaad', N'', NULL, NULL, NULL, NULL, '2026-09-11 14:13:03.000', '2026-12-15 13:36:42.000', 0);
INSERT INTO [order_master] ([id], [order_no], [user_id], [total_amount], [freight], [coupon_discount], [real_amount], [pay_method], [pay_no], [pay_time], [pay_deadline], [status], [receiver_name], [receiver_phone], [receiver_address], [invoice_type], [invoice_title], [invoice_tax_no], [logistics_company], [logistics_no], [buyer_message], [admin_note], [finish_time], [cancel_time], [cancel_reason], [create_time], [update_time], [deleted]) VALUES (10, N'202612151335499830', 1, 7397, 0, 80, 7317, N'alipay', N'PAY17973129565242843', '2026-12-15 13:35:56.000', '2026-12-15 14:05:50.000', 2, N'李浩', N'12312312313', N'湖南省长沙市天心区湖南科技职业学院天心北院 新校区', 0, NULL, NULL, N'顺丰速运', N'12345678', N'', NULL, NULL, NULL, NULL, '2026-12-15 13:35:49.000', '2026-12-15 15:34:40.000', 0);
SET IDENTITY_INSERT [order_master] OFF;
GO

-- product（26 行）
SET IDENTITY_INSERT [product] ON;
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (1, N'云裳霓裳齐胸襦裙', N'盛唐气韵 华丽飘逸 观锦阁匠心之作', 1, N'观锦阁', N'<p>采用高品质丝绸与雪纺面料精心制作。上身为对襟短衫搭配齐胸裙，裙身采用渐变染色工艺，色彩如云霞般绚丽。</p><p>面料：真丝雪纺<br/>工艺：手工渐变染色、金银线刺绣<br/>尺码：S/M/L/XL<br/>适用场景：日常出行、古风聚会、摄影写真</p>', 899, 699, 199, 1861, N'/image/云裳霓裳齐胸襦裙.jpg', N'唐', N'真丝雪纺', NULL, N'渐变红', NULL, N'唐制 齐胸襦裙 汉服 渐变 刺绣', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-12-23 16:44:58.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (2, N'清平调宋制长褙子', N'清雅婉约 宋风雅韵 日常通勤汉服', 2, N'观锦阁', N'<p>以宋代清雅风格为设计灵感，选用优质天丝面料，轻薄透气。</p><p>面料：天丝混纺<br/>工艺：线条绣花<br/>尺码：S/M/L/XL<br/>适用场景：日常通勤、茶会雅集</p>', 599, 459, 146, 1204, N'/image/清平调宋制长褙子.png', N'宋', N'天丝混纺', NULL, N'淡蓝色', NULL, N'宋制 长褙子 汉服 日常 清雅', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-26 14:31:31.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (3, N'凤冠霞帔明制婚服', N'明制大婚盛装 龙凤呈祥 十里红妆', 4, N'观锦阁', N'<p>还原明代皇家婚礼形制。包含：霞帔、大衫、马面裙、云肩四件套。</p><p>面料：织锦缎<br/>工艺：盘金绣、珠绣<br/>尺码：定制<br/>适用场景：汉服婚礼</p>', 8999, 6999, 19, 57, N'/image/凤冠霞帔明制婚服.png', N'明', N'织锦缎', NULL, N'正红色', NULL, N'明制 婚服 凤冠霞帔 婚礼 定制', 1, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:35:49.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (4, N'蝶恋花明制马面裙', N'端庄典雅 明制经典 织金妆花', 3, N'观锦阁', N'<p>采用妆花织金工艺，蝴蝶与花卉图案栩栩如生。</p><p>面料：织锦缎<br/>工艺：妆花织金<br/>尺码：S/M/L/XL<br/>适用场景：正式场合、节日庆典</p>', 1299, 999, 80, 650, N'/image/蝶恋花明制马面裙.jpg', N'明', N'织锦缎', NULL, N'藏蓝色', NULL, N'明制 马面裙 妆花 织金 蝴蝶', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (5, N'碧落星辰唐制大袖衫', N'仙气飘飘 唐风大袖 星河璀璨', 1, N'观锦阁', N'<p>采用轻薄真丝面料，袖口与衣摆点缀星辰刺绣，飘逸灵动。</p><p>面料：真丝<br/>工艺：珠片绣<br/>尺码：均码<br/>适用场景：演出、写真、古风走秀</p>', 1599, 1299, 60, 420, N'/image/碧落星辰唐制大袖衫.webp', N'唐', N'真丝', NULL, N'星空蓝', NULL, N'唐制 大袖衫 真丝 刺绣 仙气', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (6, N'墨竹宋制圆领袍', N'文人雅士 宋风儒雅 办公通勤', 2, N'观锦阁', N'<p>以宋代文人服饰为蓝本，融入现代改良设计，适合日常穿着。</p><p>面料：棉麻混纺<br/>工艺：竹叶印花<br/>尺码：S/M/L/XL<br/>适用场景：日常、茶道、书法</p>', 799, 599, 120, 890, N'/image/墨竹宋制圆领袍.webp', N'宋', N'棉麻混纺', NULL, N'墨色', NULL, N'宋制 圆领袍 文人 日常 改良', 0, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (7, N'璎珞锦绣发簪套装', N'古风发饰 手工缠花 精美头饰', 5, N'观锦阁', N'<p>纯手工缠花工艺，包含主簪一支、辅簪两支、发梳一把。</p><p>材质：铜镀金、淡水珍珠、玛瑙<br/>工艺：手工缠花<br/>适用：汉服搭配、古风造型</p>', 299, 199, 296, 2304, N'/image/璎珞锦绣发簪套装.jpeg', N'配饰', N'铜镀金', NULL, N'金色', NULL, N'发簪 配饰 手工 缠花 头饰', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:35:49.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (8, N'步步生莲绣花鞋', N'古风绣鞋 手工苏绣 莲步轻移', 5, N'观锦阁', N'<p>鞋面手工苏绣莲花图案，软底舒适，古风日常两相宜。</p><p>材质：绸缎鞋面、牛皮鞋底<br/>工艺：苏绣<br/>尺码：35-40</p>', 399, 299, 200, 1500, N'/image/步步生莲绣花鞋.webp', N'配饰', N'绸缎', NULL, N'粉色', NULL, N'绣花鞋 苏绣 古风鞋 舒适 手工', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (9, N'霓裳羽衣改良旗袍', N'现代改良 优雅古韵 日常时尚', 6, N'观锦阁', N'<p>将传统旗袍与现代时尚结合，立领盘扣设计搭配A字裙摆。</p><p>面料：丝绒<br/>工艺：盘扣、滚边<br/>尺码：S/M/L/XL</p>', 699, 499, 100, 780, N'/image/霓裳羽衣改良旗袍.webp', N'改良', N'丝绒', NULL, N'酒红色', NULL, N'改良 旗袍 现代 日常 优雅', 0, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (10, N'兰陵王入阵曲演出服', N'舞台风采 华丽复原 将军战袍', 7, N'观锦阁', N'<p>参考北齐兰陵王传说设计，华丽战袍风格舞台装。</p><p>面料：锦缎<br/>工艺：烫金印花<br/>尺码：定制</p>', 2599, 1999, 30, 120, N'/image/兰陵王入阵曲演出服.webp', N'演出服', N'锦缎', NULL, N'金色', NULL, N'演出服 舞台 兰陵王 战袍 华丽', 0, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (11, N'花间集唐风齐腰襦裙', N'唐风雅韵 花间美人 日常可穿', 1, N'观锦阁', N'<p>齐腰设计更显腰身，轻便适合日常出行。</p><p>面料：雪纺<br/>工艺：数码印花<br/>尺码：S/M/L/XL</p>', 599, 459, 180, 1100, N'/image/花间集唐风齐腰襦裙.jpg', N'唐', N'雪纺', NULL, N'鹅黄色', NULL, N'唐制 齐腰 襦裙 印花 日常', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (12, N'飞天敦煌唐制披帛套装', N'敦煌飞天 异域风情 华丽披帛', 1, N'观锦阁', N'<p>敦煌飞天壁画灵感，搭配长披帛飘逸动人。</p><p>面料：真丝 chiffon<br/>工艺：手工渐变染色<br/>尺码：S/M/L</p>', 1299, 999, 70, 680, N'/image/飞天敦煌唐制披帛套装.jpg', N'唐', N'真丝', NULL, N'渐变橙', NULL, N'唐制 敦煌 披帛 异域 华丽', 1, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (13, N'长安十二时辰唐制圆领袍', N'盛唐男装 英武不凡 还原考究', 1, N'观锦阁', N'<p>参考唐代壁画圆领袍形制，男女皆可穿。</p><p>面料：棉麻<br/>工艺：手工盘扣<br/>尺码：S/M/L/XL</p>', 899, 699, 90, 550, N'/image/长安十二时辰唐制圆领袍.webp', N'唐', N'棉麻', NULL, N'深红色', NULL, N'唐制 圆领袍 男装 英武', 0, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (14, N'如梦令宋制百迭裙', N'清雅百迭 层层叠叠 宋风雅韵', 2, N'观锦阁', N'<p>百迭裙设计，层叠飘逸，搭配飞机袖短衫。</p><p>面料：天丝<br/>工艺：手工打褶<br/>尺码：S/M/L</p>', 459, 359, 199, 981, N'/image/如梦令宋制百迭裙.webp', N'宋', N'天丝', NULL, N'浅青色', NULL, N'宋制 百迭裙 天丝 雅致', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-09-11 14:13:02.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (15, N'点绛唇宋制对襟衫', N'轻纱曼妙 婉约动人 宋制经典', 2, N'观锦阁', N'<p>对襟设计，搭配抹胸内搭，宋制经典三件套。</p><p>面料：真丝纱<br/>工艺：手工包边<br/>尺码：S/M/L/XL</p>', 699, 529, 130, 720, N'/image/点绛唇宋制对襟衫.jpg', N'宋', N'真丝纱', NULL, N'粉白色', NULL, N'宋制 对襟衫 真丝 婉约', 0, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (16, N'金缕衣明制立领长衫', N'端庄大方 立领斜襟 大家闺秀', 3, N'观锦阁', N'<p>明制立领长衫，搭配马面裙，尽显端庄气质。</p><p>面料：织锦缎<br/>工艺：盘金绣<br/>尺码：S/M/L/XL</p>', 1599, 1299, 60, 430, N'/image/金缕衣明制立领长衫.jpg', N'明', N'织锦缎', NULL, N'宝蓝色', NULL, N'明制 立领 长衫 端庄 织金', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (17, N'牡丹亭明制比甲', N'比甲马面 明制经典 牡丹纹样', 3, N'观锦阁', N'<p>比甲搭配马面裙，牡丹纹样妆花工艺。</p><p>面料：织锦<br/>工艺：妆花<br/>尺码：S/M/L</p>', 1099, 899, 75, 380, N'/image/牡丹亭明制比甲.jpg', N'明', N'织锦', NULL, N'正红色', NULL, N'明制 比甲 牡丹 妆花', 0, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (18, N'鸳鸯织锦宋制婚服', N'宋制婚礼 鸳鸯比翼 简约典雅', 4, N'观锦阁', N'<p>宋制婚服套装，含褙子、百迭裙、盖头。</p><p>面料：真丝缎<br/>工艺：苏绣鸳鸯<br/>尺码：定制</p>', 5999, 4999, 15, 35, N'/image/鸳鸯织锦宋制婚服.png', N'宋', N'真丝缎', NULL, N'大红色', NULL, N'婚服 宋制 鸳鸯 苏绣', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (19, N'流云百福发冠', N'仿点翠工艺 古典发冠 百福纹样', 5, N'观锦阁', N'<p>仿点翠工艺发冠，百福纹样寓意吉祥。</p><p>材质：铜镀金、珐琅<br/>工艺：仿点翠<br/>适用：汉服婚礼、重要场合</p>', 599, 459, 80, 620, N'/image/流云百福发冠.webp', N'配饰', N'铜镀金', NULL, N'翠蓝色', NULL, N'发冠 点翠 配饰 华丽', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (20, N'如意云肩披帛', N'双层绣花 云肩设计 如意纹样', 5, N'观锦阁', N'<p>双层绣花云肩，如意纹样，可搭配各类汉服。</p><p>材质：丝绸<br/>工艺：双面绣<br/>适用：唐制/明制汉服搭配</p>', 259, 199, 250, 1800, N'/image/如意云肩披帛.jpg', N'配饰', N'丝绸', NULL, N'金色', NULL, N'云肩 披帛 配饰 绣花', 0, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (21, N'宫灯耳坠', N'古风耳饰 宫灯造型 精致玲珑', 5, N'观锦阁', N'<p>宫灯造型耳坠，小巧精致，日常汉服皆宜。</p><p>材质：银镀金、玛瑙<br/>工艺：手工錾刻<br/>适用：日常搭配</p>', 169, 129, 389, 3211, N'/image/宫灯耳坠.jpg', N'配饰', N'银镀金', NULL, N'红色', NULL, N'耳坠 宫灯 精致 日常', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:41:52.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (22, N'竹韵改良汉元素连衣裙', N'汉元素日常 舒适实穿 职场可穿', 6, N'观锦阁', N'<p>汉元素改良连衣裙，保留交领右衽设计，A字裙摆。</p><p>面料：棉麻混纺<br/>尺码：S/M/L/XL</p>', 499, 399, 150, 850, N'/image/竹韵改良汉元素连衣裙.webp', N'改良', N'棉麻', NULL, N'竹青色', NULL, N'改良 连衣裙 日常 汉元素', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (23, N'清风改良阔腿裤套装', N'新中式套装 阔腿裤 通勤百搭', 6, N'观锦阁', N'<p>立领盘扣上衣搭配阔腿裤，新中式风格。</p><p>面料：天丝亚麻<br/>尺码：S/M/L/XL</p>', 599, 459, 120, 680, N'/image/清风改良阔腿裤套装.webp', N'改良', N'天丝亚麻', NULL, N'米白色', NULL, N'改良 阔腿裤 新中式 通勤', 0, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (24, N'贵妃醉酒京剧戏服', N'京剧风格 贵妃华服 舞台精品', 7, N'观锦阁', N'<p>京剧贵妃醉酒风格戏服，重工刺绣。</p><p>面料：重磅真丝<br/>工艺：盘金满绣<br/>尺码：定制</p>', 3999, 2999, 15, 80, N'/image/贵妃醉酒京剧戏服.jpg', N'演出服', N'重磅真丝', NULL, N'明黄色', NULL, N'演出服 京剧 戏服 贵妃', 0, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (25, N'剑舞江湖武侠演出服', N'武侠风格 剑客长衫 潇洒飘逸', 7, N'观锦阁', N'<p>武侠影视演出服，剑客长衫风格。</p><p>面料：厚缎<br/>尺码：定制</p>', 1899, 1499, 25, 95, N'/image/剑舞江湖武侠演出服.webp', N'演出服', N'厚缎', NULL, N'白色', NULL, N'演出服 武侠 剑客 飘逸', 0, 1, 1, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product] ([id], [name], [subtitle], [category_id], [brand], [description], [price], [promotion_price], [stock], [sales_count], [cover_image], [dynasty], [fabric], [craft], [color], [size_info], [keyword], [is_hot], [is_new], [is_recommend], [status], [create_time], [update_time], [deleted]) VALUES (26, N'敦煌飞天舞蹈服', N'飞天舞蹈 飘带设计 舞台首选', 7, N'观锦阁', N'<p>敦煌飞天舞蹈服装，多层飘带设计。</p><p>面料：弹力雪纺<br/>尺码：定制</p>', 2199, 1799, 20, 110, N'/image/敦煌飞天舞蹈服.webp', N'演出服', N'弹力雪纺', NULL, N'渐变彩色', NULL, N'演出服 舞蹈 飞天 飘带', 1, 0, 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:56:40.000', 0);
SET IDENTITY_INSERT [product] OFF;
GO

-- user_coupon（3 行）
SET IDENTITY_INSERT [user_coupon] ON;
INSERT INTO [user_coupon] ([id], [user_id], [coupon_id], [status], [use_time], [order_no], [create_time], [update_time]) VALUES (1, 1, 1, 1, NULL, NULL, '2026-11-09 13:42:43.000', '2026-11-09 13:42:43.000');
INSERT INTO [user_coupon] ([id], [user_id], [coupon_id], [status], [use_time], [order_no], [create_time], [update_time]) VALUES (2, 1, 2, 1, NULL, NULL, '2026-11-09 14:15:59.000', '2026-11-09 14:15:59.000');
INSERT INTO [user_coupon] ([id], [user_id], [coupon_id], [status], [use_time], [order_no], [create_time], [update_time]) VALUES (3, 1, 3, 2, '2026-12-15 13:35:49.000', N'202612151335499830', '2026-11-09 14:16:00.000', '2026-12-15 13:35:49.000');
SET IDENTITY_INSERT [user_coupon] OFF;
GO

-- footprint（9 行）
SET IDENTITY_INSERT [footprint] ON;
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (3, 1, 8, '2026-06-23 15:11:32.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (12, 1, 2, '2026-06-26 14:31:07.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (23, 3, 21, '2026-09-10 15:12:28.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (25, 1, 14, '2026-09-11 14:12:58.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (26, 1, 1, '2026-12-15 15:27:17.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (27, 1, 21, '2026-11-09 13:42:54.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (28, 1, 18, '2026-11-09 14:16:16.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (29, 1, 3, '2026-12-15 15:35:56.000');
INSERT INTO [footprint] ([id], [user_id], [product_id], [create_time]) VALUES (30, 1, 7, '2026-12-15 13:35:40.000');
SET IDENTITY_INSERT [footprint] OFF;
GO

-- product_image（7 行）
SET IDENTITY_INSERT [product_image] ON;
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (1, 1, N'/image/云裳霓裳齐胸襦裙.jpg', 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (2, 1, N'/image/云裳霓裳齐胸襦裙.jpg', 1, 2, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (3, 1, N'/image/云裳霓裳齐胸襦裙.jpg', 1, 3, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (4, 1, N'/image/云裳霓裳齐胸襦裙.jpg', 2, 1, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (5, 2, N'/image/清平调宋制长褙子.png', 1, 1, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (6, 2, N'/image/清平调宋制长褙子.png', 1, 2, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
INSERT INTO [product_image] ([id], [product_id], [image_url], [type], [sort_order], [create_time], [update_time], [deleted]) VALUES (7, 2, N'/image/清平调宋制长褙子.png', 2, 1, '2026-06-22 08:55:37.000', '2026-12-15 15:27:08.000', 0);
SET IDENTITY_INSERT [product_image] OFF;
GO

-- product_sku（9 行）
SET IDENTITY_INSERT [product_sku] ON;
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (1, 1, N'S-渐变红', N'{"size":"S","color":"渐变红"}', 699, 50, NULL, 1, '2026-06-22 08:55:37.000', '2026-12-15 13:56:40.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (2, 1, N'M-渐变红', N'{"size":"M","color":"渐变红"}', 699, 60, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (3, 1, N'L-渐变红', N'{"size":"L","color":"渐变红"}', 699, 40, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (4, 2, N'S-淡蓝色', N'{"size":"S","color":"淡蓝色"}', 459, 35, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (5, 2, N'M-淡蓝色', N'{"size":"M","color":"淡蓝色"}', 459, 50, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (6, 2, N'L-淡蓝色', N'{"size":"L","color":"淡蓝色"}', 459, 30, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (7, 4, N'S-藏蓝色', N'{"size":"S","color":"藏蓝色"}', 999, 25, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (8, 4, N'M-藏蓝色', N'{"size":"M","color":"藏蓝色"}', 999, 30, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
INSERT INTO [product_sku] ([id], [product_id], [sku_name], [spec_json], [price], [stock], [image], [status], [create_time], [update_time], [deleted]) VALUES (9, 4, N'L-藏蓝色', N'{"size":"L","color":"藏蓝色"}', 999, 20, NULL, 1, '2026-06-22 08:55:37.000', '2026-06-22 08:55:37.000', 0);
SET IDENTITY_INSERT [product_sku] OFF;
GO

-- refund（2 行）
SET IDENTITY_INSERT [refund] ON;
INSERT INTO [refund] ([id], [order_no], [order_id], [user_id], [refund_no], [refund_amount], [reason], [type], [images], [status], [refuse_reason], [return_logistics_company], [return_logistics_no], [handle_time], [finish_time], [create_time], [update_time], [deleted]) VALUES (1, N'202606232147232790', 2, 1, N'RF17822229718232260', 214, N'不想要', 1, NULL, 3, NULL, NULL, NULL, '2026-08-26 09:25:52.000', '2026-08-26 09:25:52.000', '2026-06-23 21:56:11.000', '2026-08-26 09:25:52.000', 0);
INSERT INTO [refund] ([id], [order_no], [order_id], [user_id], [refund_no], [refund_amount], [reason], [type], [images], [status], [refuse_reason], [return_logistics_company], [return_logistics_no], [handle_time], [finish_time], [create_time], [update_time], [deleted]) VALUES (2, N'202612151335499830', 10, 1, N'RF17973129692088644', 7317, N'111', 1, N'', 2, N'大额退款需要提前说明
', NULL, NULL, '2026-12-15 13:40:25.000', NULL, '2026-12-15 13:36:09.000', '2026-12-15 13:40:25.000', 0);
SET IDENTITY_INSERT [refund] OFF;
GO

-- review（1 行）
SET IDENTITY_INSERT [review] ON;
INSERT INTO [review] ([id], [user_id], [order_id], [product_id], [sku_name], [star], [content], [images], [is_anonymous], [is_audited], [reject_reason], [seller_reply], [reply_time], [create_time], [update_time], [deleted]) VALUES (1, 1, 7, 21, N'', 5, N'很好', NULL, 0, 1, NULL, N'好的', '2026-08-26 09:27:05.000', '2026-08-26 09:26:19.000', '2026-08-26 09:27:05.000', 0);
SET IDENTITY_INSERT [review] OFF;
GO

-- order_item（13 行）
SET IDENTITY_INSERT [order_item] ON;
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (1, 1, N'202606232145427741', 2, NULL, N'清平调宋制长褙子', N'/image/清平调宋制长褙子.png', NULL, 459, 3, 1377, '2026-06-23 21:45:42.000', '2026-06-23 21:45:42.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (2, 1, N'202606232145427741', 21, NULL, N'宫灯耳坠', N'/image/宫灯耳坠.jpg', NULL, 129, 2, 258, '2026-06-23 21:45:42.000', '2026-06-23 21:45:42.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (3, 2, N'202606232147232790', 7, NULL, N'璎珞锦绣发簪套装', N'/image/璎珞锦绣发簪套装.jpeg', NULL, 199, 1, 199, '2026-06-23 21:47:23.000', '2026-06-23 21:47:23.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (4, 3, N'202606261412457650', 7, NULL, N'璎珞锦绣发簪套装', N'/image/璎珞锦绣发簪套装.jpeg', NULL, 199, 1, 199, '2026-06-26 14:12:45.000', '2026-06-26 14:12:45.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (5, 4, N'202606261431316531', 2, NULL, N'清平调宋制长褙子', N'/image/清平调宋制长褙子.png', NULL, 459, 1, 459, '2026-06-26 14:31:31.000', '2026-06-26 14:31:31.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (6, 5, N'202607021610565964', 1, NULL, N'云裳霓裳齐胸襦裙', N'/image/云裳霓裳齐胸襦裙.jpg', NULL, 699, 1, 699, '2026-07-02 16:10:56.000', '2026-07-02 16:10:56.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (7, 5, N'202607021610565964', 21, NULL, N'宫灯耳坠', N'/image/宫灯耳坠.jpg', NULL, 129, 2, 258, '2026-07-02 16:10:56.000', '2026-07-02 16:10:56.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (8, 6, N'202607041442467927', 21, NULL, N'宫灯耳坠', N'/image/宫灯耳坠.jpg', NULL, 129, 2, 258, '2026-07-04 14:42:46.000', '2026-07-04 14:42:46.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (9, 7, N'202607041948496634', 21, NULL, N'宫灯耳坠', N'/image/宫灯耳坠.jpg', NULL, 129, 6, 774, '2026-07-04 19:48:49.000', '2026-07-04 19:48:49.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (10, 8, N'202609101513204887', 21, NULL, N'宫灯耳坠', N'/image/宫灯耳坠.jpg', NULL, 129, 1, 129, '2026-09-10 15:13:20.000', '2026-09-10 15:13:20.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (11, 9, N'202609111413022515', 14, NULL, N'如梦令宋制百迭裙', N'/image/如梦令宋制百迭裙.webp', NULL, 359, 1, 359, '2026-09-11 14:13:03.000', '2026-09-11 14:13:03.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (12, 10, N'202612151335499830', 3, NULL, N'凤冠霞帔明制婚服', N'/image/凤冠霞帔明制婚服.png', NULL, 6999, 1, 6999, '2026-12-15 13:35:49.000', '2026-12-15 13:35:49.000');
INSERT INTO [order_item] ([id], [order_id], [order_no], [product_id], [sku_id], [product_name], [product_image], [sku_name], [price], [quantity], [total_price], [create_time], [update_time]) VALUES (13, 10, N'202612151335499830', 7, NULL, N'璎珞锦绣发簪套装', N'/image/璎珞锦绣发簪套装.jpeg', NULL, 199, 2, 398, '2026-12-15 13:35:49.000', '2026-12-15 13:35:49.000');
SET IDENTITY_INSERT [order_item] OFF;
GO

PRINT N'观锦阁 SQL Server 初始化完成';
GO