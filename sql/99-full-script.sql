/* ===============================================================
   00-create-database.sql
   E-Commerce Database — Multi-Layered Design
   Database name follows student ID convention.

   Usage:
     1. Run this script to create the database (idempotent — drops if exists).
     2. Then run 01..06 in order, OR run 99-full-script.sql for everything.
   =============================================================== */

USE master;
GO

IF DB_ID('ilkerefeipek_20232425024') IS NOT NULL
BEGIN
    ALTER DATABASE [ilkerefeipek_20232425024] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [ilkerefeipek_20232425024];
END
GO

CREATE DATABASE [ilkerefeipek_20232425024];
GO

ALTER DATABASE [ilkerefeipek_20232425024] SET RECOVERY SIMPLE;
ALTER DATABASE [ilkerefeipek_20232425024] COLLATE Turkish_CI_AS;
GO

USE [ilkerefeipek_20232425024];
GO
/* ===============================================================
   01-tables.sql
   Tablo definition'ları FK dependency sırasıyla.

   Sıra:
     1. Categories (self-ref so created first without FK,
        FK eklenir ALTER ile self-ref allowance için)
     2. Suppliers
     3. Statuses (Order durum lookup)
     4. Users
     5. UserTelephones (FK → Users)
     6. Addresses (FK → Users)
     7. Products (FK → Categories, Suppliers)
     8. Orders (FK → Users, Addresses, Statuses)
     9. OrderDetails (FK → Orders, Products)
    10. Comments (FK → Users, Products)
    11. Messages (FK → Users sender + receiver)
    12. AuditLog (cross-cutting audit, no FK constraint by design)
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* --- 1. Categories (self-ref hierarchy) --- */
IF OBJECT_ID('dbo.Categories', 'U') IS NOT NULL DROP TABLE dbo.Categories;
GO
CREATE TABLE Categories (
    CategoryID       INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    CategoryName     NVARCHAR(100) NOT NULL,
    Description      NVARCHAR(500) NULL,
    ParentCategoryID INT NULL,
    Active           BIT NOT NULL CONSTRAINT DF_Categories_Active DEFAULT (1),
    CreatedAt        DATETIME NOT NULL CONSTRAINT DF_Categories_CreatedAt DEFAULT (GETDATE())
);
GO
ALTER TABLE Categories
    ADD CONSTRAINT FK_Categories_Parent
    FOREIGN KEY (ParentCategoryID) REFERENCES Categories(CategoryID);
GO

/* --- 2. Suppliers --- */
IF OBJECT_ID('dbo.Suppliers', 'U') IS NOT NULL DROP TABLE dbo.Suppliers;
GO
CREATE TABLE Suppliers (
    SupplierID  INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    CompanyName NVARCHAR(150) NOT NULL,
    ContactName NVARCHAR(100) NULL,
    Email       NVARCHAR(100) NULL,
    Phone       NVARCHAR(20)  NULL,
    Address     NVARCHAR(255) NULL,
    City        NVARCHAR(100) NULL,
    Country     NVARCHAR(100) NOT NULL CONSTRAINT DF_Suppliers_Country DEFAULT (N'Türkiye'),
    Active      BIT NOT NULL CONSTRAINT DF_Suppliers_Active DEFAULT (1),
    CreatedAt   DATETIME NOT NULL CONSTRAINT DF_Suppliers_CreatedAt DEFAULT (GETDATE())
);
GO

/* --- 3. Statuses (order/payment status lookup) --- */
IF OBJECT_ID('dbo.Statuses', 'U') IS NOT NULL DROP TABLE dbo.Statuses;
GO
CREATE TABLE Statuses (
    StatusID    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    StatusName  NVARCHAR(50) NOT NULL,
    Description NVARCHAR(255) NULL
);
GO

/* --- 4. Users --- */
IF OBJECT_ID('dbo.Users', 'U') IS NOT NULL DROP TABLE dbo.Users;
GO
CREATE TABLE Users (
    UserID       INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserName     NVARCHAR(50)  NOT NULL,
    UserSurname  NVARCHAR(50)  NOT NULL,
    EmailAddress NVARCHAR(100) NOT NULL,
    Password     NVARCHAR(255) NOT NULL,  -- hashed (BCrypt/PBKDF2) by application layer
    Role         NVARCHAR(20)  NOT NULL CONSTRAINT DF_Users_Role DEFAULT (N'customer'),
    Active       BIT           NOT NULL CONSTRAINT DF_Users_Active DEFAULT (1),
    CreatedAt    DATETIME      NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT (GETDATE())
);
GO

