# Telecom & Subscriptions Analytics (T-SQL)

**Mavzu:** Telekommunikatsiya kompaniyasi obunalarini (mobil aloqa, uy interneti, TV, bundle) T-SQL yordamida tahlil qilish.
**Davr:** 2025-yil (01.01.2025 - 31.12.2025)
**Vosita:** Microsoft SQL Server (T-SQL) + SSMS yoki Azure Data Studio

> Diqqat: ma'lumotlar **sintetik** (Python orqali yaratilgan, `tools/generate_data.py`). Bu haqiqiy operator ma'lumoti emas, o'quv loyihasi uchun tayyorlangan.

## Papka tuzilmasi

```
telecom_subscriptions_project/
├── README.md                      <- shu fayl
├── sql/
│   ├── 01_create_database.sql     <- baza, jadvallar, cheklovlar, indekslar
│   ├── 02_insert_regions.sql      <- 14 viloyat
│   ├── 03_insert_plans.sql        <- 10 tarif
│   ├── 04_insert_customers.sql    <- 1200 mijoz
│   ├── 05_insert_subscriptions.sql<- 1813 obuna
│   ├── 06_insert_usage_monthly.sql<- 13 031 oylik foydalanish yozuvi
│   ├── 07_insert_payments.sql     <- 13 898 to'lov
│   ├── 08_insert_support_tickets.sql <- 1312 murojaat
│   ├── 09_data_quality_checks.sql <- ma'lumot sifatini tekshirish
│   ├── 10_analysis_queries.sql    <- ASOSIY TAHLIL (Q1-Q16)
│   └── 11_views_functions_procedures.sql <- view, funksiya, protseduralar
├── data/                          <- bir xil ma'lumotlar CSV formatda (Excel / Power BI uchun)
├── charts/                        <- 7 ta tayyor grafik (PNG)
├── docs/PROJECT_REPORT.md         <- to'liq hisobot (natijalar, xulosa, tavsiyalar, himoya savollari)
└── tools/generate_data.py         <- ma'lumot generatori (seed=42, qayta yaratish mumkin)
```

## Ishga tushirish (3 qadam)

1. SSMS (SQL Server Management Studio) yoki Azure Data Studio ni oching va serverga ulaning.
2. `sql/` papkasidagi fayllarni **raqamlar tartibida** (01 -> 11) birin-ketin oching va **Execute (F5)** bosing.
3. `10_analysis_queries.sql` ni **bo'lim-bo'lim** ishga tushiring (kerakli so'rovni belgilab F5). Har bir so'rov tepasida nima qilishi izohlangan.

Eslatma: `01_create_database.sql` bazani **o'chirib qayta yaratadi** (`TelecomSubscriptionsDB`). `CREATE OR ALTER` uchun SQL Server 2016 SP1 yoki yangiroq versiya kerak.

## Ma'lumotlar bazasi sxemasi (ER)

```
regions (1) ──< customers (1) ──< subscriptions >── (1) plans
                    │                   │
                    │                   ├──< usage_monthly
                    │                   └──< payments
                    └──< support_tickets
```

| Jadval | Mazmuni | Qatorlar |
|---|---|---|
| regions | Viloyatlar | 14 |
| plans | Tariflar (Mobile, Internet, TV, Bundle) | 10 |
| customers | Mijozlar (Individual / Business) | 1200 |
| subscriptions | Obunalar, holati (Active / Cancelled), bekor qilish sababi | 1813 |
| usage_monthly | Oylik trafik, daqiqa, SMS | 13 031 |
| payments | To'lovlar (Paid / Late / Failed) | 13 898 |
| support_tickets | Murojaatlar va mamnunlik bahosi (1-5) | 1312 |

## Tahlil qilingan savollar (10_analysis_queries.sql)

| # | Savol | Texnika |
|---|---|---|
| Q1 | Asosiy KPI lar | subquery |
| Q2 | Oylik daromad va o'sish sur'ati | CTE, LAG, running total |
| Q3 | Qaysi tarif ko'proq daromad va churn beradi? | CTE, JOIN, RANK |
| Q4 | Viloyat / segment / kanal bo'yicha churn | GROUP BY, CASE |
| Q5 | Nega mijozlar ketadi? | SUM() OVER |
| Q6 | Oylik churn darajasi | rekursiv CTE, CROSS APPLY |
| Q7 | Kohort saqlanish tahlili | DATEPART, GROUP BY |
| Q8 | ARPU | AVG, JOIN |
| Q9 | TOP mijozlar va Pareto | RANK, NTILE |
| Q10 | Limitdan oshish, upsell va downgrade nomzodlari | HAVING |
| Q11 | To'lov muammolari va tarif x chorak PIVOT | PIVOT |
| Q12 | Murojaat / mamnunlik va churn | CTE, LEFT JOIN |
| Q13 | Mijozlarni segmentlash (VIP, Sodiq, Xavf ostida...) | NTILE, CASE |
| Q14 | Yosh guruhi va tarif turi | ichma-ich subquery |
| Q15 | CLV (mijozning umr bo'yi qiymati) | CTE, hisoblangan metrika |
| Q16 | Bekor qilingan obunalarning o'rtacha umri | DATEDIFF |

## Power BI / Excel bilan ishlash

`data/` papkasidagi CSV fayllarni to'g'ridan-to'g'ri Power BI yoki Excel ga yuklash mumkin. SQL Server ga ulansangiz, `vw_subscription_details` va `vw_monthly_revenue` view larini dashboard uchun ishlatish qulay.
