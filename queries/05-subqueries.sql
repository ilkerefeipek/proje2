/* ===============================================================
   queries/05-subqueries.sql
   Correlated subquery + EXISTS + IN + scalar subquery.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* 1. Correlated subquery: her kategoride en pahalı ürün */
SELECT
    p.ProductID,
    p.ProductName,
    p.UnitPrice,
    c.CategoryName
FROM Products p
INNER JOIN Categories c ON p.CategoryID = c.CategoryID
WHERE p.UnitPrice = (
    SELECT MAX(p2.UnitPrice)
    FROM Products p2
    WHERE p2.CategoryID = p.CategoryID AND p2.Active = 1
)
ORDER BY c.CategoryName;

/* 2. EXISTS: en az 2 sipariş veren müşteriler */
SELECT
    u.UserID,
    u.UserName + ' ' + u.UserSurname AS FullName,
    u.EmailAddress
FROM Users u
WHERE EXISTS (
    SELECT 1 FROM Orders o
    WHERE o.UserID = u.UserID
    GROUP BY o.UserID
    HAVING COUNT(*) >= 2
);

/* 3. NOT EXISTS: hiç sipariş vermemiş aktif kullanıcılar */
SELECT
    u.UserID,
    u.UserName + ' ' + u.UserSurname AS FullName,
    u.CreatedAt
FROM Users u
WHERE u.Active = 1
  AND NOT EXISTS (
      SELECT 1 FROM Orders o WHERE o.UserID = u.UserID
  );

/* 4. IN subquery: belirli kategorilerdeki ürünleri sipariş eden müşteriler */
SELECT DISTINCT
    u.UserID,
    u.UserName + ' ' + u.UserSurname AS FullName
FROM Users u
INNER JOIN Orders       o  ON u.UserID = o.UserID
INNER JOIN OrderDetails od ON o.OrderID = od.OrderID
WHERE od.ProductID IN (
    SELECT ProductID
    FROM Products
    WHERE CategoryID IN (
        SELECT CategoryID
        FROM Categories
        WHERE CategoryName IN (N'Elektronik', N'Bilgisayar', N'Akıllı Telefon')
    )
);

/* 5. Scalar subquery in SELECT: kullanıcı + sipariş sayısı + son sipariş tarihi */
SELECT
    u.UserID,
    u.UserName + ' ' + u.UserSurname AS FullName,
    (SELECT COUNT(*) FROM Orders o WHERE o.UserID = u.UserID)              AS OrderCount,
    (SELECT MAX(o.OrderDate) FROM Orders o WHERE o.UserID = u.UserID)      AS LastOrderDate,
    (SELECT TOP 1 s.StatusName
       FROM Orders o
       INNER JOIN Statuses s ON o.StatusID = s.StatusID
       WHERE o.UserID = u.UserID
       ORDER BY o.OrderDate DESC)                                          AS LastOrderStatus
FROM Users u
WHERE u.Active = 1
ORDER BY OrderCount DESC;

/* 6. Derived table: ortalama üzerinde fiyatlı ürünler */
SELECT
    p.ProductName,
    p.UnitPrice,
    avg_price.GlobalAvg
FROM Products p
CROSS JOIN (SELECT AVG(UnitPrice) AS GlobalAvg FROM Products WHERE Active = 1) avg_price
WHERE p.UnitPrice > avg_price.GlobalAvg
  AND p.Active = 1
ORDER BY p.UnitPrice DESC;
