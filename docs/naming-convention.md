# Naming Convention

## Objects

| Object Type | Convention | Örnek |
|---|---|---|
| Table | `PascalCase` plural | `Users`, `OrderDetails`, `AuditLog` |
| Primary Key | `<TableSingular>ID` | `UserID`, `OrderID`, `OrderDetailID` |
| Foreign Key column | `<ReferencedTableSingular>ID` | `Products.CategoryID` → `Categories(CategoryID)` |
| FK constraint | `FK_<ChildTable>_<ParentTable>` | `FK_Products_Categories` |
| PK constraint | implicit (SQL Server auto-named) — `PK_<Table>__<hash>` | `PK_Users__A9D10534...` |
| UNIQUE index | `UQ_<Table>_<Cols>[_<Predicate>]` | `UQ_Users_EmailActive`, `UQ_Statuses_Name` |
| Non-clustered index | `IX_<Table>_<Cols>[_<Predicate>]` | `IX_Orders_UserID_OrderDate`, `IX_Comments_ProductID_Approved` |
| CHECK constraint | `CK_<Table>_<Rule>` | `CK_Users_Role`, `CK_Products_Kdv`, `CK_Comments_Rating` |
| DEFAULT constraint | `DF_<Table>_<Column>` | `DF_Users_Active`, `DF_Categories_CreatedAt` |

## Code Objects

| Type | Prefix | Örnek |
|---|---|---|
| Scalar function | `fn_<Verb><Noun>` | `fn_KdvDahilFiyat`, `fn_OrderTotal` |
| TVF | `fn_<Noun>List` veya `fn_<Noun>Summary` | `fn_UserOrderHistory`, `fn_CategoryProductSummary` |
| Stored procedure | `sp_<Verb><Noun>` | `sp_AddUser`, `sp_CreateOrderWithDetails`, `sp_LowStockReport` |
| Trigger | `trg_<Verb><Noun>` | `trg_DecrementStock`, `trg_UserAudit`, `trg_ProductsAudit` |

`sp_` prefix system convention'ı SQL Server'da var (master DB system procs için) — best practice olarak `usp_` (user-stored-procedure) tercih edilebilir, ancak bu projede `sp_` kullanıldı (akademik konvansiyon ile uyum).

## Column Naming

| Pattern | Örnek |
|---|---|
| `PascalCase` | `UnitPrice`, `OrderDate`, `EmailAddress` |
| Boolean flags: `Is<X>` veya `<Adjective>` | `IsDefault`, `IsPrimary`, `IsRead`, `Active`, `Approved` |
| Timestamps: `<Verb>At` | `CreatedAt`, `SentAt`, `PerformedAt` |
| Foreign key columns: `<ReferencedTable>ID` | `UserID`, `CategoryID`, `SupplierID` |

## Comments & Documentation

- SQL multi-line: `/* */`
- SQL single-line: `--`
- Tablo/fonksiyon başlığı: `/* === <description> === */` block
- TR + EN karışık documentation kabul edilebilir (akademik bağlamda TR ana dil, comment kod açıklayıcı)

## Indentation

- 4 space (no tabs)
- `SELECT` columns each on own line, indented 4 spaces
- `INNER JOIN` / `LEFT JOIN` indented to align with `FROM`
- `WHERE` / `GROUP BY` / `ORDER BY` align with `FROM`

```sql
SELECT
    p.ProductID,
    p.ProductName,
    c.CategoryName
FROM Products p
INNER JOIN Categories c ON p.CategoryID = c.CategoryID
WHERE p.Active = 1
ORDER BY p.ProductName;
```