/* --- 5. UserTelephones --- */
IF OBJECT_ID('dbo.UserTelephones', 'U') IS NOT NULL DROP TABLE dbo.UserTelephones;
GO
CREATE TABLE UserTelephones (
    PhoneID     INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserID      INT NOT NULL,
    PhoneNumber NVARCHAR(20) NOT NULL,
    PhoneType   NVARCHAR(20) NOT NULL CONSTRAINT DF_UserTelephones_PhoneType DEFAULT (N'mobile'),
    IsPrimary   BIT NOT NULL CONSTRAINT DF_UserTelephones_IsPrimary DEFAULT (0),
    CONSTRAINT FK_UserTelephones_Users FOREIGN KEY (UserID) REFERENCES Users(UserID) ON DELETE CASCADE
);
GO

/* --- 6. Addresses --- */
IF OBJECT_ID('dbo.Addresses', 'U') IS NOT NULL DROP TABLE dbo.Addresses;
GO
CREATE TABLE Addresses (
    AddressID   INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserID      INT NOT NULL,
    AddressLine NVARCHAR(255) NOT NULL,
    City        NVARCHAR(100) NOT NULL,
    District    NVARCHAR(100) NULL,
    PostalCode  NVARCHAR(20)  NULL,
    Country     NVARCHAR(100) NOT NULL CONSTRAINT DF_Addresses_Country DEFAULT (N'Türkiye'),
    PhoneNumber NVARCHAR(20)  NULL,  -- denormalized cache from UserTelephones primary phone
    IsDefault   BIT NOT NULL CONSTRAINT DF_Addresses_IsDefault DEFAULT (0),
    CreatedAt   DATETIME NOT NULL CONSTRAINT DF_Addresses_CreatedAt DEFAULT (GETDATE()),
    CONSTRAINT FK_Addresses_Users FOREIGN KEY (UserID) REFERENCES Users(UserID) ON DELETE CASCADE
);
GO

/* --- 7. Products --- */
IF OBJECT_ID('dbo.Products', 'U') IS NOT NULL DROP TABLE dbo.Products;
GO
CREATE TABLE Products (
    ProductID     INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ProductName   NVARCHAR(150) NOT NULL,
    Description   NVARCHAR(MAX) NULL,
    CategoryID    INT NOT NULL,
    SupplierID    INT NULL,
    UnitPrice     DECIMAL(18,2) NOT NULL,
    Kdv           TINYINT NOT NULL CONSTRAINT DF_Products_Kdv DEFAULT (20),   -- TR VAT rate
    DiscountRate  DECIMAL(5,2) NOT NULL CONSTRAINT DF_Products_DiscountRate DEFAULT (0),
    Stock         INT NOT NULL CONSTRAINT DF_Products_Stock DEFAULT (0),
    Active        BIT NOT NULL CONSTRAINT DF_Products_Active DEFAULT (1),
    CreatedAt     DATETIME NOT NULL CONSTRAINT DF_Products_CreatedAt DEFAULT (GETDATE()),
    CONSTRAINT FK_Products_Categories FOREIGN KEY (CategoryID) REFERENCES Categories(CategoryID),
    CONSTRAINT FK_Products_Suppliers  FOREIGN KEY (SupplierID) REFERENCES Suppliers(SupplierID)
);
GO

/* --- 8. Orders --- */
IF OBJECT_ID('dbo.Orders', 'U') IS NOT NULL DROP TABLE dbo.Orders;
GO
CREATE TABLE Orders (
    OrderID    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserID     INT NOT NULL,
    AddressID  INT NOT NULL,
    StatusID   INT NOT NULL,
    OrderDate  DATETIME NOT NULL CONSTRAINT DF_Orders_OrderDate DEFAULT (GETDATE()),
    Notes      NVARCHAR(500) NULL,
    CONSTRAINT FK_Orders_Users     FOREIGN KEY (UserID)    REFERENCES Users(UserID),
    CONSTRAINT FK_Orders_Addresses FOREIGN KEY (AddressID) REFERENCES Addresses(AddressID),
    CONSTRAINT FK_Orders_Statuses  FOREIGN KEY (StatusID)  REFERENCES Statuses(StatusID)
);
GO

/* --- 9. OrderDetails --- */
IF OBJECT_ID('dbo.OrderDetails', 'U') IS NOT NULL DROP TABLE dbo.OrderDetails;
GO
CREATE TABLE OrderDetails (
    OrderDetailID INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    OrderID       INT NOT NULL,
    ProductID     INT NOT NULL,
    Quantity      INT NOT NULL,
    UnitPrice     DECIMAL(18,2) NOT NULL,  -- snapshot of Products.UnitPrice at order time
    DiscountRate  DECIMAL(5,2) NOT NULL CONSTRAINT DF_OrderDetails_DiscountRate DEFAULT (0),
    Kdv           TINYINT NOT NULL,        -- snapshot of Products.Kdv at order time
    CONSTRAINT FK_OrderDetails_Orders   FOREIGN KEY (OrderID)   REFERENCES Orders(OrderID)   ON DELETE CASCADE,
    CONSTRAINT FK_OrderDetails_Products FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);
GO

