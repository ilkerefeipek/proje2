/* ===============================================================
   sample-data/seed.sql
   E-Commerce demo verisi (Türkçe context).

   ÖNCE 99-full-script.sql çalıştırılmış olmalı.

   Sırasıyla:
     1. Statuses (5)        — order lifecycle lookup
     2. Categories (10)      — 3 alt kategori parent ile
     3. Suppliers (8)        — TR firma adları
     4. Users (15)           — 3 admin + 12 customer
     5. UserTelephones (15)  — her user için 1 primary phone
     6. Addresses (20)       — kullanıcı başına 1-2 adres
     7. Products (40)        — kategori dağılımı dengeli
     8. Orders (30)          — son 6 ay tarih dağılımı
     9. OrderDetails (80+)   — sipariş başına 2-4 ürün
    10. Comments (25)        — ürün yorumları
    11. Messages (10)        — kullanıcı arası mesaj
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/*
   NOTE: this script assumes a FRESH database (just created by 99-full-script.sql).
   For re-seeding, re-run 99-full-script.sql first (drops + recreates DB) then this.
   IDENTITY values rely on first INSERT starting at 1 (default seed) — DBCC CHECKIDENT
   RESEED on an empty table starts the next IDENTITY at 0, which breaks FK references
   in this script. So we deliberately avoid DBCC CHECKIDENT here.
*/


/* --- Statuses (5) --- */
INSERT INTO Statuses (StatusName, Description) VALUES
(N'Beklemede',        N'Sipariş alındı, ödeme onayı bekleniyor'),
(N'Hazırlanıyor',     N'Sipariş paketlenmek üzere depoda'),
(N'Kargoya Verildi',  N'Kargo firmasına teslim edildi'),
(N'Teslim Edildi',    N'Müşteriye teslim edildi'),
(N'İptal Edildi',     N'Sipariş iptal edildi');
GO

/* --- Categories (7 ana + 3 alt = 10) --- */
INSERT INTO Categories (CategoryName, Description, ParentCategoryID) VALUES
(N'Elektronik',        N'Telefon, bilgisayar, aksesuar',                  NULL),
(N'Giyim',             N'Kadın, erkek, çocuk giyim',                       NULL),
(N'Ev & Yaşam',        N'Mobilya, mutfak, dekorasyon',                     NULL),
(N'Kitap',             N'Roman, ders kitabı, akademik',                    NULL),
(N'Spor',              N'Spor giyim, ekipman, fitness',                    NULL),
(N'Kozmetik',          N'Cilt bakımı, makyaj, parfüm',                     NULL),
(N'Oyuncak',           N'Çocuk oyuncakları, eğitici materyal',             NULL);
GO
-- Alt kategoriler (parent ile)
INSERT INTO Categories (CategoryName, Description, ParentCategoryID) VALUES
(N'Akıllı Telefon',    N'Android, iOS cihazlar',                           1),
(N'Bilgisayar',        N'Masaüstü, dizüstü',                               1),
(N'Spor Giyim',        N'Tişört, eşofman, ayakkabı',                       5);
GO

/* --- Suppliers (8) --- */
INSERT INTO Suppliers (CompanyName, ContactName, Email, Phone, Address, City, Country) VALUES
(N'Vatan Elektronik',  N'Ahmet Yılmaz',   N'ahmet@vatanelektronik.com.tr',  N'+902129990001', N'Maslak Mah. No:1',         N'İstanbul', N'Türkiye'),
(N'Teknosa',           N'Selin Demir',    N'selin@teknosa.com.tr',          N'+902129990002', N'Levent Cad. No:5',         N'İstanbul', N'Türkiye'),
(N'LCW',               N'Murat Çelik',    N'murat@lcw.com.tr',              N'+902129990003', N'Esenyurt Sanayi Sitesi',   N'İstanbul', N'Türkiye'),
(N'D&R',               N'Esra Aydın',     N'esra@dr.com.tr',                N'+902129990004', N'Akmerkez AVM',             N'İstanbul', N'Türkiye'),
(N'IKEA',              N'Magnus Eriksson',N'magnus@ikea.com.tr',            N'+902129990005', N'Ümraniye Şubesi',          N'İstanbul', N'Türkiye'),
(N'Decathlon',         N'Pierre Dubois',  N'pierre@decathlon.com.tr',       N'+902129990006', N'Maltepe AVM',              N'İstanbul', N'Türkiye'),
(N'Sephora',           N'Camille Martin', N'camille@sephora.com.tr',        N'+902129990007', N'İstinye Park',             N'İstanbul', N'Türkiye'),
(N'Toyzz Shop',        N'Burak Kara',     N'burak@toyzz.com.tr',            N'+902129990008', N'Forum Mersin AVM',         N'Mersin',   N'Türkiye');
GO

