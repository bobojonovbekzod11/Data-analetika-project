/* =====================================================================
   9-QADAM: Ma'lumot sifatini tekshirish (Data Quality)
   Har bir so'rov "0 qator" yoki "0" qaytarsa - muammo yo'q.
   ===================================================================== */
USE TelecomSubscriptionsDB;
GO

-- 1) Jadvallardagi qatorlar soni
SELECT N'regions' AS table_name, COUNT(*) AS row_count FROM dbo.regions
UNION ALL SELECT N'plans',           COUNT(*) FROM dbo.plans
UNION ALL SELECT N'customers',       COUNT(*) FROM dbo.customers
UNION ALL SELECT N'subscriptions',   COUNT(*) FROM dbo.subscriptions
UNION ALL SELECT N'usage_monthly',   COUNT(*) FROM dbo.usage_monthly
UNION ALL SELECT N'payments',        COUNT(*) FROM dbo.payments
UNION ALL SELECT N'support_tickets', COUNT(*) FROM dbo.support_tickets;

-- 2) Mantiqiy nomuvofiqlik: status va end_date mos kelishi kerak
SELECT COUNT(*) AS status_mismatch
FROM dbo.subscriptions
WHERE (status = N'Active' AND end_date IS NOT NULL)
   OR (status = N'Cancelled' AND end_date IS NULL);

-- 3) Bekor qilingan obunada sabab ko'rsatilgan bo'lishi kerak
SELECT COUNT(*) AS cancelled_without_reason
FROM dbo.subscriptions
WHERE status = N'Cancelled' AND cancel_reason IS NULL;

-- 4) Obuna boshlanishi mijoz ro'yxatdan o'tishidan oldin bo'lmasligi kerak
SELECT COUNT(*) AS sub_before_signup
FROM dbo.subscriptions s
JOIN dbo.customers c ON c.customer_id = s.customer_id
WHERE s.start_date < c.signup_date;

-- 5) Dublikat tekshiruvi: bir obuna uchun bir oyda bitta hisob-kitob
SELECT subscription_id, billing_month, COUNT(*) AS cnt
FROM dbo.payments
GROUP BY subscription_id, billing_month
HAVING COUNT(*) > 1;

-- 6) Obuna tugagandan keyin to'lov hisoblanmaganmi?
SELECT COUNT(*) AS payments_after_end
FROM dbo.payments p
JOIN dbo.subscriptions s ON s.subscription_id = p.subscription_id
WHERE s.end_date IS NOT NULL
  AND p.billing_month > DATEFROMPARTS(YEAR(s.end_date), MONTH(s.end_date), 1);

-- 7) NULL qiymatlar hisobi (kerakli ustunlarda)
SELECT
    SUM(CASE WHEN birth_date IS NULL THEN 1 ELSE 0 END) AS null_birth_date,
    SUM(CASE WHEN gender IS NULL THEN 1 ELSE 0 END)     AS null_gender,
    SUM(CASE WHEN segment = N'Business' THEN 1 ELSE 0 END) AS business_customers
FROM dbo.customers;   -- NULL faqat Business mijozlarda kutiladi

-- 8) Tayinlanmagan (obunasiz) mijozlar
SELECT COUNT(*) AS customers_without_subscription
FROM dbo.customers c
WHERE NOT EXISTS (SELECT 1 FROM dbo.subscriptions s WHERE s.customer_id = c.customer_id);
GO