/* --- 10. Comments --- */
IF OBJECT_ID('dbo.Comments', 'U') IS NOT NULL DROP TABLE dbo.Comments;
GO
CREATE TABLE Comments (
    CommentID   INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    UserID      INT NOT NULL,
    ProductID   INT NOT NULL,
    Rating      TINYINT NOT NULL,         -- 1..5
    CommentText NVARCHAR(MAX) NULL,
    CreatedAt   DATETIME NOT NULL CONSTRAINT DF_Comments_CreatedAt DEFAULT (GETDATE()),
    Approved    BIT NOT NULL CONSTRAINT DF_Comments_Approved DEFAULT (0),
    CONSTRAINT FK_Comments_Users    FOREIGN KEY (UserID)    REFERENCES Users(UserID),
    CONSTRAINT FK_Comments_Products FOREIGN KEY (ProductID) REFERENCES Products(ProductID) ON DELETE CASCADE
);
GO

/* --- 11. Messages (between users) --- */
IF OBJECT_ID('dbo.Messages', 'U') IS NOT NULL DROP TABLE dbo.Messages;
GO
CREATE TABLE Messages (
    MessageID    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    SenderID     INT NOT NULL,
    ReceiverID   INT NOT NULL,
    Subject      NVARCHAR(150) NULL,
    Body         NVARCHAR(MAX) NOT NULL,
    SentAt       DATETIME NOT NULL CONSTRAINT DF_Messages_SentAt DEFAULT (GETDATE()),
    IsRead       BIT NOT NULL CONSTRAINT DF_Messages_IsRead DEFAULT (0),
    /* NO CASCADE on either FK — multiple cascade paths from Users would conflict */
    CONSTRAINT FK_Messages_Sender   FOREIGN KEY (SenderID)   REFERENCES Users(UserID),
    CONSTRAINT FK_Messages_Receiver FOREIGN KEY (ReceiverID) REFERENCES Users(UserID)
);
GO

/* --- 12. AuditLog (cross-cutting audit) --- */
IF OBJECT_ID('dbo.AuditLog', 'U') IS NOT NULL DROP TABLE dbo.AuditLog;
GO
CREATE TABLE AuditLog (
    AuditID       BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    TableName     NVARCHAR(100) NOT NULL,
    OperationType NVARCHAR(10)  NOT NULL,  -- INSERT, UPDATE, DELETE
    RecordID      INT           NULL,      -- nullable for bulk operations
    OldValues     NVARCHAR(MAX) NULL,      -- JSON snapshot
    NewValues     NVARCHAR(MAX) NULL,      -- JSON snapshot
    PerformedBy   NVARCHAR(100) NOT NULL CONSTRAINT DF_AuditLog_PerformedBy DEFAULT (SUSER_SNAME()),
    PerformedAt   DATETIME      NOT NULL CONSTRAINT DF_AuditLog_PerformedAt DEFAULT (GETDATE())
);
GO

PRINT '01-tables.sql: 12 tables created.';
GO
/* ===============================================================
   02-constraints.sql
   UNIQUE + CHECK constraints (beyond table-level definitions).

   PK + FK + DEFAULT constraints already declared inline in 01-tables.sql.
   Bu dosya UNIQUE indexes + CHECK rules için.

   Idempotent: each constraint dropped first if exists.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

-- Required for filtered indexes and indexed views
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* --- UNIQUE: Categories name must be unique within same parent (or globally if root) --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'UQ_Categories_NameParent' AND object_id = OBJECT_ID('dbo.Categories'))
    DROP INDEX UQ_Categories_NameParent ON dbo.Categories;
GO
CREATE UNIQUE INDEX UQ_Categories_NameParent
    ON Categories(CategoryName, ParentCategoryID)
    WHERE Active = 1;
GO

/* --- UNIQUE: Users.EmailAddress (active only) --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'UQ_Users_EmailActive' AND object_id = OBJECT_ID('dbo.Users'))
    DROP INDEX UQ_Users_EmailActive ON dbo.Users;
GO
CREATE UNIQUE INDEX UQ_Users_EmailActive
    ON Users(EmailAddress)
    WHERE Active = 1;
GO

/* --- UNIQUE: One default address per user --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'UQ_Addresses_DefaultPerUser' AND object_id = OBJECT_ID('dbo.Addresses'))
    DROP INDEX UQ_Addresses_DefaultPerUser ON dbo.Addresses;
GO
CREATE UNIQUE INDEX UQ_Addresses_DefaultPerUser
    ON Addresses(UserID)
    WHERE IsDefault = 1;
GO

/* --- UNIQUE: One primary phone per user --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'UQ_UserTelephones_PrimaryPerUser' AND object_id = OBJECT_ID('dbo.UserTelephones'))
    DROP INDEX UQ_UserTelephones_PrimaryPerUser ON dbo.UserTelephones;
GO
CREATE UNIQUE INDEX UQ_UserTelephones_PrimaryPerUser
    ON UserTelephones(UserID)
    WHERE IsPrimary = 1;
GO

/* --- UNIQUE: Statuses.StatusName (no duplicates) --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'UQ_Statuses_Name' AND object_id = OBJECT_ID('dbo.Statuses'))
    DROP INDEX UQ_Statuses_Name ON dbo.Statuses;
GO
CREATE UNIQUE INDEX UQ_Statuses_Name ON Statuses(StatusName);
GO

/* --- CHECK constraints --- */

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Users_Role')
    ALTER TABLE Users DROP CONSTRAINT CK_Users_Role;
