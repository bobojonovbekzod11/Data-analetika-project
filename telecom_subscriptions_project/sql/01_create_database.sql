/* =====================================================================
   TELECOM & SUBSCRIPTIONS ANALYTICS  |  1-QADAM: Baza va jadvallar
   DBMS: Microsoft SQL Server (T-SQL), 2016 SP1 va undan yangi
   ===================================================================== */
USE master;
GO
IF DB_ID(N'TelecomSubscriptionsDB') IS NOT NULL
BEGIN
    ALTER DATABASE TelecomSubscriptionsDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE TelecomSubscriptionsDB;
END
GO
CREATE DATABASE TelecomSubscriptionsDB;
GO
USE TelecomSubscriptionsDB;
GO

-- 1) Viloyatlar (lug'at jadvali)
CREATE TABLE dbo.regions (
    region_id    INT           NOT NULL CONSTRAINT PK_regions PRIMARY KEY,
    region_name  NVARCHAR(50)  NOT NULL CONSTRAINT UQ_regions_name UNIQUE
);

-- 2) Tariflar (lug'at jadvali). data_gb NULL = limitsiz / mavjud emas
CREATE TABLE dbo.plans (
    plan_id      INT           NOT NULL CONSTRAINT PK_plans PRIMARY KEY,
    plan_name    NVARCHAR(50)  NOT NULL CONSTRAINT UQ_plans_name UNIQUE,
    plan_type    NVARCHAR(20)  NOT NULL CONSTRAINT CK_plans_type CHECK (plan_type IN (N'Mobile', N'Internet', N'TV', N'Bundle')),
    monthly_fee  DECIMAL(12,2) NOT NULL CONSTRAINT CK_plans_fee CHECK (monthly_fee > 0),
    data_gb      INT           NULL,
    minutes      INT           NULL,
    sms          INT           NULL
);

-- 3) Mijozlar
CREATE TABLE dbo.customers (
    customer_id          INT           NOT NULL CONSTRAINT PK_customers PRIMARY KEY,
    full_name            NVARCHAR(100) NOT NULL,
    gender               NVARCHAR(10)  NULL CONSTRAINT CK_customers_gender CHECK (gender IN (N'Erkak', N'Ayol')),
    birth_date           DATE          NULL,
    region_id            INT           NOT NULL CONSTRAINT FK_customers_regions REFERENCES dbo.regions(region_id),
    segment              NVARCHAR(20)  NOT NULL CONSTRAINT CK_customers_segment CHECK (segment IN (N'Individual', N'Business')),
    signup_date          DATE          NOT NULL,
    acquisition_channel  NVARCHAR(30)  NOT NULL
);

-- 4) Obunalar (bitta mijozda bir nechta obuna bo'lishi mumkin)
CREATE TABLE dbo.subscriptions (
    subscription_id  INT           NOT NULL CONSTRAINT PK_subscriptions PRIMARY KEY,
    customer_id      INT           NOT NULL CONSTRAINT FK_subs_customers REFERENCES dbo.customers(customer_id),
    plan_id          INT           NOT NULL CONSTRAINT FK_subs_plans REFERENCES dbo.plans(plan_id),
    start_date       DATE          NOT NULL,
    end_date         DATE          NULL,
    status           NVARCHAR(15)  NOT NULL CONSTRAINT CK_subs_status CHECK (status IN (N'Active', N'Cancelled')),
    cancel_reason    NVARCHAR(60)  NULL,
    CONSTRAINT CK_subs_dates CHECK (end_date IS NULL OR end_date >= start_date)
);

-- 5) Oylik foydalanish (2025)
CREATE TABLE dbo.usage_monthly (
    usage_id         INT           NOT NULL CONSTRAINT PK_usage PRIMARY KEY,
    subscription_id  INT           NOT NULL CONSTRAINT FK_usage_subs REFERENCES dbo.subscriptions(subscription_id),
    usage_month      DATE          NOT NULL,   -- oyning 1-kuni
    data_used_gb     DECIMAL(10,2) NOT NULL CONSTRAINT CK_usage_data CHECK (data_used_gb >= 0),
    minutes_used     INT           NOT NULL,
    sms_used         INT           NOT NULL
);

-- 6) To'lovlar (2025)
CREATE TABLE dbo.payments (
    payment_id       INT           NOT NULL CONSTRAINT PK_payments PRIMARY KEY,
    subscription_id  INT           NOT NULL CONSTRAINT FK_pay_subs REFERENCES dbo.subscriptions(subscription_id),
    billing_month    DATE          NOT NULL,   -- qaysi oy uchun hisob
    payment_date     DATE          NOT NULL,
    amount           DECIMAL(12,2) NOT NULL CONSTRAINT CK_pay_amount CHECK (amount > 0),
    payment_method   NVARCHAR(30)  NOT NULL,
    payment_status   NVARCHAR(10)  NOT NULL CONSTRAINT CK_pay_status CHECK (payment_status IN (N'Paid', N'Late', N'Failed'))
);

-- 7) Qo'llab-quvvatlash murojaatlari
CREATE TABLE dbo.support_tickets (
    ticket_id          INT           NOT NULL CONSTRAINT PK_tickets PRIMARY KEY,
    customer_id        INT           NOT NULL CONSTRAINT FK_tickets_customers REFERENCES dbo.customers(customer_id),
    created_date       DATE          NOT NULL,
    category           NVARCHAR(40)  NOT NULL,
    resolution_hours   DECIMAL(6,1)  NOT NULL,
    satisfaction_score TINYINT       NOT NULL CONSTRAINT CK_tickets_score CHECK (satisfaction_score BETWEEN 1 AND 5)
);
GO

-- Tezlashtirish uchun indekslar (JOIN va filtrlash ustunlari)
CREATE INDEX IX_customers_region   ON dbo.customers(region_id);
CREATE INDEX IX_subs_customer      ON dbo.subscriptions(customer_id);
CREATE INDEX IX_subs_plan_status   ON dbo.subscriptions(plan_id, status) INCLUDE (start_date, end_date);
CREATE INDEX IX_usage_sub_month    ON dbo.usage_monthly(subscription_id, usage_month);
CREATE INDEX IX_pay_sub            ON dbo.payments(subscription_id) INCLUDE (billing_month, amount, payment_status);
CREATE INDEX IX_pay_month_status   ON dbo.payments(billing_month, payment_status) INCLUDE (amount);
CREATE INDEX IX_tickets_customer   ON dbo.support_tickets(customer_id);
GO
PRINT N'Baza va jadvallar muvaffaqiyatli yaratildi.';
GO
