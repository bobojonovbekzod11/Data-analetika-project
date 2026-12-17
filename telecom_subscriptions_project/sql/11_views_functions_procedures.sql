/* =====================================================================
   11-QADAM: View, funksiya va saqlanadigan protseduralar
   (Power BI / Excel ga ulash va qayta ishlatish uchun)
   ===================================================================== */
USE TelecomSubscriptionsDB;
GO

-- View 1: obunalar haqida to'liq ma'lumot
CREATE OR ALTER VIEW dbo.vw_subscription_details AS
SELECT s.subscription_id, c.customer_id, c.full_name, c.segment, r.region_name,
       p.plan_name, p.plan_type, p.monthly_fee,
       s.start_date, s.end_date, s.status, s.cancel_reason,
       DATEDIFF(MONTH, s.start_date, ISNULL(s.end_date, '2025-12-31')) AS tenure_months
FROM dbo.subscriptions s
JOIN dbo.customers c ON c.customer_id = s.customer_id
JOIN dbo.regions   r ON r.region_id   = c.region_id
JOIN dbo.plans     p ON p.plan_id     = s.plan_id;
GO

-- View 2: oylik daromad (dashboard uchun)
CREATE OR ALTER VIEW dbo.vw_monthly_revenue AS
SELECT pay.billing_month,
       p.plan_type,
       SUM(CASE WHEN pay.payment_status IN (N'Paid', N'Late') THEN pay.amount ELSE 0 END) AS revenue,
       SUM(CASE WHEN pay.payment_status = N'Failed' THEN pay.amount ELSE 0 END)           AS lost_revenue,
       COUNT(DISTINCT pay.subscription_id)                                                AS billed_subs
FROM dbo.payments pay
JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
JOIN dbo.plans         p ON p.plan_id         = s.plan_id
GROUP BY pay.billing_month, p.plan_type;
GO

-- Funksiya: yosh guruhini qaytaradi
CREATE OR ALTER FUNCTION dbo.fn_AgeGroup (@birth_date DATE)
RETURNS NVARCHAR(10)
AS
BEGIN
    DECLARE @age INT = DATEDIFF(YEAR, @birth_date, '2025-12-31');
    DECLARE @result NVARCHAR(10);

    IF @birth_date IS NULL SET @result = N'N/A';
    ELSE IF @age < 20      SET @result = N'16-19';
    ELSE IF @age < 30      SET @result = N'20-29';
    ELSE IF @age < 40      SET @result = N'30-39';
    ELSE IF @age < 50      SET @result = N'40-49';
    ELSE                   SET @result = N'50+';

    RETURN @result;
END;
GO

-- Protsedura 1: bitta mijoz bo'yicha to'liq hisobot
CREATE OR ALTER PROCEDURE dbo.sp_CustomerReport
    @CustomerId INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.customers WHERE customer_id = @CustomerId)
    BEGIN
        RAISERROR (N'Bunday mijoz topilmadi', 16, 1);
        RETURN;
    END;

    -- Mijoz ma'lumoti
    SELECT c.customer_id, c.full_name, c.segment, r.region_name, c.signup_date,
           dbo.fn_AgeGroup(c.birth_date) AS age_group
    FROM dbo.customers c
    JOIN dbo.regions r ON r.region_id = c.region_id
    WHERE c.customer_id = @CustomerId;

    -- Obunalari
    SELECT * FROM dbo.vw_subscription_details WHERE customer_id = @CustomerId;

    -- To'lovlar xulosasi
    SELECT pay.payment_status, COUNT(*) AS payments, SUM(pay.amount) AS total_amount
    FROM dbo.payments pay
    JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
    WHERE s.customer_id = @CustomerId
    GROUP BY pay.payment_status;

    -- Murojaatlari
    SELECT created_date, category, resolution_hours, satisfaction_score
    FROM dbo.support_tickets
    WHERE customer_id = @CustomerId
    ORDER BY created_date;
END;
GO

-- Protsedura 2: berilgan davrda ketgan obunalar (tarif bo'yicha)
CREATE OR ALTER PROCEDURE dbo.sp_ChurnReport
    @FromDate DATE,
    @ToDate   DATE
AS
BEGIN
    SET NOCOUNT ON;
    IF @FromDate > @ToDate
    BEGIN
        RAISERROR (N'Boshlanish sanasi tugash sanasidan katta bo''lmasligi kerak', 16, 1);
        RETURN;
    END;

    SELECT p.plan_name, COUNT(*) AS cancelled_subs,
           CAST(AVG(DATEDIFF(MONTH, s.start_date, s.end_date) * 1.0) AS DECIMAL(5,1)) AS avg_lifetime_months
    FROM dbo.subscriptions s
    JOIN dbo.plans p ON p.plan_id = s.plan_id
    WHERE s.end_date BETWEEN @FromDate AND @ToDate
    GROUP BY p.plan_name
    ORDER BY cancelled_subs DESC;
END;
GO

-- Sinab ko'rish
SELECT TOP 10 * FROM dbo.vw_subscription_details ORDER BY tenure_months DESC;
SELECT * FROM dbo.vw_monthly_revenue ORDER BY billing_month, plan_type;
EXEC dbo.sp_CustomerReport @CustomerId = 1;
EXEC dbo.sp_ChurnReport @FromDate = '2025-07-01', @ToDate = '2025-12-31';
GO