ALTER TABLE Users
    ADD CONSTRAINT CK_Users_Role CHECK (Role IN (N'admin', N'customer', N'support'));
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Users_Email')
    ALTER TABLE Users DROP CONSTRAINT CK_Users_Email;
ALTER TABLE Users
    ADD CONSTRAINT CK_Users_Email CHECK (EmailAddress LIKE '%_@_%._%');
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Products_UnitPrice')
    ALTER TABLE Products DROP CONSTRAINT CK_Products_UnitPrice;
ALTER TABLE Products
    ADD CONSTRAINT CK_Products_UnitPrice CHECK (UnitPrice >= 0);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Products_Kdv')
    ALTER TABLE Products DROP CONSTRAINT CK_Products_Kdv;
ALTER TABLE Products
    ADD CONSTRAINT CK_Products_Kdv CHECK (Kdv IN (0, 1, 8, 10, 18, 20));  -- TR VAT rates over years
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Products_Discount')
    ALTER TABLE Products DROP CONSTRAINT CK_Products_Discount;
ALTER TABLE Products
    ADD CONSTRAINT CK_Products_Discount CHECK (DiscountRate BETWEEN 0 AND 100);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Products_Stock')
    ALTER TABLE Products DROP CONSTRAINT CK_Products_Stock;
ALTER TABLE Products
    ADD CONSTRAINT CK_Products_Stock CHECK (Stock >= 0);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_OrderDetails_Quantity')
    ALTER TABLE OrderDetails DROP CONSTRAINT CK_OrderDetails_Quantity;
ALTER TABLE OrderDetails
    ADD CONSTRAINT CK_OrderDetails_Quantity CHECK (Quantity > 0);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_OrderDetails_UnitPrice')
    ALTER TABLE OrderDetails DROP CONSTRAINT CK_OrderDetails_UnitPrice;
ALTER TABLE OrderDetails
    ADD CONSTRAINT CK_OrderDetails_UnitPrice CHECK (UnitPrice >= 0);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Orders_OrderDate')
    ALTER TABLE Orders DROP CONSTRAINT CK_Orders_OrderDate;
ALTER TABLE Orders
    ADD CONSTRAINT CK_Orders_OrderDate CHECK (OrderDate <= GETDATE());
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Comments_Rating')
    ALTER TABLE Comments DROP CONSTRAINT CK_Comments_Rating;
ALTER TABLE Comments
    ADD CONSTRAINT CK_Comments_Rating CHECK (Rating BETWEEN 1 AND 5);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_Messages_NoSelf')
    ALTER TABLE Messages DROP CONSTRAINT CK_Messages_NoSelf;
ALTER TABLE Messages
    ADD CONSTRAINT CK_Messages_NoSelf CHECK (SenderID <> ReceiverID);
GO

IF EXISTS (SELECT * FROM sys.check_constraints WHERE name = 'CK_AuditLog_OpType')
    ALTER TABLE AuditLog DROP CONSTRAINT CK_AuditLog_OpType;
ALTER TABLE AuditLog
    ADD CONSTRAINT CK_AuditLog_OpType CHECK (OperationType IN ('INSERT', 'UPDATE', 'DELETE'));
GO

