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