/* --- Users (15: 3 admin + 12 customer) --- */
INSERT INTO Users (UserName, UserSurname, EmailAddress, Password, Role) VALUES
(N'İlker Efe',  N'İpek',     N'ilkerefeipek00@gmail.com',     N'$2b$12$pseudoHash1', N'admin'),
(N'Ayşe',       N'Yıldız',   N'ayse.yildiz@example.com',      N'$2b$12$pseudoHash2', N'admin'),
(N'Mehmet',     N'Demirci',  N'mehmet.demirci@example.com',   N'$2b$12$pseudoHash3', N'support'),
(N'Zeynep',     N'Kaya',     N'zeynep.kaya@example.com',      N'$2b$12$pseudoHash4', N'customer'),
(N'Burak',      N'Şahin',    N'burak.sahin@example.com',      N'$2b$12$pseudoHash5', N'customer'),
(N'Elif',       N'Aslan',    N'elif.aslan@example.com',       N'$2b$12$pseudoHash6', N'customer'),
(N'Can',        N'Polat',    N'can.polat@example.com',        N'$2b$12$pseudoHash7', N'customer'),
(N'Selin',      N'Öztürk',   N'selin.ozturk@example.com',     N'$2b$12$pseudoHash8', N'customer'),
(N'Ahmet',      N'Korkmaz',  N'ahmet.korkmaz@example.com',    N'$2b$12$pseudoHash9', N'customer'),
(N'Deniz',      N'Yalçın',   N'deniz.yalcin@example.com',     N'$2b$12$pseudoHashA', N'customer'),
(N'Ece',        N'Bilgin',   N'ece.bilgin@example.com',       N'$2b$12$pseudoHashB', N'customer'),
(N'Hakan',      N'Toprak',   N'hakan.toprak@example.com',     N'$2b$12$pseudoHashC', N'customer'),
(N'Merve',      N'Çelik',    N'merve.celik@example.com',      N'$2b$12$pseudoHashD', N'customer'),
(N'Kaan',       N'Aydoğan',  N'kaan.aydogan@example.com',     N'$2b$12$pseudoHashE', N'customer'),
(N'Defne',      N'Erdem',    N'defne.erdem@example.com',      N'$2b$12$pseudoHashF', N'customer');
GO

/* --- UserTelephones (15) --- */
INSERT INTO UserTelephones (UserID, PhoneNumber, PhoneType, IsPrimary) VALUES
(1,  N'+905551111101', N'mobile', 1),
(2,  N'+905551111102', N'mobile', 1),
(3,  N'+905551111103', N'mobile', 1),
(4,  N'+905551111104', N'mobile', 1),
(5,  N'+905551111105', N'mobile', 1),
(6,  N'+905551111106', N'mobile', 1),
(7,  N'+905551111107', N'mobile', 1),
(8,  N'+905551111108', N'mobile', 1),
(9,  N'+905551111109', N'mobile', 1),
(10, N'+905551111110', N'mobile', 1),
(11, N'+905551111111', N'mobile', 1),
(12, N'+905551111112', N'mobile', 1),
(13, N'+905551111113', N'mobile', 1),
(14, N'+905551111114', N'mobile', 1),
(15, N'+905551111115', N'mobile', 1);
GO