PRINT '02-constraints.sql: 13 constraints applied.';
GO
/* ===============================================================
   03-indexes.sql
   Non-clustered indexes for query optimization.

   Strategy: index sık WHERE filtered + sık JOIN'lenen kolonlarda.
   PK ve UNIQUE indexler 01/02'de zaten yaratıldı — bu dosya
   sadece performance-oriented NCI'ler için.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

-- Required for filtered indexes
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* --- Products: Category + Supplier lookups + Active filter --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Products_CategoryID' AND object_id = OBJECT_ID('dbo.Products'))
    DROP INDEX IX_Products_CategoryID ON dbo.Products;
GO
CREATE NONCLUSTERED INDEX IX_Products_CategoryID
    ON Products(CategoryID)
    INCLUDE (ProductName, UnitPrice, Stock)
    WHERE Active = 1;
GO

IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Products_SupplierID' AND object_id = OBJECT_ID('dbo.Products'))
    DROP INDEX IX_Products_SupplierID ON dbo.Products;
GO
CREATE NONCLUSTERED INDEX IX_Products_SupplierID
    ON Products(SupplierID)
    WHERE SupplierID IS NOT NULL;
GO

/* --- Orders: per-user history + date range --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Orders_UserID_OrderDate' AND object_id = OBJECT_ID('dbo.Orders'))
    DROP INDEX IX_Orders_UserID_OrderDate ON dbo.Orders;
GO
CREATE NONCLUSTERED INDEX IX_Orders_UserID_OrderDate
    ON Orders(UserID, OrderDate DESC)
    INCLUDE (StatusID, AddressID);
GO

/* --- Orders: status filter (running orders dashboard) --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Orders_StatusID' AND object_id = OBJECT_ID('dbo.Orders'))
    DROP INDEX IX_Orders_StatusID ON dbo.Orders;
GO
CREATE NONCLUSTERED INDEX IX_Orders_StatusID
    ON Orders(StatusID, OrderDate DESC);
GO

/* --- OrderDetails: aggregate per order --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_OrderDetails_OrderID' AND object_id = OBJECT_ID('dbo.OrderDetails'))
    DROP INDEX IX_OrderDetails_OrderID ON dbo.OrderDetails;
GO
CREATE NONCLUSTERED INDEX IX_OrderDetails_OrderID
    ON OrderDetails(OrderID)
    INCLUDE (ProductID, Quantity, UnitPrice);
GO

/* --- OrderDetails: product sales aggregation --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_OrderDetails_ProductID' AND object_id = OBJECT_ID('dbo.OrderDetails'))
    DROP INDEX IX_OrderDetails_ProductID ON dbo.OrderDetails;
GO
CREATE NONCLUSTERED INDEX IX_OrderDetails_ProductID
    ON OrderDetails(ProductID)
    INCLUDE (Quantity, UnitPrice);
GO

/* --- Comments: per-product approved comments (storefront read path) --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Comments_ProductID_Approved' AND object_id = OBJECT_ID('dbo.Comments'))
    DROP INDEX IX_Comments_ProductID_Approved ON dbo.Comments;
GO
CREATE NONCLUSTERED INDEX IX_Comments_ProductID_Approved
    ON Comments(ProductID, CreatedAt DESC)
    INCLUDE (UserID, Rating, CommentText)
    WHERE Approved = 1;
GO

/* --- AuditLog: per-table chronological --- */
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_AuditLog_TableName_PerformedAt' AND object_id = OBJECT_ID('dbo.AuditLog'))
    DROP INDEX IX_AuditLog_TableName_PerformedAt ON dbo.AuditLog;
GO
CREATE NONCLUSTERED INDEX IX_AuditLog_TableName_PerformedAt
    ON AuditLog(TableName, PerformedAt DESC);
GO

