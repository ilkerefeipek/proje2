/* ===============================================================
   queries/03-window-functions.sql
   ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, running totals.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* 1. Her kategori için en pahalı ürün (RANK + PARTITION BY) */
WITH RankedProducts AS
(
    SELECT
        p.ProductID,
        p.ProductName,
        p.UnitPrice,
        c.CategoryName,
        RANK() OVER (PARTITION BY p.CategoryID ORDER BY p.UnitPrice DESC) AS PriceRank
    FROM Products p
    INNER JOIN Categories c ON p.CategoryID = c.CategoryID
    WHERE p.Active = 1
)
SELECT *
FROM RankedProducts
WHERE PriceRank = 1
ORDER BY CategoryName;

/* 2. Müşteri sipariş geçmişi running total (SUM OVER) */
SELECT
    o.OrderID,
    u.UserName + ' ' + u.UserSurname AS Customer,
    o.OrderDate,
    dbo.fn_OrderTotal(o.OrderID) AS OrderTotal,
    SUM(dbo.fn_OrderTotal(o.OrderID))
        OVER (PARTITION BY u.UserID ORDER BY o.OrderDate
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS LifetimeSpend
FROM Orders o
INNER JOIN Users u ON o.UserID = u.UserID
WHERE o.StatusID <> 5  -- exclude cancelled
ORDER BY u.UserID, o.OrderDate;

/* 3. Ardışık siparişler arası gün farkı (LAG) */
SELECT
    o.OrderID,
    u.UserName + ' ' + u.UserSurname AS Customer,
    o.OrderDate,
    LAG(o.OrderDate) OVER (PARTITION BY u.UserID ORDER BY o.OrderDate) AS PrevOrderDate,
    DATEDIFF(day,
             LAG(o.OrderDate) OVER (PARTITION BY u.UserID ORDER BY o.OrderDate),
             o.OrderDate) AS DaysSincePrev
FROM Orders o
INNER JOIN Users u ON o.UserID = u.UserID
ORDER BY u.UserID, o.OrderDate;

/* 4. En çok yorum alan ürünler (NTILE — quartile breakdown) */
WITH ProductReviews AS
(
    SELECT
        p.ProductID,
        p.ProductName,
        COUNT(cm.CommentID) AS ReviewCount,
        AVG(CAST(cm.Rating AS DECIMAL(3,2))) AS AvgRating
    FROM Products p
    LEFT JOIN Comments cm ON p.ProductID = cm.ProductID AND cm.Approved = 1
    GROUP BY p.ProductID, p.ProductName
)
SELECT
    ProductID,
    ProductName,
    ReviewCount,
    AvgRating,
    NTILE(4) OVER (ORDER BY ReviewCount DESC) AS Quartile
FROM ProductReviews
WHERE ReviewCount > 0
ORDER BY ReviewCount DESC;

/* 5. ROW_NUMBER: Her müşterinin ilk siparişi */
WITH FirstOrder AS
(
    SELECT
        o.OrderID,
        o.UserID,
        o.OrderDate,
        ROW_NUMBER() OVER (PARTITION BY o.UserID ORDER BY o.OrderDate ASC) AS rn
    FROM Orders o
)
SELECT
    fo.OrderID,
    u.UserName + ' ' + u.UserSurname AS Customer,
    fo.OrderDate                     AS FirstOrderDate,
    dbo.fn_OrderTotal(fo.OrderID)    AS FirstOrderTotal
FROM FirstOrder fo
INNER JOIN Users u ON fo.UserID = u.UserID
WHERE fo.rn = 1
ORDER BY fo.OrderDate;
