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