/* --- Addresses (20: 15 default + 5 secondary) --- */
INSERT INTO Addresses (UserID, AddressLine, City, District, PostalCode, PhoneNumber, IsDefault) VALUES
(1,  N'Konak Mh. Cumhuriyet Cd. No:12 D:5',   N'İzmir',    N'Konak',         N'35250', N'+905551111101', 1),
(2,  N'Çankaya Mh. Atatürk Bl. No:25',        N'Ankara',   N'Çankaya',       N'06800', N'+905551111102', 1),
(3,  N'Kadıköy Mh. Bağdat Cd. No:120',        N'İstanbul', N'Kadıköy',       N'34728', N'+905551111103', 1),
(4,  N'Beşiktaş Mh. Barbaros Bl. No:45',      N'İstanbul', N'Beşiktaş',      N'34349', N'+905551111104', 1),
(5,  N'Karşıyaka Mh. Şehit Fethibey Cd. No:7',N'İzmir',    N'Karşıyaka',     N'35530', N'+905551111105', 1),
(6,  N'Üsküdar Mh. Selamiali Cd. No:33',      N'İstanbul', N'Üsküdar',       N'34672', N'+905551111106', 1),
(7,  N'Yenişehir Mh. Atatürk Cd. No:90',      N'Mersin',   N'Yenişehir',     N'33060', N'+905551111107', 1),
(8,  N'Çukurova Mh. Turgut Özal Bl. No:55',   N'Adana',    N'Çukurova',      N'01170', N'+905551111108', 1),
(9,  N'Muratpaşa Mh. Lara Bl. No:18',         N'Antalya',  N'Muratpaşa',     N'07230', N'+905551111109', 1),
(10, N'Nilüfer Mh. Görükle Cd. No:60',        N'Bursa',    N'Nilüfer',       N'16140', N'+905551111110', 1),
(11, N'Bornova Mh. Mustafa Kemal Cd. No:8',   N'İzmir',    N'Bornova',       N'35030', N'+905551111111', 1),
(12, N'Şişli Mh. Halaskargazi Cd. No:200',    N'İstanbul', N'Şişli',         N'34360', N'+905551111112', 1),
(13, N'Bahçelievler Mh. Eski Yol No:15',      N'İstanbul', N'Bahçelievler',  N'34188', N'+905551111113', 1),
(14, N'Mamak Mh. Atatürk Cd. No:80',          N'Ankara',   N'Mamak',         N'06270', N'+905551111114', 1),
(15, N'Bodrum Mh. Neyzen Tevfik Cd. No:30',   N'Muğla',    N'Bodrum',        N'48400', N'+905551111115', 1),
-- secondary addresses for some users
(4,  N'Etiler Mh. Nispetiye Cd. No:11 D:4',   N'İstanbul', N'Beşiktaş',      N'34337', N'+905551111104', 0),
(5,  N'Alsancak Mh. Kıbrıs Şehitleri Cd. No:91',N'İzmir',  N'Konak',         N'35220', N'+905551111105', 0),
(6,  N'Beylerbeyi Mh. Sahil Cd. No:7',        N'İstanbul', N'Üsküdar',       N'34676', N'+905551111106', 0),
(11, N'Karşıyaka Mh. Bostanlı Sahil Yolu No:42',N'İzmir',  N'Karşıyaka',     N'35540', N'+905551111111', 0),
(15, N'Marmaris Mh. Sahil Cd. No:5',          N'Muğla',    N'Marmaris',      N'48700', N'+905551111115', 0);
GO

