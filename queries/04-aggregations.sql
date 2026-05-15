/* ===============================================================
   queries/04-aggregations.sql
   GROUP BY + HAVING + ROLLUP + CUBE + GROUPING SETS.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* 1. Aylık satış trendi (ROLLUP — toplam satır da gelir) */
SELECT
    YEAR(o.OrderDate)  AS SalesYear,
    MONTH(o.OrderDate) AS SalesMonth,
    SUM(od.Quantity * od.UnitPrice * (1 - od.DiscountRate / 100)) AS Revenue
FROM Orders o
INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
WHERE o.StatusID <> 5
GROUP BY ROLLUP(YEAR(o.OrderDate), MONTH(o.OrderDate))
ORDER BY SalesYear, SalesMonth;

/* 2. Kategori bazında ürün sayısı + ortalama fiyat */
SELECT
    c.CategoryName,
    COUNT(p.ProductID)                       AS ProductCount,
    AVG(p.UnitPrice)                         AS AvgPrice,
    MIN(p.UnitPrice)                         AS MinPrice,
    MAX(p.UnitPrice)                         AS MaxPrice,
    SUM(p.Stock)                             AS TotalStock
FROM Categories c
LEFT JOIN Products p ON c.CategoryID = p.CategoryID AND p.Active = 1
GROUP BY c.CategoryName
ORDER BY ProductCount DESC;

/* 3. HAVING: 3+ kez satılan ürünler */
SELECT
    p.ProductName,
    COUNT(od.OrderDetailID) AS OrderCount,
    SUM(od.Quantity)        AS TotalUnitsSold,
    SUM(od.Quantity * od.UnitPrice) AS TotalRevenue
FROM Products p
INNER JOIN OrderDetails od ON p.ProductID = od.ProductID
GROUP BY p.ProductID, p.ProductName
HAVING COUNT(od.OrderDetailID) >= 3
ORDER BY TotalRevenue DESC;

/* 4. CUBE: Status + Year breakdown */
SELECT
    s.StatusName,
    YEAR(o.OrderDate) AS OrderYear,
    COUNT(*)          AS OrderCount,
    SUM(dbo.fn_OrderTotal(o.OrderID)) AS Revenue
FROM Orders o
INNER JOIN Statuses s ON o.StatusID = s.StatusID
GROUP BY CUBE(s.StatusName, YEAR(o.OrderDate))
ORDER BY OrderYear, StatusName;

/* 5. GROUPING SETS: kategori, tedarikçi, kategori+tedarikçi tek query'de */
SELECT
    c.CategoryName,
    s.CompanyName AS Supplier,
    COUNT(p.ProductID) AS ProductCount,
    AVG(p.UnitPrice)   AS AvgPrice
FROM Products p
INNER JOIN Categories c ON p.CategoryID = c.CategoryID
LEFT  JOIN Suppliers  s ON p.SupplierID = s.SupplierID
WHERE p.Active = 1
GROUP BY GROUPING SETS (
    (c.CategoryName),
    (s.CompanyName),
    (c.CategoryName, s.CompanyName),
    ()
)
ORDER BY c.CategoryName, s.CompanyName;
