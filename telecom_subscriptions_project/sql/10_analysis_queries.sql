/* =====================================================================
   10-QADAM: ASOSIY TAHLIL SO'ROVLARI (T-SQL)
   Tahlil davri: 2025-01-01 ... 2025-12-31
   Daromad = payment_status 'Paid' yoki 'Late' bo'lgan to'lovlar (Failed hisobga olinmaydi)
   Foydalanilgan texnikalar: JOIN, GROUP BY, HAVING, CTE, rekursiv CTE,
   oyna funksiyalari (LAG, RANK, NTILE, SUM OVER), PIVOT, CASE, subquery, CROSS APPLY
   ===================================================================== */
USE TelecomSubscriptionsDB;
GO

/* ---------------------------------------------------------------------
   Q1. Asosiy ko'rsatkichlar (KPI)
   --------------------------------------------------------------------- */
SELECT
    (SELECT COUNT(*) FROM dbo.customers)                                         AS total_customers,
    (SELECT COUNT(*) FROM dbo.subscriptions)                                     AS total_subscriptions,
    (SELECT COUNT(*) FROM dbo.subscriptions WHERE status = N'Active')            AS active_subscriptions,
    (SELECT COUNT(*) FROM dbo.subscriptions WHERE status = N'Cancelled')         AS cancelled_subscriptions,
    CAST(100.0 * (SELECT COUNT(*) FROM dbo.subscriptions WHERE status = N'Cancelled')
               / (SELECT COUNT(*) FROM dbo.subscriptions) AS DECIMAL(5,2))       AS churn_pct,
    (SELECT SUM(amount) FROM dbo.payments WHERE payment_status IN (N'Paid', N'Late')) AS revenue_2025,
    (SELECT COUNT(*) FROM dbo.support_tickets)                                   AS total_tickets;
GO

/* ---------------------------------------------------------------------
   Q2. Oylik daromad, o'sish sur'ati (LAG) va jamg'arma (running total)
   --------------------------------------------------------------------- */
WITH monthly AS (
    SELECT billing_month,
           SUM(amount)                    AS revenue,
           COUNT(DISTINCT subscription_id) AS paying_subs
    FROM dbo.payments
    WHERE payment_status IN (N'Paid', N'Late')
    GROUP BY billing_month
)
SELECT billing_month,
       revenue,
       paying_subs,
       LAG(revenue) OVER (ORDER BY billing_month) AS prev_month_revenue,
       CAST(100.0 * (revenue - LAG(revenue) OVER (ORDER BY billing_month))
                  / NULLIF(LAG(revenue) OVER (ORDER BY billing_month), 0) AS DECIMAL(6,2)) AS mom_growth_pct,
       SUM(revenue) OVER (ORDER BY billing_month ROWS UNBOUNDED PRECEDING) AS cumulative_revenue
FROM monthly
ORDER BY billing_month;
GO

/* ---------------------------------------------------------------------
   Q3. Tariflar samaradorligi: obunalar, churn va daromad
   --------------------------------------------------------------------- */
WITH plan_subs AS (
    SELECT p.plan_id, p.plan_name, p.plan_type, p.monthly_fee,
           COUNT(*) AS total_subs,
           SUM(CASE WHEN s.status = N'Active'    THEN 1 ELSE 0 END) AS active_subs,
           SUM(CASE WHEN s.status = N'Cancelled' THEN 1 ELSE 0 END) AS cancelled_subs
    FROM dbo.plans p
    JOIN dbo.subscriptions s ON s.plan_id = p.plan_id
    GROUP BY p.plan_id, p.plan_name, p.plan_type, p.monthly_fee
),
plan_rev AS (
    SELECT s.plan_id, SUM(pay.amount) AS revenue
    FROM dbo.payments pay
    JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
    WHERE pay.payment_status IN (N'Paid', N'Late')
    GROUP BY s.plan_id
)
SELECT ps.plan_name, ps.plan_type, ps.monthly_fee,
       ps.total_subs, ps.active_subs, ps.cancelled_subs,
       CAST(100.0 * ps.cancelled_subs / ps.total_subs AS DECIMAL(5,2)) AS churn_pct,
       ISNULL(pr.revenue, 0) AS revenue_2025,
       RANK() OVER (ORDER BY ISNULL(pr.revenue, 0) DESC) AS revenue_rank
