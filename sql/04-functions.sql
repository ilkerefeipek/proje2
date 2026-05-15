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