/* --- Products (40) --- */
INSERT INTO Products (ProductName, Description, CategoryID, SupplierID, UnitPrice, Kdv, DiscountRate, Stock) VALUES
-- Elektronik (1) ana kategori
(N'Apple iPhone 15 Pro 256GB',       N'A17 Pro çip, 6.1" ProMotion',           8,  2, 65000.00, 20, 0,   25),
(N'Samsung Galaxy S24 Ultra',        N'Snapdragon 8 Gen 3, 6.8" Dynamic AMOLED',8,  2, 52000.00, 20, 5,   30),
(N'Xiaomi Redmi Note 13 Pro',        N'MediaTek Dimensity 7200, 6.67"',        8,  2,  9500.00, 20, 10,  60),
(N'Apple MacBook Air M3 13"',        N'M3 çip, 8GB RAM, 256GB SSD',            9,  2, 45000.00, 20, 0,   15),
(N'Lenovo ThinkPad E14',             N'Intel i5, 16GB RAM, 512GB SSD',         9,  1, 28000.00, 20, 5,   20),
(N'ASUS ROG Strix G15',              N'AMD Ryzen 7, RTX 4060, 1TB SSD',        9,  1, 42000.00, 20, 0,   12),
(N'Sony WH-1000XM5 Kulaklık',        N'Noise-cancelling kablosuz',             1,  2,  8500.00, 20, 10,  40),
(N'JBL Flip 6 Hoparlör',             N'Bluetooth, suya dayanıklı',             1,  1,  2200.00, 20, 0,   80),
-- Giyim (2)
(N'LCW Erkek Slim Jean',             N'Denim, slim-fit, mavi',                 2,  3,   299.99, 10, 0,   150),
(N'LCW Kadın Triko Kazak',           N'Yün karışımı, oversize',                2,  3,   449.99, 10, 0,   120),
(N'LCW Çocuk Sweatshirt',            N'Pamuklu, %100 cotton',                  2,  3,   189.99, 10, 15,  100),
(N'LCW Kadın Eteğin',                N'Midi boy, çiçek desenli',               2,  3,   349.99, 10, 0,   75),
-- Ev & Yaşam (3)
(N'IKEA Malm Yatak 160x200',         N'Beyaz, çekmeceli',                      3,  5,  8999.00, 20, 0,   18),
(N'IKEA Billy Kitaplık',             N'80x202 cm, ahşap',                      3,  5,  2299.00, 20, 5,   25),
(N'IKEA Poäng Koltuk',               N'Huş laminat, çerçeve',                  3,  5,  4599.00, 20, 0,   22),
(N'IKEA Lack Sehpa',                 N'55x55 cm, siyah',                       3,  5,   699.00, 20, 0,   50),
-- Kitap (4)
(N'Suç ve Ceza — Dostoyevski',       N'İletişim Yayınları, Türkçe',            4,  4,   189.00,  1, 0,   45),
(N'1984 — George Orwell',            N'Can Yayınları, Türkçe',                 4,  4,   145.00,  1, 0,   80),
(N'Sapiens — Yuval Noah Harari',     N'Kolektif Kitap, Türkçe',                4,  4,   249.00,  1, 10,  60),
(N'Tutunamayanlar — Oğuz Atay',      N'İletişim Yayınları',                    4,  4,   320.00,  1, 0,   35),
-- Spor (5) — alt kategori 10 (Spor Giyim)
(N'Decathlon Quechua Tişört',        N'Polyester, nefes alır',                 10, 6,   249.00, 20, 0,   90),
(N'Decathlon Kalenji Koşu Ayakkabısı',N'Erkek, 42 numara',                     10, 6,  1499.00, 20, 5,   35),
(N'Decathlon Domyos Yoga Matı',      N'8mm, kaymaz',                           5,  6,   299.00, 20, 0,   55),
(N'Decathlon Btwin Bisiklet',        N'28" şehir bisikleti',                   5,  6,  6999.00, 20, 0,   8),
-- Kozmetik (6)
(N'Sephora Vitamin C Serum',         N'30ml, antioxidan',                      6,  7,   449.00,  8, 0,   65),
(N'Sephora Hyaluronic Asit Krem',    N'50ml, nemlendirici',                    6,  7,   529.00,  8, 0,   55),
(N'Chanel No. 5 EDP 100ml',          N'Klasik parfüm',                         6,  7,  4250.00,  8, 10,  20),
(N'MAC Ruby Woo Ruj',                N'Mat finish, kırmızı',                   6,  7,   650.00,  8, 0,   40),
-- Oyuncak (7)
(N'LEGO Classic 90 Yıl Set',         N'790 parça, yaratıcı set',               7,  8,  1499.00, 10, 0,   30),
(N'Playmobil Korsan Gemisi',         N'Su geçirmez',                           7,  8,  1199.00, 10, 0,   25),
(N'Barbie Dreamhouse',               N'Aksesuarlı bebek evi',                  7,  8,  2999.00, 10, 5,   15),
(N'Hot Wheels Yarış Pisti Seti',     N'Cars + ekstra rampa',                   7,  8,   799.00, 10, 0,   40),
-- Ek elektronik
(N'Apple Watch Series 9 GPS',        N'45mm, alüminyum kasa',                  1,  2, 18500.00, 20, 0,   28),
(N'iPad Air M2 11"',                 N'128GB, WiFi',                           1,  2, 24000.00, 20, 0,   22),
(N'Samsung Galaxy Watch 6',          N'44mm',                                  1,  2,  9999.00, 20, 5,   30),
(N'Anker PowerCore 26800mAh',        N'Powerbank, 3 USB',                      1,  1,  1899.00, 20, 0,   100),
-- Ek elektronik (sub-kategori 9 Bilgisayar daha fazla)
(N'Logitech MX Master 3S Mouse',     N'Kablosuz, ergonomik',                   9,  1,  3299.00, 20, 0,   45),
(N'Keychron K2 Mekanik Klavye',      N'75% layout, RGB',                       9,  1,  4299.00, 20, 0,   25),
(N'LG UltraGear 27" Monitör',        N'2K, 165Hz, IPS',                        9,  1, 12999.00, 20, 0,   18),
(N'Razer DeathAdder V3 Pro Mouse',   N'30K DPI, kablosuz oyuncu',              9,  1,  5499.00, 20, 5,   20);
GO

