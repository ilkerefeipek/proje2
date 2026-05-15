/* ===============================================================
   queries/01-basic-joins.sql
   INNER / LEFT / RIGHT / CROSS JOIN örnekleri.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* 1. Ürün listesi + kategori + tedarikçi (INNER JOIN) */
SELECT
    p.ProductID,
    p.ProductName,
    c.CategoryName,
    s.CompanyName AS Supplier,
    p.UnitPrice,
    p.Stock
FROM Products p
INNER JOIN Categories c ON p.CategoryID = c.CategoryID
INNER JOIN Suppliers  s ON p.SupplierID = s.SupplierID
WHERE p.Active = 1
ORDER BY c.CategoryName, p.ProductName;

/* 2. Yorumsuz ürünleri bul (LEFT JOIN + NULL check) */
SELECT
    p.ProductID,
    p.ProductName,
    p.UnitPrice
FROM Products p
LEFT JOIN Comments cm ON p.ProductID = cm.ProductID AND cm.Approved = 1
WHERE cm.CommentID IS NULL
  AND p.Active = 1;

/* 3. Tüm kullanıcılar + onların sipariş sayısı (LEFT JOIN + COUNT) */
SELECT
    u.UserID,
    u.UserName + ' ' + u.UserSurname AS FullName,
    u.EmailAddress,
    COUNT(o.OrderID) AS OrderCount
FROM Users u
LEFT JOIN Orders o ON u.UserID = o.UserID
WHERE u.Active = 1
GROUP BY u.UserID, u.UserName, u.UserSurname, u.EmailAddress
ORDER BY OrderCount DESC;

/* 4. Hiç sipariş edilmemiş ürünler (LEFT JOIN OrderDetails) */
SELECT
    p.ProductID,
    p.ProductName,
    p.Stock,
    p.UnitPrice
FROM Products p
LEFT JOIN OrderDetails od ON p.ProductID = od.ProductID
WHERE od.OrderDetailID IS NULL
  AND p.Active = 1;

/* 5. Sipariş + detayları (multi-table INNER JOIN) */
SELECT TOP 20
    o.OrderID,
    o.OrderDate,
    u.UserName + ' ' + u.UserSurname AS Customer,
    s.StatusName,
    p.ProductName,
    od.Quantity,
    od.UnitPrice,
    (od.Quantity * od.UnitPrice) AS LineTotal
FROM Orders o
INNER JOIN Users        u  ON o.UserID = u.UserID
INNER JOIN Statuses     s  ON o.StatusID = s.StatusID
INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
INNER JOIN Products     p  ON od.ProductID = p.ProductID
ORDER BY o.OrderDate DESC, o.OrderID;