FROM plan_subs ps
LEFT JOIN plan_rev pr ON pr.plan_id = ps.plan_id
ORDER BY revenue_rank;
GO

/* ---------------------------------------------------------------------
   Q4. Churn: viloyat, segment va jalb qilish kanali bo'yicha
   --------------------------------------------------------------------- */
-- 4a) Viloyatlar
SELECT r.region_name,
       COUNT(*) AS total_subs,
       SUM(CASE WHEN s.status = N'Cancelled' THEN 1 ELSE 0 END) AS cancelled_subs,
       CAST(100.0 * SUM(CASE WHEN s.status = N'Cancelled' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS churn_pct
FROM dbo.subscriptions s
JOIN dbo.customers c ON c.customer_id = s.customer_id
JOIN dbo.regions   r ON r.region_id   = c.region_id
GROUP BY r.region_name
ORDER BY churn_pct DESC;

-- 4b) Segment (Individual / Business)
SELECT c.segment,
       COUNT(*) AS total_subs,
       CAST(100.0 * SUM(CASE WHEN s.status = N'Cancelled' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS churn_pct
FROM dbo.subscriptions s
JOIN dbo.customers c ON c.customer_id = s.customer_id
GROUP BY c.segment;

-- 4c) Jalb qilish kanali
SELECT c.acquisition_channel,
       COUNT(*) AS total_subs,
       CAST(100.0 * SUM(CASE WHEN s.status = N'Cancelled' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS churn_pct
FROM dbo.subscriptions s
JOIN dbo.customers c ON c.customer_id = s.customer_id
GROUP BY c.acquisition_channel
ORDER BY churn_pct DESC;
GO

/* ---------------------------------------------------------------------
   Q5. Bekor qilish sabablari (ulushi bilan)
   --------------------------------------------------------------------- */
SELECT cancel_reason,
       COUNT(*) AS cancelled_subs,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,2)) AS share_pct
FROM dbo.subscriptions
WHERE status = N'Cancelled'
GROUP BY cancel_reason
ORDER BY cancelled_subs DESC;
GO

/* ---------------------------------------------------------------------
   Q6. Oylik churn darajasi (rekursiv CTE bilan 2025 oylarini yaratamiz)
   churn_rate = shu oyda ketganlar / oy boshidagi faol obunalar
   --------------------------------------------------------------------- */
WITH months AS (
    SELECT CAST('2025-01-01' AS DATE) AS m
    UNION ALL
    SELECT DATEADD(MONTH, 1, m) FROM months WHERE m < '2025-12-01'
)
SELECT mo.m AS month_start,
       x.opening_subs,
       y.churned_subs,
       CAST(100.0 * y.churned_subs / NULLIF(x.opening_subs, 0) AS DECIMAL(5,2)) AS monthly_churn_pct
FROM months mo
CROSS APPLY (SELECT COUNT(*) AS opening_subs
             FROM dbo.subscriptions s
             WHERE s.start_date < mo.m AND (s.end_date IS NULL OR s.end_date >= mo.m)) x
CROSS APPLY (SELECT COUNT(*) AS churned_subs
             FROM dbo.subscriptions s
             WHERE s.end_date >= mo.m AND s.end_date < DATEADD(MONTH, 1, mo.m)) y
ORDER BY mo.m;
GO

/* ---------------------------------------------------------------------
   Q7. Kohort tahlili: qaysi chorakda ulangan mijozlar qancha saqlanib qolgan
   --------------------------------------------------------------------- */
SELECT CONCAT(YEAR(start_date), N'-Q', DATEPART(QUARTER, start_date)) AS start_cohort,
       COUNT(*) AS cohort_size,
       SUM(CASE WHEN status = N'Active' THEN 1 ELSE 0 END) AS still_active,
       CAST(100.0 * SUM(CASE WHEN status = N'Active' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS retention_pct
FROM dbo.subscriptions
GROUP BY YEAR(start_date), DATEPART(QUARTER, start_date)
ORDER BY YEAR(start_date), DATEPART(QUARTER, start_date);
GO

/* ---------------------------------------------------------------------
   Q8. ARPU (bitta obunadan o'rtacha oylik daromad): tarif turi va segment
   --------------------------------------------------------------------- */
SELECT p.plan_type, c.segment,
       COUNT(*)                                  AS paid_sub_months,
       SUM(pay.amount)                           AS revenue,
       CAST(AVG(pay.amount * 1.0) AS DECIMAL(12,0)) AS arpu
FROM dbo.payments pay
JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
JOIN dbo.plans         p ON p.plan_id         = s.plan_id
JOIN dbo.customers     c ON c.customer_id     = s.customer_id
WHERE pay.payment_status IN (N'Paid', N'Late')
GROUP BY p.plan_type, c.segment
ORDER BY p.plan_type, c.segment;
GO

/* ---------------------------------------------------------------------
   Q9. Eng qimmatli mijozlar va Pareto (80/20) tahlili
   --------------------------------------------------------------------- */
-- 9a) TOP-10 mijoz
WITH cust_rev AS (
    SELECT c.customer_id, c.full_name, c.segment, SUM(pay.amount) AS revenue
    FROM dbo.payments pay
    JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
    JOIN dbo.customers     c ON c.customer_id     = s.customer_id
    WHERE pay.payment_status IN (N'Paid', N'Late')
    GROUP BY c.customer_id, c.full_name, c.segment
)
SELECT TOP 10 customer_id, full_name, segment, revenue,
       RANK() OVER (ORDER BY revenue DESC) AS rnk
FROM cust_rev
ORDER BY rnk;

-- 9b) Mijozlarni 10 ta teng guruhga (decile) bo'lib, daromad ulushini ko'rish
WITH cust_rev AS (
    SELECT s.customer_id, SUM(pay.amount) AS revenue
    FROM dbo.payments pay
    JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
    WHERE pay.payment_status IN (N'Paid', N'Late')
    GROUP BY s.customer_id
),
d AS (
    SELECT revenue, NTILE(10) OVER (ORDER BY revenue DESC) AS decile FROM cust_rev
)
SELECT decile,
       COUNT(*)     AS customers,
       SUM(revenue) AS revenue,
       CAST(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER () AS DECIMAL(5,2)) AS revenue_share_pct,
       CAST(100.0 * SUM(SUM(revenue)) OVER (ORDER BY decile) / SUM(SUM(revenue)) OVER () AS DECIMAL(5,2)) AS cumulative_share_pct
FROM d
GROUP BY decile
ORDER BY decile;
GO

/* ---------------------------------------------------------------------
   Q10. Internet limiti (data_gb) va overage (limitdan oshish) tahlili
   --------------------------------------------------------------------- */
-- 10a) Tariflar bo'yicha limitdan oshish
SELECT p.plan_name, p.data_gb AS limit_gb,
       COUNT(*) AS usage_rows,
       SUM(CASE WHEN u.data_used_gb > p.data_gb THEN 1 ELSE 0 END) AS months_over_limit,
       CAST(100.0 * SUM(CASE WHEN u.data_used_gb > p.data_gb THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS pct_over_limit,
       CAST(AVG(u.data_used_gb * 100.0 / p.data_gb) AS DECIMAL(6,2)) AS avg_utilization_pct,
       SUM(CASE WHEN u.data_used_gb > p.data_gb THEN CEILING(u.data_used_gb - p.data_gb) * 3000 ELSE 0 END) AS overage_revenue
FROM dbo.usage_monthly u
JOIN dbo.subscriptions s ON s.subscription_id = u.subscription_id
JOIN dbo.plans         p ON p.plan_id         = s.plan_id
WHERE p.data_gb IS NOT NULL
GROUP BY p.plan_name, p.data_gb
ORDER BY pct_over_limit DESC;

-- 10b) UPSELL nomzodlari: oxirgi 6 oyda kamida 3 marta limitdan oshgan faol obunalar
SELECT TOP 20 s.subscription_id, c.full_name, p.plan_name, p.data_gb AS limit_gb,
       COUNT(*) AS months_over_limit,
       CAST(AVG(u.data_used_gb) AS DECIMAL(8,2)) AS avg_used_gb
FROM dbo.usage_monthly u
JOIN dbo.subscriptions s ON s.subscription_id = u.subscription_id
JOIN dbo.plans         p ON p.plan_id         = s.plan_id
JOIN dbo.customers     c ON c.customer_id     = s.customer_id
WHERE p.data_gb IS NOT NULL
  AND s.status = N'Active'
  AND u.usage_month >= '2025-07-01'
  AND u.data_used_gb > p.data_gb
GROUP BY s.subscription_id, c.full_name, p.plan_name, p.data_gb
HAVING COUNT(*) >= 3
ORDER BY months_over_limit DESC, avg_used_gb DESC;

-- 10c) DOWNGRADE xavfi: limitning 30% dan kamini ishlatadigan faol obunalar
SELECT TOP 20 s.subscription_id, c.full_name, p.plan_name, p.monthly_fee,
       CAST(AVG(u.data_used_gb * 100.0 / p.data_gb) AS DECIMAL(6,2)) AS avg_utilization_pct
FROM dbo.usage_monthly u
JOIN dbo.subscriptions s ON s.subscription_id = u.subscription_id
JOIN dbo.plans         p ON p.plan_id         = s.plan_id
JOIN dbo.customers     c ON c.customer_id     = s.customer_id
WHERE p.data_gb IS NOT NULL AND s.status = N'Active'
GROUP BY s.subscription_id, c.full_name, p.plan_name, p.monthly_fee
HAVING COUNT(*) >= 6 AND AVG(u.data_used_gb * 100.0 / p.data_gb) < 30
ORDER BY avg_utilization_pct ASC;
GO

/* ---------------------------------------------------------------------
   Q11. To'lovlar tahlili
   --------------------------------------------------------------------- */
-- 11a) To'lov usuli bo'yicha muvaffaqiyatsiz va kechikkan to'lovlar
SELECT payment_method,
       COUNT(*) AS payments,
       SUM(CASE WHEN payment_status = N'Failed' THEN 1 ELSE 0 END) AS failed,
       SUM(CASE WHEN payment_status = N'Late'   THEN 1 ELSE 0 END) AS late,
       CAST(100.0 * SUM(CASE WHEN payment_status = N'Failed' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS failed_pct,
       CAST(100.0 * SUM(CASE WHEN payment_status = N'Late'   THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS late_pct,
       SUM(CASE WHEN payment_status = N'Failed' THEN amount ELSE 0 END) AS lost_revenue
FROM dbo.payments
GROUP BY payment_method
ORDER BY failed_pct DESC;

-- 11b) PIVOT: tarif turi x chorak bo'yicha daromad
SELECT plan_type, [1] AS Q1, [2] AS Q2, [3] AS Q3, [4] AS Q4
FROM (
    SELECT p.plan_type, DATEPART(QUARTER, pay.billing_month) AS qtr, pay.amount
    FROM dbo.payments pay
    JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
    JOIN dbo.plans         p ON p.plan_id         = s.plan_id
    WHERE pay.payment_status IN (N'Paid', N'Late')
) src
PIVOT (SUM(amount) FOR qtr IN ([1], [2], [3], [4])) pv
ORDER BY plan_type;
GO

/* ---------------------------------------------------------------------
   Q12. Qo'llab-quvvatlash va mijoz ketishi (churn) o'rtasidagi bog'liqlik
   Mijoz "ketgan" = faol obunasi qolmagan mijoz
   --------------------------------------------------------------------- */
-- 12a) Murojaatlar soni bo'yicha ketgan mijozlar ulushi
WITH cust AS (
    SELECT c.customer_id,
           MAX(CASE WHEN s.status = N'Active' THEN 1 ELSE 0 END) AS has_active
    FROM dbo.customers c
    JOIN dbo.subscriptions s ON s.customer_id = c.customer_id
    GROUP BY c.customer_id
),
tk AS (
    SELECT customer_id, COUNT(*) AS tickets, AVG(satisfaction_score * 1.0) AS avg_sat
    FROM dbo.support_tickets
    GROUP BY customer_id
)
SELECT ticket_group,
       COUNT(*) AS customers,
       SUM(CASE WHEN has_active = 0 THEN 1 ELSE 0 END) AS churned_customers,
       CAST(100.0 * SUM(CASE WHEN has_active = 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS churn_pct
FROM (
    SELECT cust.customer_id, cust.has_active,
           CASE WHEN ISNULL(tk.tickets, 0) = 0 THEN N'0 ta murojaat'
                WHEN tk.tickets = 1            THEN N'1 ta murojaat'
                WHEN tk.tickets = 2            THEN N'2 ta murojaat'
                ELSE N'3+ murojaat' END AS ticket_group
    FROM cust
    LEFT JOIN tk ON tk.customer_id = cust.customer_id
) x
GROUP BY ticket_group
ORDER BY ticket_group;

-- 12b) Mamnunlik bahosi (satisfaction) bo'yicha ketgan mijozlar ulushi
WITH cust AS (
    SELECT c.customer_id,
           MAX(CASE WHEN s.status = N'Active' THEN 1 ELSE 0 END) AS has_active
    FROM dbo.customers c
    JOIN dbo.subscriptions s ON s.customer_id = c.customer_id
    GROUP BY c.customer_id
),
sat AS (
    SELECT customer_id, AVG(satisfaction_score * 1.0) AS avg_sat
    FROM dbo.support_tickets
    GROUP BY customer_id
)
SELECT satisfaction_group,
       COUNT(*) AS customers,
       SUM(CASE WHEN has_active = 0 THEN 1 ELSE 0 END) AS churned_customers,
       CAST(100.0 * SUM(CASE WHEN has_active = 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS churn_pct
FROM (
    SELECT cust.customer_id, cust.has_active,
           CASE WHEN sat.avg_sat IS NULL THEN N'0) Murojaat yo''q'
                WHEN sat.avg_sat <= 2.5  THEN N'1) 1.0 - 2.5 (past)'
                WHEN sat.avg_sat <  3.5  THEN N'2) 2.6 - 3.5 (o''rta)'
                ELSE                          N'3) 3.6 - 5.0 (yuqori)' END AS satisfaction_group
    FROM cust
    LEFT JOIN sat ON sat.customer_id = cust.customer_id
) x
GROUP BY satisfaction_group
ORDER BY satisfaction_group;

-- 12c) Murojaat toifalari va o'rtacha mamnunlik (viloyat bo'yicha tarmoq muammolari)
SELECT r.region_name,
       COUNT(*) AS tickets,
       SUM(CASE WHEN t.category = N'Tarmoq sifati' THEN 1 ELSE 0 END) AS network_tickets,
       CAST(100.0 * SUM(CASE WHEN t.category = N'Tarmoq sifati' THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS network_share_pct,
       CAST(AVG(t.satisfaction_score * 1.0) AS DECIMAL(4,2)) AS avg_satisfaction,
       CAST(AVG(t.resolution_hours) AS DECIMAL(6,1)) AS avg_resolution_hours
FROM dbo.support_tickets t
JOIN dbo.customers c ON c.customer_id = t.customer_id
JOIN dbo.regions   r ON r.region_id   = c.region_id
GROUP BY r.region_name
ORDER BY network_share_pct DESC;
GO

/* ---------------------------------------------------------------------
   Q13. Mijozlarni segmentlash (RFM-ga o'xshash): VIP / Sodiq / Standart / Xavf ostida / Ketgan
   --------------------------------------------------------------------- */
WITH spend AS (
    SELECT s.customer_id,
           SUM(CASE WHEN pay.payment_status IN (N'Paid', N'Late') THEN pay.amount ELSE 0 END) AS total_spend,
           SUM(CASE WHEN pay.payment_status = N'Failed' THEN 1 ELSE 0 END) AS failed_payments
    FROM dbo.subscriptions s
    JOIN dbo.payments pay ON pay.subscription_id = s.subscription_id
    GROUP BY s.customer_id
),
act AS (
    SELECT customer_id, SUM(CASE WHEN status = N'Active' THEN 1 ELSE 0 END) AS active_subs
    FROM dbo.subscriptions GROUP BY customer_id
),
sat AS (
    SELECT customer_id, AVG(satisfaction_score * 1.0) AS avg_sat
    FROM dbo.support_tickets GROUP BY customer_id
),
base AS (
    SELECT c.customer_id, c.full_name, a.active_subs,
           ISNULL(sp.total_spend, 0)     AS total_spend,
           ISNULL(sp.failed_payments, 0) AS failed_payments,
           sat.avg_sat,
           NTILE(5) OVER (ORDER BY ISNULL(sp.total_spend, 0) DESC) AS spend_quintile
    FROM dbo.customers c
    JOIN act a        ON a.customer_id   = c.customer_id
    LEFT JOIN spend sp ON sp.customer_id = c.customer_id
    LEFT JOIN sat      ON sat.customer_id = c.customer_id
),
labeled AS (
    SELECT *,
           CASE WHEN active_subs = 0                           THEN N'5) Ketgan'
                WHEN avg_sat <= 2.5 OR failed_payments >= 3    THEN N'4) Xavf ostida'
                WHEN spend_quintile = 1                        THEN N'1) VIP'
                WHEN spend_quintile <= 3                       THEN N'2) Sodiq'
                ELSE                                                N'3) Standart' END AS customer_group
    FROM base
)
SELECT customer_group,
       COUNT(*) AS customers,
       CAST(AVG(total_spend) AS DECIMAL(14,0)) AS avg_spend,
       SUM(total_spend) AS total_spend
FROM labeled
GROUP BY customer_group
ORDER BY customer_group;
GO

/* ---------------------------------------------------------------------
   Q14. Yosh guruhi va tarif turi (faqat Individual mijozlar)
   --------------------------------------------------------------------- */
SELECT age_group, plan_type, COUNT(*) AS subscriptions
FROM (
    SELECT plan_type,
           CASE WHEN age < 20 THEN N'16-19'
                WHEN age < 30 THEN N'20-29'
                WHEN age < 40 THEN N'30-39'
                WHEN age < 50 THEN N'40-49'
                ELSE N'50+' END AS age_group
    FROM (
        SELECT p.plan_type, DATEDIFF(YEAR, c.birth_date, '2025-12-31') AS age
        FROM dbo.subscriptions s
        JOIN dbo.customers c ON c.customer_id = s.customer_id
        JOIN dbo.plans     p ON p.plan_id     = s.plan_id
        WHERE c.birth_date IS NOT NULL
    ) a
) b
GROUP BY age_group, plan_type
ORDER BY age_group, plan_type;
GO

/* ---------------------------------------------------------------------
   Q15. Mijozning umr bo'yi qiymati (CLV) - soddalashtirilgan model
   CLV = ARPU / oylik churn  =  ARPU x kutilayotgan yashash muddati (oy)
   --------------------------------------------------------------------- */
WITH exposure AS (
    SELECT p.plan_type,
           COUNT(*) AS sub_months,
           AVG(CASE WHEN pay.payment_status IN (N'Paid', N'Late') THEN pay.amount * 1.0 END) AS arpu
    FROM dbo.payments pay
    JOIN dbo.subscriptions s ON s.subscription_id = pay.subscription_id
    JOIN dbo.plans         p ON p.plan_id         = s.plan_id
    GROUP BY p.plan_type
),
cancels AS (
    SELECT p.plan_type, COUNT(*) AS cancelled_2025
    FROM dbo.subscriptions s
    JOIN dbo.plans p ON p.plan_id = s.plan_id
    WHERE s.end_date BETWEEN '2025-01-01' AND '2025-12-31'
    GROUP BY p.plan_type
)
SELECT e.plan_type,
       CAST(e.arpu AS DECIMAL(12,0)) AS arpu,
       c.cancelled_2025,
       e.sub_months,
       CAST(c.cancelled_2025 * 1.0 / e.sub_months AS DECIMAL(8,5)) AS monthly_churn_rate,
       CAST(e.sub_months * 1.0 / NULLIF(c.cancelled_2025, 0) AS DECIMAL(8,1)) AS expected_lifetime_months,
       CAST(e.arpu * e.sub_months / NULLIF(c.cancelled_2025, 0) AS DECIMAL(14,0)) AS clv
FROM exposure e
LEFT JOIN cancels c ON c.plan_type = e.plan_type
ORDER BY clv DESC;
GO

/* ---------------------------------------------------------------------
   Q16. Bekor qilingan obunalarning o'rtacha yashash muddati (oy)
   --------------------------------------------------------------------- */
SELECT p.plan_name,
       COUNT(*) AS cancelled_subs,
       CAST(AVG(DATEDIFF(MONTH, s.start_date, s.end_date) * 1.0) AS DECIMAL(5,1)) AS avg_lifetime_months
FROM dbo.subscriptions s
JOIN dbo.plans p ON p.plan_id = s.plan_id
WHERE s.status = N'Cancelled'
GROUP BY p.plan_name
ORDER BY avg_lifetime_months;
GO