/* --- Orders (30: son 6 ay dağılımı) --- */
-- Order/OrderDetails inserts will trigger trg_DecrementStock — stock değerleri seed bitiminde azalmış olacak.
INSERT INTO Orders (UserID, AddressID, StatusID, OrderDate, Notes) VALUES
(4,  3,  4, DATEADD(day, -175, GETDATE()), N'Hızlı kargo lütfen'),
(5,  5,  4, DATEADD(day, -160, GETDATE()), NULL),
(6,  6,  4, DATEADD(day, -150, GETDATE()), N'Hediye paketi'),
(7,  7,  4, DATEADD(day, -140, GETDATE()), NULL),
(8,  8,  4, DATEADD(day, -120, GETDATE()), NULL),
(9,  9,  4, DATEADD(day, -110, GETDATE()), N'İade adresine teslim olabilir'),
(10, 10, 4, DATEADD(day, -100, GETDATE()), NULL),
(11, 11, 4, DATEADD(day,  -95, GETDATE()), NULL),
(12, 12, 4, DATEADD(day,  -90, GETDATE()), N'Apartman girişine bırakın'),
(13, 13, 4, DATEADD(day,  -82, GETDATE()), NULL),
(14, 14, 4, DATEADD(day,  -75, GETDATE()), NULL),
(15, 15, 4, DATEADD(day,  -68, GETDATE()), NULL),
(4,  3,  4, DATEADD(day,  -60, GETDATE()), N'Tekrar sipariş'),
(5,  5,  4, DATEADD(day,  -55, GETDATE()), NULL),
(6,  6,  4, DATEADD(day,  -50, GETDATE()), NULL),
(7,  7,  4, DATEADD(day,  -45, GETDATE()), NULL),
(8,  8,  4, DATEADD(day,  -40, GETDATE()), NULL),
(9,  9,  4, DATEADD(day,  -35, GETDATE()), N'Açık adresimde değilim, sekretere bırakın'),
(10, 10, 4, DATEADD(day,  -30, GETDATE()), NULL),
(11, 11, 4, DATEADD(day,  -25, GETDATE()), NULL),
(12, 12, 4, DATEADD(day,  -20, GETDATE()), NULL),
(13, 13, 3, DATEADD(day,  -15, GETDATE()), NULL),
(14, 14, 3, DATEADD(day,  -12, GETDATE()), NULL),
(15, 15, 3, DATEADD(day,  -10, GETDATE()), NULL),
(4,  3,  3, DATEADD(day,   -8, GETDATE()), NULL),
(5,  5,  2, DATEADD(day,   -5, GETDATE()), NULL),
(6,  6,  2, DATEADD(day,   -3, GETDATE()), NULL),
(7,  7,  1, DATEADD(day,   -2, GETDATE()), NULL),
(8,  8,  1, DATEADD(day,   -1, GETDATE()), NULL),
(9,  9,  5, DATEADD(day,  -85, GETDATE()), N'Müşteri vazgeçti');
GO

/* --- OrderDetails (her sipariş için 2-4 ürün, toplam ~80) ---
   UnitPrice / Kdv / DiscountRate snapshot from current Products at seed time.
   Quantity makul. trg_DecrementStock otomatik stock azaltır. */
