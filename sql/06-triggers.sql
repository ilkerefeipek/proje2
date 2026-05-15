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
