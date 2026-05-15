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