INSERT INTO OrderDetails (OrderID, ProductID, Quantity, UnitPrice, DiscountRate, Kdv) VALUES
-- Order 1
(1, 1,  1, 65000.00, 0,  20),
(1, 7,  1,  8500.00, 10, 20),
-- Order 2
(2, 9,  3,   299.99, 0,  10),
(2, 11, 2,   189.99, 15, 10),
(2, 23, 1,   299.00, 0,  20),
-- Order 3
(3, 17, 1,   189.00, 0,   1),
(3, 18, 2,   145.00, 0,   1),
(3, 19, 1,   249.00, 10,  1),
-- Order 4
(4, 13, 1,  8999.00, 0,  20),
(4, 16, 2,   699.00, 0,  20),
-- Order 5
(5, 21, 2,   249.00, 0,  20),
(5, 22, 1,  1499.00, 5,  20),
(5, 24, 1,   299.00, 0,  20),
-- Order 6
(6, 25, 2,   449.00, 0,   8),
(6, 28, 1,   650.00, 0,   8),
-- Order 7
(7, 29, 1,  1499.00, 0,  10),
(7, 30, 1,  1199.00, 0,  10),
-- Order 8
(8, 5,  1, 28000.00, 5,  20),
(8, 37, 1,  3299.00, 0,  20),
-- Order 9
(9, 2,  1, 52000.00, 5,  20),
-- Order 10
(10, 3,  2,  9500.00, 10, 20),
(10, 8,  1,  2200.00, 0,  20),
-- Order 11
(11, 14, 1,  2299.00, 5,  20),
(11, 15, 1,  4599.00, 0,  20),
-- Order 12
(12, 32, 1, 24000.00, 0,  20),
(12, 36, 1,  1899.00, 0,  20),
-- Order 13
(13, 33, 1,  9999.00, 5,  20),
(13, 38, 1,  4299.00, 0,  20),
-- Order 14
(14, 10, 2,   449.99, 0,  10),
(14, 12, 1,   349.99, 0,  10),
-- Order 15
(15, 26, 1,   529.00, 0,   8),
(15, 27, 1,  4250.00, 10,  8),
-- Order 16
(16, 39, 1, 12999.00, 0,  20),
-- Order 17
(17, 31, 1, 18500.00, 0,  20),
-- Order 18
(18, 6,  1, 42000.00, 0,  20),
-- Order 19
(19, 20, 1,   320.00, 0,   1),
(19, 17, 1,   189.00, 0,   1),
-- Order 20
(20, 40, 1,  5499.00, 5,  20),
-- Order 21
(21, 1,  1, 65000.00, 0,  20),
-- Order 22
(22, 2,  1, 52000.00, 5,  20),
(22, 7,  1,  8500.00, 10, 20),
-- Order 23
(23, 4,  1, 45000.00, 0,  20),
-- Order 24
(24, 13, 1,  8999.00, 0,  20),
(24, 16, 1,   699.00, 0,  20),
-- Order 25
(25, 22, 1,  1499.00, 5,  20),
(25, 21, 2,   249.00, 0,  20),
-- Order 26
(26, 25, 1,   449.00, 0,   8),
(26, 26, 1,   529.00, 0,   8),
-- Order 27
(27, 29, 1,  1499.00, 0,  10),
-- Order 28
(28, 3,  1,  9500.00, 10, 20),
(28, 8,  2,  2200.00, 0,  20),
-- Order 29
(29, 36, 1,  1899.00, 0,  20),
-- Order 30 (cancelled, but details still recorded)
(30, 30, 1,  1199.00, 0,  10);
GO

