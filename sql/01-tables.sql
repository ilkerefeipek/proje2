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