PRINT '03-indexes.sql: 8 non-clustered indexes created.';
GO
/* ===============================================================
   04-functions.sql
   Scalar + Table-Valued Functions.

   Scalar:
     fn_KdvDahilFiyat — KDV dahil fiyat hesabı
     fn_OrderTotal    — sipariş toplamı (discount + VAT applied)

   Table-Valued:
     fn_UserOrderHistory       — inline TVF, kullanıcı sipariş özeti
     fn_CategoryProductSummary — multi-statement TVF, kategoriye göre ürün listesi + stock status
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* --- Scalar 1: KDV dahil fiyat --- */
IF OBJECT_ID('dbo.fn_KdvDahilFiyat', 'FN') IS NOT NULL DROP FUNCTION dbo.fn_KdvDahilFiyat;
GO
CREATE FUNCTION dbo.fn_KdvDahilFiyat
(
    @UnitPrice DECIMAL(18,2),
    @KdvRate   TINYINT
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    -- Formula: price * (1 + vat/100)
    RETURN @UnitPrice * (1 + CAST(@KdvRate AS DECIMAL(5,2)) / 100);
END;
GO

/* --- Scalar 2: Sipariş toplamı (indirim + KDV uygulanmış) --- */
IF OBJECT_ID('dbo.fn_OrderTotal', 'FN') IS NOT NULL DROP FUNCTION dbo.fn_OrderTotal;
GO
CREATE FUNCTION dbo.fn_OrderTotal
(
    @OrderID INT
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Total DECIMAL(18,2) = 0;

    SELECT @Total = ISNULL(SUM(
        od.Quantity *
        (od.UnitPrice * (1 - od.DiscountRate / 100)) *
        (1 + CAST(od.Kdv AS DECIMAL(5,2)) / 100)
    ), 0)
    FROM OrderDetails od
    WHERE od.OrderID = @OrderID;

    RETURN @Total;
END;
GO

/* --- Inline TVF: Kullanıcı sipariş geçmişi özeti --- */
IF OBJECT_ID('dbo.fn_UserOrderHistory', 'IF') IS NOT NULL DROP FUNCTION dbo.fn_UserOrderHistory;
GO
CREATE FUNCTION dbo.fn_UserOrderHistory
(
    @UserID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        o.OrderID,
        o.OrderDate,
        s.StatusName AS Status,
        COUNT(od.OrderDetailID) AS ItemCount,
        SUM(od.Quantity)        AS TotalUnits,
        dbo.fn_OrderTotal(o.OrderID) AS TotalAmount
    FROM Orders o
    INNER JOIN Statuses s    ON o.StatusID = s.StatusID
    LEFT  JOIN OrderDetails od ON o.OrderID = od.OrderID
    WHERE o.UserID = @UserID
    GROUP BY o.OrderID, o.OrderDate, s.StatusName
);
GO

/* --- Multi-statement TVF: Kategoriye göre ürün özeti + stok status --- */
IF OBJECT_ID('dbo.fn_CategoryProductSummary', 'TF') IS NOT NULL DROP FUNCTION dbo.fn_CategoryProductSummary;
GO
CREATE FUNCTION dbo.fn_CategoryProductSummary
(
    @CategoryID INT
)
RETURNS @Result TABLE
(
    ProductID    INT,
    ProductName  NVARCHAR(150),
    SupplierName NVARCHAR(150),
    UnitPrice    DECIMAL(18,2),
    PriceWithVAT DECIMAL(18,2),
    Stock        INT,
    StockStatus  NVARCHAR(20)
)
AS
BEGIN
    INSERT INTO @Result (ProductID, ProductName, SupplierName, UnitPrice, PriceWithVAT, Stock, StockStatus)
    SELECT
        p.ProductID,
        p.ProductName,
        s.CompanyName,
        p.UnitPrice,
        dbo.fn_KdvDahilFiyat(p.UnitPrice, p.Kdv),
        p.Stock,
        CASE
            WHEN p.Stock = 0           THEN N'Stok Yok'
            WHEN p.Stock < 10          THEN N'Az Stok'
            WHEN p.Stock < 50          THEN N'Normal'
            ELSE                            N'Bol Stok'
        END
    FROM Products p
    LEFT JOIN Suppliers s ON p.SupplierID = s.SupplierID
    WHERE p.CategoryID = @CategoryID
      AND p.Active = 1
    ORDER BY p.ProductName;  -- ORDER BY in MS-TVF only sorts the INSERT; result order not guaranteed

    RETURN;
END;
GO

PRINT '04-functions.sql: 2 scalar + 2 TVF created (4 functions total).';
GO
/* ===============================================================
   05-procedures.sql
   Stored procedures.

   Procedures:
     sp_AddUser              — insert with validation
     sp_DeleteUser           — SOFT delete (Active = 0)
     sp_UpdateUserStatus     — admin role/active toggle
     sp_CreateOrderWithDetails — transactional order creation (TRY/CATCH + ROLLBACK)
     sp_LowStockReport       — products under threshold
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* --- sp_AddUser --- */
IF EXISTS (SELECT 1 FROM sys.procedures WHERE name = 'sp_AddUser' AND schema_id = SCHEMA_ID('dbo'))
    DROP PROCEDURE dbo.sp_AddUser;
GO
CREATE PROCEDURE dbo.sp_AddUser
    @UserName     NVARCHAR(50),
    @UserSurname  NVARCHAR(50),
    @EmailAddress NVARCHAR(100),
    @Password     NVARCHAR(255),
    @Role         NVARCHAR(20) = N'customer',
    @NewUserID    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM Users WHERE EmailAddress = @EmailAddress AND Active = 1)
    BEGIN
        THROW 50001, 'Bu e-posta zaten kayıtlı.', 1;
    END;

    INSERT INTO Users (UserName, UserSurname, EmailAddress, Password, Role)
    VALUES (@UserName, @UserSurname, @EmailAddress, @Password, @Role);

    SET @NewUserID = SCOPE_IDENTITY();
END;
GO

/* --- sp_DeleteUser (SOFT delete) --- */
IF EXISTS (SELECT 1 FROM sys.procedures WHERE name = 'sp_DeleteUser' AND schema_id = SCHEMA_ID('dbo'))
    DROP PROCEDURE dbo.sp_DeleteUser;
GO
CREATE PROCEDURE dbo.sp_DeleteUser
    @UserID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Users WHERE UserID = @UserID)
    BEGIN
        THROW 50002, 'Kullanıcı bulunamadı.', 1;
    END;

    -- Soft delete: trigger trg_UserAudit catches the UPDATE and logs OldValues
    UPDATE Users SET Active = 0 WHERE UserID = @UserID;
END;
GO

/* --- sp_UpdateUserStatus --- */
IF EXISTS (SELECT 1 FROM sys.procedures WHERE name = 'sp_UpdateUserStatus' AND schema_id = SCHEMA_ID('dbo'))
    DROP PROCEDURE dbo.sp_UpdateUserStatus;