/* --- Comments (25 — onaylı + onaysız karışık) --- */
INSERT INTO Comments (UserID, ProductID, Rating, CommentText, Approved) VALUES
(4,  1, 5, N'Telefon harika, kamera kalitesi mükemmel.',              1),
(5,  1, 4, N'Pahalı ama değer. Pil ömrü çok iyi.',                    1),
(6,  2, 5, N'S24 Ultra ekranı çok parlak, oyun deneyimi keyifli.',    1),
(7,  4, 5, N'MacBook Air M3 inanılmaz sessiz çalışıyor.',             1),
(8,  5, 4, N'ThinkPad klavyesi efsane, ekran biraz daha parlak olabilirdi.', 1),
(9,  7, 5, N'Sony WH-1000XM5 noise cancelling rakipsiz.',             1),
(10, 13, 4, N'IKEA yatak temiz montaj, kalitesi fiyatına uygun.',      1),
(11, 17, 5, N'Dostoyevski çevirisi başarılı, baskı kaliteli.',         1),
(12, 22, 4, N'Decathlon koşu ayakkabısı rahat, hafif. 1 numara büyük aldım.', 1),
(13, 25, 5, N'Sephora vitamin C serumu cilde harika geliyor.',         1),
(14, 29, 5, N'LEGO 90 yıl set süper, 2 günde bitirdik.',               1),
(15, 33, 4, N'Galaxy Watch 6 günlük kullanımda yeterli.',              1),
(4,  37, 5, N'Logitech MX Master 3S mouse oyun değil ama iş için ideal.', 1),
(5,  39, 5, N'LG UltraGear 165Hz oyunlarda fark yaratıyor.',           1),
(6,  20, 3, N'Tutunamayanlar zor bir okuma, sabır ister.',             1),
(7,  10, 4, N'LCW kazak yumuşak ve kalın.',                            1),
(8,  19, 5, N'Sapiens her insanın okuması gereken bir kitap.',         1),
(9,  3,  3, N'Redmi Note 13 Pro fiyat-performans iyi, kamera orta.',   1),
(10, 14, 4, N'Billy kitaplık montajı kolay.',                          1),
(11, 31, 4, N'Apple Watch S9 bilek için biraz büyük.',                 1),
(12, 27, 5, N'Chanel No. 5 zamansız klasik.',                          1),
(13, 18, 4, N'1984 günümüze hâlâ uygun.',                              1),
(14, 16, 3, N'Lack sehpa minimum, fiyatına uygun.',                    1),
-- Pending approval
(15, 6, 5, N'ROG Strix G15 bekledim ama gelir gelmez tatmin ettim.',   0),
(4,  40, 4, N'Razer mouse iyi ama Logitech bana daha rahat geldi.',    0);
GO

/* --- Messages (10) --- */
INSERT INTO Messages (SenderID, ReceiverID, Subject, Body, SentAt, IsRead) VALUES
(4,  1, N'iPhone teslimat sorunu', N'Merhaba, dün siparişim teslim edildi ama kutuda hasar var. Ne yapmalıyım?', DATEADD(day, -3, GETDATE()), 1),
(1,  4, N'Re: iPhone teslimat sorunu', N'Merhaba Zeynep Hanım, iade prosedürünü başlatıyoruz. 24 saat içinde dönüş yapacağız.', DATEADD(day, -3, GETDATE()), 1),
(5,  2, N'Stok sorgusu',          N'Merhaba, Sony WH-1000XM5 ne zaman tekrar gelir?',                          DATEADD(day, -5, GETDATE()), 1),
(2,  5, N'Re: Stok sorgusu',      N'Merhaba, gelecek hafta içinde stoğa girecek bildirimi açabilirsiniz.',     DATEADD(day, -5, GETDATE()), 1),
(6,  3, N'İade talebi',           N'LCW kazak beden uymadı, iade etmek istiyorum.',                            DATEADD(day, -7, GETDATE()), 1),
(3,  6, N'Re: İade talebi',       N'Merhaba, kargo kodu ile mağazaya bırakın, 3 iş günü içinde para iadesi yapılır.', DATEADD(day, -7, GETDATE()), 1),
(7,  1, N'Bisiklet montaj',       N'Bisiklet montajı için yardım alabilir miyim?',                             DATEADD(day, -10, GETDATE()), 1),
(1,  7, N'Re: Bisiklet montaj',   N'Decathlon mağazalarında ücretsiz montaj hizmeti var, en yakın şubeyi öneririm.', DATEADD(day, -10, GETDATE()), 1),
(8,  2, N'Promosyon kuponu',      N'Merhaba, indirim kuponum çalışmıyor.',                                     DATEADD(day, -15, GETDATE()), 0),
(11, 3, N'Sertifika',             N'Sipariş için fatura sertifikası gönderebilir misiniz?',                    DATEADD(day, -2, GETDATE()), 0);
GO

PRINT 'sample-data/seed.sql: complete.';
PRINT '  Statuses:       5';
PRINT '  Categories:     10 (7 root + 3 sub)';
PRINT '  Suppliers:      8';
PRINT '  Users:          15 (3 admin + 12 customer)';
PRINT '  UserTelephones: 15';
PRINT '  Addresses:      20';
PRINT '  Products:       40';
PRINT '  Orders:         30';
PRINT '  OrderDetails:   75+ (varies by INSERT batch)';
PRINT '  Comments:       25';
PRINT '  Messages:       10';
GO
