# Schema Design Rationale

## Tasarım Hedefleri

1. **3NF normalization** — veri tekrarını minimize, anomalileri önle.
2. **Audit trail** — Users + Products tablolarındaki değişiklikleri JSON snapshot ile izle (`AuditLog`).
3. **Soft delete** — `Users.Active` ve `Products.Active` flag'leri ile silme yerine pasifleştirme.
4. **Transactional consistency** — `sp_CreateOrderWithDetails` içinde sipariş + detay atomic.
5. **Snapshot pattern** — `OrderDetails.UnitPrice / Kdv / DiscountRate` sipariş anındaki değerleri saklar (Products güncellense bile geçmiş sipariş veri kaybetmez).

## Tablolar (12 toplam)

| Tablo | Sorumluluk | Önemli FK'ler |
|---|---|---|
| `Categories` | Ürün kategorileri (self-ref hierarchy) | `ParentCategoryID → Categories` |
| `Suppliers` | Tedarikçi bilgileri | — |
| `Statuses` | Sipariş lifecycle lookup | — |
| `Users` | Kullanıcı (admin / customer / support) | — |
| `UserTelephones` | Kullanıcı telefon numaraları | `UserID → Users` (CASCADE) |
| `Addresses` | Teslimat / fatura adresleri | `UserID → Users` (CASCADE) |
| `Products` | Katalog ürünleri | `CategoryID → Categories`, `SupplierID → Suppliers` |
| `Orders` | Sipariş header | `UserID, AddressID, StatusID` |
| `OrderDetails` | Sipariş kalemleri (snapshot fiyat/KDV) | `OrderID → Orders` (CASCADE), `ProductID → Products` |
| `Comments` | Ürün yorumları + rating | `UserID, ProductID → Products` (CASCADE) |
| `Messages` | Kullanıcı arası mesajlaşma | `SenderID, ReceiverID → Users` (no cascade) |
| `AuditLog` | Cross-cutting değişiklik kaydı | NO FK (loose-coupled history) |

## FK Cascade Policy

| FK | Davranış | Gerekçe |
|---|---|---|
| `UserTelephones.UserID` → `Users` | CASCADE | Kullanıcı pasif (soft delete) olsa bile fiziksel silme istisnası için telefon kaydı ayakta kalmamalı |
| `Addresses.UserID` → `Users` | CASCADE | Aynı sebep |
| `OrderDetails.OrderID` → `Orders` | CASCADE | Sipariş tamamen silinirse kalemleri de gider |
| `OrderDetails.ProductID` → `Products` | NO ACTION | Ürün silinmesi durumunda sipariş geçmişi korunur — Products.Active=0 (soft delete) tercih edilmeli |
| `Orders.UserID` → `Users` | NO ACTION | Sipariş geçmişi kullanıcıdan bağımsız korunur |
| `Comments.ProductID` → `Products` | CASCADE | Ürün siliniyorsa yorumları da gitmeli |
| `Messages.{Sender,Receiver}ID` → `Users` | NO ACTION | Multiple cascade paths çakışmasını önle (CASCADE on both → SQL Server hata verir) |

## Audit Pattern

`AuditLog` tablosu cross-cutting (FK'sız) — `Users` ve `Products` tablolarındaki INSERT/UPDATE/DELETE işlemlerini JSON snapshot ile kaydeder.

- `OldValues` (DELETE/UPDATE öncesi)
- `NewValues` (INSERT/UPDATE sonrası)
- `PerformedBy` (`SUSER_SNAME()` default)
- `PerformedAt` (`GETDATE()` default)

JSON formatı — `FOR JSON PATH, WITHOUT_ARRAY_WRAPPER`. Tek satır, parse edilebilir.

`trg_ProductsAudit` stock-only update'leri filtreler (decrement trigger sık tetiklendiği için audit gürültüsünü engeller).

## Stok Yönetimi

`trg_DecrementStock` — `OrderDetails AFTER INSERT` trigger'ı, sipariş kalemi eklenince ilgili ürünün stok değerini azaltır.

`sp_CreateOrderWithDetails`:
- `BEGIN TRANSACTION` + `TRY/CATCH` + `XACT_ABORT ON`
- Stok azaltma sonrası negatife düşmüşse `THROW` ile rollback
- JSON parametre ile sipariş kalemleri (`OPENJSON`)

## Soft Delete

- `sp_DeleteUser` — `UPDATE Users SET Active = 0`. Fiziksel silme yapılmaz.
- `Products.Active` — aynı pattern, ürün katalogdan çekilse bile sipariş geçmişi referansları kırılmaz.
- `Categories.Active` — yumuşak silme, ürünler hâlâ FK kuralları ile bağlı.

## Snapshot Pattern (OrderDetails)

`OrderDetails` tablosu 3 alan snapshot tutar:
- `UnitPrice` — sipariş anındaki ürün fiyatı
- `Kdv` — sipariş anındaki KDV oranı
- `DiscountRate` — sipariş anındaki indirim oranı

Sebep: ürün fiyatı sonradan değişse bile geçmiş sipariş raporları geçerli kalmalı.

## Index Stratejisi

8 NCI — sık WHERE filter + JOIN edilen kolonlarda:

| Index | Kolon | Sebep |
|---|---|---|
| `UQ_Users_EmailActive` | `Users.EmailAddress` WHERE Active=1 | Login lookup |
| `IX_Products_CategoryID` | `Products(CategoryID) INCLUDE (Name, Price, Stock)` WHERE Active=1 | Storefront category filter |
| `IX_Products_SupplierID` | `Products(SupplierID)` WHERE NOT NULL | Tedarikçi raporları |
| `IX_Orders_UserID_OrderDate` | `Orders(UserID, OrderDate DESC)` | Müşteri sipariş geçmişi |
| `IX_Orders_StatusID` | `Orders(StatusID, OrderDate DESC)` | Admin dashboard pending orders |
| `IX_OrderDetails_OrderID` | `OrderDetails(OrderID) INCLUDE (ProductID, Qty, Price)` | Sipariş detayı çekme |
| `IX_OrderDetails_ProductID` | `OrderDetails(ProductID)` | Ürün bazlı satış analizi |
| `IX_Comments_ProductID_Approved` | `Comments(ProductID, CreatedAt DESC)` WHERE Approved=1 | Storefront ürün yorumları |
| `IX_AuditLog_TableName_PerformedAt` | `AuditLog(TableName, PerformedAt DESC)` | Audit trail tarama |

## Türk KDV Oranları (CK_Products_Kdv)

`CHECK (Kdv IN (0, 1, 8, 10, 18, 20))`:
- **0**: gıda temel, eğitim
- **1**: belirli temel gıda 2024 öncesi
- **8**: belirli ürün gruplarında (2024 öncesi 8 → 10'a çıktı)
- **10**: 2024 itibarıyla orta KDV
- **18**: 2024 öncesi standart
- **20**: 2024 itibarıyla standart KDV
