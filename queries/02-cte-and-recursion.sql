/* ===============================================================
   queries/02-cte-and-recursion.sql
   Common Table Expressions (CTE) + Recursive CTE.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* 1. CTE: En çok harcayan top 5 müşteri */
WITH UserSpend AS
(
    SELECT
        u.UserID,
        u.UserName + ' ' + u.UserSurname AS FullName,
        SUM(od.Quantity * od.UnitPrice * (1 - od.DiscountRate / 100)) AS TotalSpend
    FROM Users u
    INNER JOIN Orders       o  ON u.UserID = o.UserID
    INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
    GROUP BY u.UserID, u.UserName, u.UserSurname
)
SELECT TOP 5 *
FROM UserSpend
ORDER BY TotalSpend DESC;

/* 2. Recursive CTE: Categories hiyerarşisi (parent → child)
      Sub-kategorileri root'tan başlayarak ağaç gibi listeler. */
WITH CategoryTree AS
(
    -- anchor: root kategoriler (parent NULL)
    SELECT
        CategoryID,
        CategoryName,
        ParentCategoryID,
        0                                  AS Depth,
        CAST(CategoryName AS NVARCHAR(MAX)) AS Path
    FROM Categories
    WHERE ParentCategoryID IS NULL

    UNION ALL

    -- recursive: alt kategoriler
    SELECT
        c.CategoryID,
        c.CategoryName,
        c.ParentCategoryID,
        ct.Depth + 1                          AS Depth,
        CAST(ct.Path + N' > ' + c.CategoryName AS NVARCHAR(MAX))
    FROM Categories c
    INNER JOIN CategoryTree ct ON c.ParentCategoryID = ct.CategoryID
)
SELECT
    REPLICATE(N'    ', Depth) + CategoryName AS IndentedName,
    Depth,
    Path
FROM CategoryTree
ORDER BY Path;

/* 3. CTE: Aylık satış özeti — kategori bazında */
WITH MonthlyCategorySales AS
(
    SELECT
        c.CategoryName,
        YEAR(o.OrderDate)  AS SalesYear,
        MONTH(o.OrderDate) AS SalesMonth,
        SUM(od.Quantity * od.UnitPrice) AS Revenue
    FROM OrderDetails od
    INNER JOIN Orders     o ON od.OrderID = o.OrderID
    INNER JOIN Products   p ON od.ProductID = p.ProductID
    INNER JOIN Categories c ON p.CategoryID = c.CategoryID
    GROUP BY c.CategoryName, YEAR(o.OrderDate), MONTH(o.OrderDate)
)
SELECT *
FROM MonthlyCategorySales
ORDER BY SalesYear DESC, SalesMonth DESC, Revenue DESC;

/* 4. CTE: Stok kritik ürünler + öneri tedarikçi */
WITH StockAlert AS
(
    SELECT
        p.ProductID,
        p.ProductName,
        p.Stock,
        s.CompanyName AS Supplier,
        s.Email       AS SupplierEmail
    FROM Products p
    LEFT JOIN Suppliers s ON p.SupplierID = s.SupplierID
    WHERE p.Active = 1 AND p.Stock < 20
)
SELECT *
FROM StockAlert
ORDER BY Stock ASC;