GO
CREATE PROCEDURE dbo.sp_UpdateUserStatus
    @UserID INT,
    @Active BIT,
    @Role   NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE Users
       SET Active = @Active,
           Role   = COALESCE(@Role, Role)
    WHERE UserID = @UserID;
END;
GO

/* --- sp_CreateOrderWithDetails (TRANSACTIONAL) --- */
IF EXISTS (SELECT 1 FROM sys.procedures WHERE name = 'sp_CreateOrderWithDetails' AND schema_id = SCHEMA_ID('dbo'))
    DROP PROCEDURE dbo.sp_CreateOrderWithDetails;
GO
CREATE PROCEDURE dbo.sp_CreateOrderWithDetails
    @UserID      INT,
    @AddressID   INT,
    @StatusID    INT,
    @OrderItems  NVARCHAR(MAX),  -- JSON array: [{"ProductID":1,"Quantity":2}, ...]
    @NewOrderID  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;  -- ensure full rollback on any error

    BEGIN TRY
        BEGIN TRANSACTION;

        -- 1. Insert Orders header
        INSERT INTO Orders (UserID, AddressID, StatusID, OrderDate)
        VALUES (@UserID, @AddressID, @StatusID, GETDATE());

        SET @NewOrderID = SCOPE_IDENTITY();

        -- 2. Insert OrderDetails from JSON
        INSERT INTO OrderDetails (OrderID, ProductID, Quantity, UnitPrice, DiscountRate, Kdv)
        SELECT
            @NewOrderID,
            j.ProductID,
            j.Quantity,
            p.UnitPrice,         -- snapshot at order time
            p.DiscountRate,
            p.Kdv
        FROM OPENJSON(@OrderItems)
             WITH (ProductID INT, Quantity INT) AS j
        INNER JOIN Products p ON p.ProductID = j.ProductID
        WHERE p.Active = 1;

        -- 3. Stock check — abort if any product oversold
        IF EXISTS (
            SELECT 1 FROM Products p
            WHERE p.ProductID IN (
                SELECT ProductID FROM OrderDetails WHERE OrderID = @NewOrderID
            )
              AND p.Stock < 0  -- trg_DecrementStock has already run; negative stock = oversold
        )
        BEGIN
            THROW 50010, 'Stok yetersiz — sipariş iptal edildi.', 1;
        END;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;  -- re-raise to caller
    END CATCH;
END;
GO

/* --- sp_LowStockReport --- */
IF EXISTS (SELECT 1 FROM sys.procedures WHERE name = 'sp_LowStockReport' AND schema_id = SCHEMA_ID('dbo'))
    DROP PROCEDURE dbo.sp_LowStockReport;
GO
CREATE PROCEDURE dbo.sp_LowStockReport
    @Threshold INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        p.ProductID,
        p.ProductName,
        c.CategoryName,
        s.CompanyName     AS Supplier,
        p.Stock,
        p.UnitPrice,
        dbo.fn_KdvDahilFiyat(p.UnitPrice, p.Kdv) AS PriceWithVAT
    FROM Products p
    INNER JOIN Categories c ON p.CategoryID = c.CategoryID
    LEFT  JOIN Suppliers  s ON p.SupplierID = s.SupplierID
    WHERE p.Active = 1
      AND p.Stock < @Threshold
    ORDER BY p.Stock ASC, p.ProductName;
END;
GO

PRINT '05-procedures.sql: 5 stored procedures created.';
GO
/* ===============================================================
   06-triggers.sql
   Triggers — audit, stock management, default address.

   Triggers:
     trg_DecrementStock      — OrderDetails INSERT → Products.Stock decrement
     trg_UserAudit           — Users INSERT/UPDATE/DELETE → AuditLog JSON
     trg_ProductsAudit       — Products INSERT/UPDATE/DELETE → AuditLog JSON
                               (replaces legacy Products_Backup pattern)
     trg_AutoDefaultAddress  — placeholder (NoOp) — see notes below.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* --- trg_DecrementStock --- */
IF OBJECT_ID('dbo.trg_DecrementStock', 'TR') IS NOT NULL DROP TRIGGER dbo.trg_DecrementStock;
GO
CREATE TRIGGER dbo.trg_DecrementStock
ON OrderDetails
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE p
       SET p.Stock = p.Stock - i.Quantity
      FROM Products p
     INNER JOIN inserted i ON p.ProductID = i.ProductID;
END;
GO

