/* ===============================================================
   queries/06-business-reports.sql
   İş raporları — practical analytical queries.
   =============================================================== */

USE [ilkerefeipek_20232425024];
GO

/* 1. Top 10 satış geliri olan ürünler (toplam ciro) */
SELECT TOP 10
    p.ProductName,
    c.CategoryName,
    SUM(od.Quantity)                                       AS UnitsSold,
    SUM(od.Quantity * od.UnitPrice)                        AS GrossRevenue,
    SUM(od.Quantity * od.UnitPrice * (1 - od.DiscountRate / 100)) AS NetRevenue
FROM OrderDetails od
INNER JOIN Products   p ON od.ProductID = p.ProductID
INNER JOIN Categories c ON p.CategoryID = c.CategoryID
GROUP BY p.ProductID, p.ProductName, c.CategoryName
ORDER BY NetRevenue DESC;

/* 2. Müşteri segmentasyonu — RFM benzeri (Recency, Frequency, Monetary) */
WITH UserRFM AS
(
    SELECT
        u.UserID,
        u.UserName + ' ' + u.UserSurname                          AS FullName,
        DATEDIFF(day, MAX(o.OrderDate), GETDATE())                AS Recency,
        COUNT(o.OrderID)                                          AS Frequency,
        SUM(dbo.fn_OrderTotal(o.OrderID))                         AS Monetary
    FROM Users u
    INNER JOIN Orders o ON u.UserID = o.UserID
    WHERE o.StatusID <> 5  -- exclude cancelled
    GROUP BY u.UserID, u.UserName, u.UserSurname
)
SELECT
    UserID,
    FullName,
    Recency,
    Frequency,
    Monetary,
    CASE
        WHEN Recency <= 30  AND Frequency >= 3 AND Monetary > 10000 THEN N'VIP'
        WHEN Recency <= 60  AND Frequency >= 2                       THEN N'Loyal'
        WHEN Recency > 90                                            THEN N'Churned'
        ELSE                                                              N'Regular'
    END AS Segment
FROM UserRFM
ORDER BY Monetary DESC;

/* 3. Şehir bazında sipariş dağılımı */
SELECT
    a.City,
    COUNT(DISTINCT o.OrderID)               AS OrderCount,
    COUNT(DISTINCT o.UserID)                AS UniqueCustomers,
    SUM(dbo.fn_OrderTotal(o.OrderID))       AS TotalRevenue
FROM Orders o
INNER JOIN Addresses a ON o.AddressID = a.AddressID
WHERE o.StatusID <> 5
GROUP BY a.City
ORDER BY TotalRevenue DESC;

/* 4. Stok yenileme önerileri — düşük stok + popüler ürünler */
WITH ProductPopularity AS
(
    SELECT
        p.ProductID,
        p.ProductName,
        p.Stock,
        p.UnitPrice,
        c.CategoryName,
        s.CompanyName AS Supplier,
        COUNT(od.OrderDetailID)        AS OrderFrequency,
        SUM(od.Quantity)               AS TotalSold
    FROM Products p
    INNER JOIN Categories   c  ON p.CategoryID = c.CategoryID
    LEFT  JOIN Suppliers    s  ON p.SupplierID = s.SupplierID
    LEFT  JOIN OrderDetails od ON p.ProductID = od.ProductID
    WHERE p.Active = 1
    GROUP BY p.ProductID, p.ProductName, p.Stock, p.UnitPrice,
             c.CategoryName, s.CompanyName
)
SELECT *
FROM ProductPopularity
WHERE Stock < 30
  AND OrderFrequency >= 2
ORDER BY OrderFrequency DESC, Stock ASC;

/* 5. Sipariş status pipeline — pending → delivered conversion funnel */
SELECT
    s.StatusName,
    COUNT(*)                                AS OrderCount,
    SUM(dbo.fn_OrderTotal(o.OrderID))       AS TotalValue,
    AVG(dbo.fn_OrderTotal(o.OrderID))       AS AvgOrderValue
FROM Orders o
INNER JOIN Statuses s ON o.StatusID = s.StatusID
GROUP BY s.StatusID, s.StatusName
ORDER BY s.StatusID;

/* 6. Audit log son aktivite (son 50 entry) */
SELECT TOP 50
    AuditID,
    TableName,
    OperationType,
    RecordID,
    PerformedBy,
    PerformedAt,
    LEFT(NewValues, 100) + N'…' AS NewValuesPreview
FROM AuditLog
ORDER BY PerformedAt DESC;

/* 7. Kategori başına ortalama yorum puanı */
SELECT
    c.CategoryName,
    COUNT(cm.CommentID)                       AS ReviewCount,
    AVG(CAST(cm.Rating AS DECIMAL(3,2)))      AS AvgRating
FROM Categories c
INNER JOIN Products p ON c.CategoryID = p.CategoryID
INNER JOIN Comments cm ON p.ProductID = cm.ProductID
WHERE cm.Approved = 1
GROUP BY c.CategoryName
ORDER BY AvgRating DESC, ReviewCount DESC;

/* 8. Kullanıcı sipariş özeti (TVF kullanımı) */
SELECT
    u.UserName + ' ' + u.UserSurname AS Customer,
    h.OrderID,
    h.OrderDate,
    h.Status,
    h.ItemCount,
    h.TotalUnits,
    h.TotalAmount
FROM Users u
CROSS APPLY dbo.fn_UserOrderHistory(u.UserID) h
WHERE u.UserID = 4
ORDER BY h.OrderDate DESC;
