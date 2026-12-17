-- plans: 10 qator
USE TelecomSubscriptionsDB;
GO
SET NOCOUNT ON;
GO

INSERT INTO dbo.plans (plan_id, plan_name, plan_type, monthly_fee, data_gb, minutes, sms) VALUES
(1, N'Mobil Start', N'Mobile', 29000, 5, 200, 50),
(2, N'Mobil Standart', N'Mobile', 49000, 15, 500, 100),
(3, N'Mobil Premium', N'Mobile', 89000, 40, 1500, 300),
(4, N'Mobil Cheksiz', N'Mobile', 129000, 100, 3000, 500),
(5, N'Uy Interneti 50', N'Internet', 119000, NULL, 0, 0),
(6, N'Uy Interneti 100', N'Internet', 149000, NULL, 0, 0),
(7, N'Uy Interneti 200', N'Internet', 199000, NULL, 0, 0),
(8, N'TV Paket', N'TV', 59000, NULL, 0, 0),
(9, N'Oila Bundle', N'Bundle', 249000, 30, 1000, 200),
(10, N'Biznes Mobil', N'Mobile', 99000, 60, 2000, 300);
GO

PRINT 'plans: 10 qator kiritildi';
GO