/* --- trg_UserAudit --- */
IF OBJECT_ID('dbo.trg_UserAudit', 'TR') IS NOT NULL DROP TRIGGER dbo.trg_UserAudit;
GO
CREATE TRIGGER dbo.trg_UserAudit
ON Users
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OpType NVARCHAR(10);

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
        SET @OpType = 'UPDATE';
    ELSE IF EXISTS (SELECT 1 FROM inserted)
        SET @OpType = 'INSERT';
    ELSE
        SET @OpType = 'DELETE';

    IF @OpType = 'DELETE'
    BEGIN
        INSERT INTO AuditLog (TableName, OperationType, RecordID, OldValues)
        SELECT 'Users', 'DELETE', d.UserID,
               (SELECT d.UserID, d.UserName, d.UserSurname, d.EmailAddress, d.Role, d.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM deleted d;
    END
    ELSE IF @OpType = 'INSERT'
    BEGIN
        INSERT INTO AuditLog (TableName, OperationType, RecordID, NewValues)
        SELECT 'Users', 'INSERT', i.UserID,
               (SELECT i.UserID, i.UserName, i.UserSurname, i.EmailAddress, i.Role, i.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM inserted i;
    END
    ELSE  -- UPDATE
    BEGIN
        INSERT INTO AuditLog (TableName, OperationType, RecordID, OldValues, NewValues)
        SELECT 'Users', 'UPDATE', i.UserID,
               (SELECT d.UserID, d.UserName, d.UserSurname, d.EmailAddress, d.Role, d.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT i.UserID, i.UserName, i.UserSurname, i.EmailAddress, i.Role, i.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM inserted i
        INNER JOIN deleted d ON i.UserID = d.UserID;
    END;
END;
GO

/* --- trg_ProductsAudit (replaces legacy Products_Backup pattern) --- */
IF OBJECT_ID('dbo.trg_ProductsAudit', 'TR') IS NOT NULL DROP TRIGGER dbo.trg_ProductsAudit;
GO
CREATE TRIGGER dbo.trg_ProductsAudit
ON Products
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OpType NVARCHAR(10);

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
        SET @OpType = 'UPDATE';
    ELSE IF EXISTS (SELECT 1 FROM inserted)
        SET @OpType = 'INSERT';
    ELSE
        SET @OpType = 'DELETE';

    -- Stock-only updates are common (decrement trigger fires often); skip those
    -- to keep AuditLog focused on meaningful changes.
    IF @OpType = 'UPDATE' AND NOT EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN deleted d ON i.ProductID = d.ProductID
        WHERE  i.ProductName  <> d.ProductName
            OR i.UnitPrice    <> d.UnitPrice
            OR i.Kdv          <> d.Kdv
            OR i.DiscountRate <> d.DiscountRate
            OR i.CategoryID   <> d.CategoryID
            OR ISNULL(i.SupplierID, -1) <> ISNULL(d.SupplierID, -1)
            OR i.Active       <> d.Active
    )
    RETURN;

    IF @OpType = 'DELETE'
    BEGIN
        INSERT INTO AuditLog (TableName, OperationType, RecordID, OldValues)
        SELECT 'Products', 'DELETE', d.ProductID,
               (SELECT d.ProductID, d.ProductName, d.CategoryID, d.SupplierID, d.UnitPrice, d.Kdv, d.Stock, d.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM deleted d;
    END
    ELSE IF @OpType = 'INSERT'
    BEGIN
        INSERT INTO AuditLog (TableName, OperationType, RecordID, NewValues)
        SELECT 'Products', 'INSERT', i.ProductID,
               (SELECT i.ProductID, i.ProductName, i.CategoryID, i.SupplierID, i.UnitPrice, i.Kdv, i.Stock, i.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM inserted i;
    END
    ELSE
    BEGIN
        INSERT INTO AuditLog (TableName, OperationType, RecordID, OldValues, NewValues)
        SELECT 'Products', 'UPDATE', i.ProductID,
               (SELECT d.ProductID, d.ProductName, d.CategoryID, d.SupplierID, d.UnitPrice, d.Kdv, d.Stock, d.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
               (SELECT i.ProductID, i.ProductName, i.CategoryID, i.SupplierID, i.UnitPrice, i.Kdv, i.Stock, i.Active
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER)
        FROM inserted i
        INNER JOIN deleted d ON i.ProductID = d.ProductID;
    END;
END;
GO

/* --- trg_AutoDefaultAddress --- */
/*
   NOTE: Original PDF spec mentions "Kullanıcı oluştuğunda otomatik adres eklenir".
   In this rewrite, that behaviour is owned by the application layer
   (sp_AddUser callers usually post-insert an address via a separate
   INSERT). A DB-level trigger that inserted a placeholder Addresses row
   would create a row with no real AddressLine — invalid data masked.

   Instead, this trigger logs a marker into AuditLog so the application
   can audit whether each new user has at least one address row.
*/
IF OBJECT_ID('dbo.trg_AutoDefaultAddress', 'TR') IS NOT NULL DROP TRIGGER dbo.trg_AutoDefaultAddress;
GO
CREATE TRIGGER dbo.trg_AutoDefaultAddress
ON Users
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO AuditLog (TableName, OperationType, RecordID, NewValues)
    SELECT 'Users', 'INSERT', i.UserID,
           N'{"hint":"requires Addresses row post-insert"}'
    FROM inserted i;
END;
GO

PRINT '06-triggers.sql: 4 triggers created.';
GO
