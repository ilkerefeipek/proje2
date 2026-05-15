# Normalization (1NF → 2NF → 3NF)

Bu döküman e-commerce schema'sının normalization sürecini açıklar.

## Başlangıç — denormalized "Orders" örneği

Tipik bir flat tablo şöyle olabilirdi:

```
Orders_Flat (
  OrderID,
  UserName, UserEmail, UserPhone,
  AddressLine, City, PostalCode,
  ProductName, CategoryName, SupplierName, UnitPrice, Quantity,
  OrderDate, Status
)
```

Her sipariş kalemi bir satır → veri tekrarı + anomali riskleri.

---

## 1NF (First Normal Form)

**Kural:** Atomic değerler, tekrarlanan gruplar yok, her satır tekil.

**Uygulama:**
- Telefon numarası çoğul olabilir → `UserTelephones` ayrı tabloya alındı (composite primary phone + secondary phones)
- Her hücrede tek değer (no comma-separated lists)
- Her satır PRIMARY KEY ile unique (IDENTITY columns)

**Sonuç:** Tüm değerler atomic, tablolar set semantics taşır.

---

## 2NF (Second Normal Form)

**Kural:** 1NF + PRIMARY KEY'in PARÇASI olan kolonların FUNCTIONAL DEPENDENCY'leri kaldırılır.

**Uygulama:**
- `OrderDetails` kompozit logical PK olarak `(OrderID, ProductID)` düşünülebilirdi. Bunun yerine surrogate `OrderDetailID IDENTITY` PK kullanıldı + `UNIQUE (OrderID, ProductID)` constraint.
- `Quantity / UnitPrice / DiscountRate / Kdv` — `OrderID + ProductID`'ye bağımlı (kompozite key'in tamamına). Partial dependency yok.
- Eğer `Users.Country` gibi bir kolon olsaydı ve sadece `UserName`'e bağımlı olsaydı (kompozit PK varsayımıyla), o `Country` ayrı tabloya çıkarılırdı.

**Sonuç:** Partial dependency yok.

---

## 3NF (Third Normal Form)

**Kural:** 2NF + non-key kolonlar arasında TRANSITIVE DEPENDENCY yok.

**Uygulama:**

### Örnek 1: Categories ayrı tablo
- `Products.CategoryName` ekleseydik → `CategoryName` `Products.PK`'ya değil de `CategoryID`'ye transitive bağımlı olurdu.
- Çözüm: `Categories` tablosu + `Products.CategoryID FK`. `CategoryName` sadece `Categories` tablosunda var.

### Örnek 2: Suppliers ayrı tablo
- `Products.SupplierName + SupplierEmail` denormalize edilseydi her ürün satırı tedarikçi bilgisini tekrar yazardı.
- Çözüm: `Suppliers` tablosu + `Products.SupplierID FK`.

### Örnek 3: Statuses lookup
- `Orders.StatusName` ("Beklemede", "Kargoya Verildi") denormalize edilse — typo riski + güncelleme zorluğu.
- Çözüm: `Statuses` tablosu + `Orders.StatusID FK`.

### Örnek 4: Categories self-reference (hierarchy)
- `Categories.ParentCategoryName` denormalize edilse — alt kategori parent name'i tekrar tutmak gerekirdi.
- Çözüm: `ParentCategoryID FK → Categories(CategoryID)` self-reference.

### Örnek 5: Addresses ayrı
- `Users.AddressLine + City + PostalCode` denormalize edilse — bir kullanıcının birden fazla adresi olamazdı (1NF violation) veya kullanıcı tek adres ile sınırlanırdı.
- Çözüm: `Addresses` ayrı tablo + `UserID FK`. 1:N relation kuruldu.

**Sonuç:** Transitive dependency yok. Her non-key column directly PK'ya bağımlı.

---

## Kabul Edilen "Sapmalar" — Snapshot Pattern

`OrderDetails` tablosunda `UnitPrice / Kdv / DiscountRate` snapshot'ı saklanıyor — Products'tan tekrar.

**Bu 3NF ihlali değil mi?**

Hayır. Sebebi: bu kolonlar **siparişin tarihsel state'ini** kaydeder, "current" Products değerine bağımlı değil. Ürün fiyatı bugün değişirse, geçmiş sipariş fiyatı KORUNUR. Bu intentional "temporal snapshot" pattern'i — denormalize değil, business requirement.

Benzer yaklaşım: `Addresses.PhoneNumber` denormalized cache (primary phone lookup'tan kaçınmak için).

---

## Özet Tablosu

| Form | Kural | Bu schema'da uygulama |
|---|---|---|
| 1NF | Atomic, no repeating groups | ✅ Tüm tablolar |
| 2NF | No partial dependency on composite PK | ✅ Surrogate IDs kullanıldı |
| 3NF | No transitive dependency | ✅ Categories, Suppliers, Statuses, Addresses ayrı |
| BCNF | Every FD: determinant → candidate key | ✅ Tüm FD'ler PK üzerinden |

BCNF (Boyce-Codd) varsayımları 3NF ile pratikte örtüşür bu schema için.
