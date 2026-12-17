-- regions: 14 qator
USE TelecomSubscriptionsDB;
GO
SET NOCOUNT ON;
GO

INSERT INTO dbo.regions (region_id, region_name) VALUES
(1, N'Toshkent shahri'),
(2, N'Toshkent viloyati'),
(3, N'Samarqand'),
(4, N'Buxoro'),
(5, N'Andijon'),
(6, N'Farg''ona'),
(7, N'Namangan'),
(8, N'Qashqadaryo'),
(9, N'Surxondaryo'),
(10, N'Xorazm'),
(11, N'Navoiy'),
(12, N'Jizzax'),
(13, N'Sirdaryo'),
(14, N'Qoraqalpog''iston');
GO

PRINT 'regions: 14 qator kiritildi';
GO
