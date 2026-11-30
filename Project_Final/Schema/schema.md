# Bits & Books relational schema

The nine entities in the Chen ERD each map to a table. The two many-to-many relationships add the junction tables `Writes` and `Is_In`, for a total of eleven tables. The column types and constraints below match [`Database/schema.sql`](../Database/schema.sql).

## Tables and keys

**PK** means primary key and **FK** means foreign key. The eight `INTEGER` surrogate keys are generated with `AUTOINCREMENT`. In a composite PK, the listed columns form one key together. An em dash means the column has no additional declared constraint and accepts `NULL`.

### Publisher

| Column | Declared type | Constraints |
| --- | --- | --- |
| `PublisherID` | `INTEGER` | PK, auto-generated |
| `Name` | `VARCHAR(100)` | `NOT NULL`, `UNIQUE` |

### Book

| Column | Declared type | Constraints |
| --- | --- | --- |
| `ISBN` | `VARCHAR(13)` | PK, `NOT NULL`, check for 10 ISBN characters or 13 digits in text storage |
| `Title` | `VARCHAR(200)` | `NOT NULL` |
| `PublicationYear` | `INTEGER` | Nullable, integer storage when present |
| `StockQuantity` | `INTEGER` | `NOT NULL`, default `0`, nonnegative integer storage |
| `Price` | `DECIMAL(10,2)` | `NOT NULL`, numeric storage, range `0` to `99999999.99`, up to two decimal places |
| `BPublisherID` | `INTEGER` | FK to `Publisher.PublisherID`, `NOT NULL` |

### Author

| Column | Declared type | Constraints |
| --- | --- | --- |
| `AuthorID` | `INTEGER` | PK, auto-generated |
| `Bio` | `TEXT` | — |
| `FirstName` | `VARCHAR(30)` | `NOT NULL` |
| `MiddleName` | `VARCHAR(100)` | — |
| `LastName` | `VARCHAR(30)` | `NOT NULL` |

### Category

| Column | Declared type | Constraints |
| --- | --- | --- |
| `CategoryID` | `INTEGER` | PK, auto-generated |
| `CategoryName` | `VARCHAR(30)` | `NOT NULL`, `UNIQUE` |
| `Description` | `TEXT` | — |

### Customer

| Column | Declared type | Constraints |
| --- | --- | --- |
| `CustomerID` | `INTEGER` | PK, auto-generated |
| `FirstName` | `VARCHAR(30)` | `NOT NULL` |
| `LastName` | `VARCHAR(30)` | `NOT NULL` |
| `Email` | `VARCHAR(80)` | `NOT NULL`, `UNIQUE` |
| `Phone` | `VARCHAR(20)` | — |
| `Street` | `VARCHAR(80)` | — |
| `City` | `VARCHAR(50)` | — |
| `State` | `VARCHAR(30)` | — |
| `ZIPCode` | `VARCHAR(10)` | — |

### Employee

| Column | Declared type | Constraints |
| --- | --- | --- |
| `EmployeeID` | `INTEGER` | PK, auto-generated |
| `FirstName` | `VARCHAR(30)` | `NOT NULL` |
| `LastName` | `VARCHAR(30)` | `NOT NULL` |
| `Email` | `VARCHAR(80)` | `NOT NULL`, `UNIQUE` |
| `Phone` | `VARCHAR(20)` | — |
| `Position` | `VARCHAR(50)` | — |
| `HourlyRate` | `DECIMAL(8,2)` | Nullable. When present, numeric storage, range `0` to `999999.99`, up to two decimal places |

### Orders

| Column | Declared type | Constraints |
| --- | --- | --- |
| `OrderID` | `INTEGER` | PK, auto-generated |
| `OrderDate` | `DATE` | `NOT NULL`, valid calendar date stored as `YYYY-MM-DD` text |
| `PaymentMethod` | `VARCHAR(30)` | `NOT NULL`, check for Credit Card, Debit Card, Cash, Gift Card, or PayPal |
| `OrderStatus` | `VARCHAR(30)` | `NOT NULL`, check for Pending, Processing, Shipped, Delivered, or Cancelled |
| `OCustomerID` | `INTEGER` | FK to `Customer.CustomerID`, `NOT NULL` |
| `OEmployeeID` | `INTEGER` | FK to `Employee.EmployeeID`, nullable |

### Order_Item

| Column | Declared type | Constraints |
| --- | --- | --- |
| `OrderItemID` | `INTEGER` | PK, auto-generated |
| `Quantity` | `INTEGER` | `NOT NULL`, positive integer storage |
| `UnitPrice` | `DECIMAL(10,2)` | `NOT NULL`, numeric storage, range `0` to `99999999.99`, up to two decimal places |
| `OOrderID` | `INTEGER` | FK to `Orders.OrderID`, `NOT NULL` |
| `OISBN` | `VARCHAR(13)` | FK to `Book.ISBN`, `NOT NULL` |

`UNIQUE (OOrderID, OISBN)` allows one line per ISBN on each order. The line quantity can be greater than one.

### BookRating

| Column | Declared type | Constraints |
| --- | --- | --- |
| `RatingID` | `INTEGER` | PK, auto-generated |
| `Rating` | `INTEGER` | `NOT NULL`, integer storage, range `1` to `5` |
| `RISBN` | `VARCHAR(13)` | FK to `Book.ISBN`, `NOT NULL` |
| `RCustomerID` | `INTEGER` | FK to `Customer.CustomerID`, `NOT NULL` |

`UNIQUE (RCustomerID, RISBN)` allows each customer to rate each book once.

### Writes

| Column | Declared type | Constraints |
| --- | --- | --- |
| `WISBN` | `VARCHAR(13)` | FK to `Book.ISBN`, `NOT NULL` |
| `WAuthorID` | `INTEGER` | FK to `Author.AuthorID`, `NOT NULL` |

The composite PK is `(WISBN, WAuthorID)`. Each author can be linked to a given book once.

### Is_In

| Column | Declared type | Constraints |
| --- | --- | --- |
| `IISBN` | `VARCHAR(13)` | FK to `Book.ISBN`, `NOT NULL` |
| `ICategoryID` | `INTEGER` | FK to `Category.CategoryID`, `NOT NULL` |

The composite PK is `(IISBN, ICategoryID)`. Each category can be linked to a given book once.

## ERD relationship mapping

The min..max beside each entity gives the number of times one instance of that entity can participate. Every foreign key uses `ON UPDATE CASCADE`. Enable enforcement with `PRAGMA foreign_keys = ON` on each SQLite connection.

| Relationship | ERD participation | Foreign-key mapping | On delete |
| --- | --- | --- | --- |
| PUBLISHED_BY | Book `1..1`, Publisher `0..N` | `Book.BPublisherID` → `Publisher.PublisherID` | `RESTRICT` |
| WRITES | Author `0..N`, Book `1..N` | `Writes.WISBN` → `Book.ISBN`<br>`Writes.WAuthorID` → `Author.AuthorID` | Book `CASCADE`<br>Author `RESTRICT` |
| IS_IN | Book `1..N`, Category `0..N` | `Is_In.IISBN` → `Book.ISBN`<br>`Is_In.ICategoryID` → `Category.CategoryID` | Book `CASCADE`<br>Category `RESTRICT` |
| PLACES | Customer `0..N`, Orders `1..1` | `Orders.OCustomerID` → `Customer.CustomerID` | `RESTRICT` |
| PROCESSES | Employee `0..N`, Orders `0..1` | `Orders.OEmployeeID` → `Employee.EmployeeID` | `SET NULL` |
| CONTAINS | Orders `1..N`, Order_Item `1..1` | `Order_Item.OOrderID` → `Orders.OrderID` | `CASCADE` |
| REFERS_TO | Order_Item `1..1`, Book `0..N` | `Order_Item.OISBN` → `Book.ISBN` | `RESTRICT` |
| GIVES | Customer `0..N`, BookRating `1..1` | `BookRating.RCustomerID` → `Customer.CustomerID` | `RESTRICT` |
| RATES | BookRating `1..1`, Book `0..N` | `BookRating.RISBN` → `Book.ISBN` | `RESTRICT` |

A required FK gives each child row exactly one referenced parent. Employee assignment is optional, so deleting the employee clears the assignment and keeps the order. Restricting author and category deletion protects existing catalog links. Deleting a book that is eligible for deletion removes its junction rows.

## Attribute mapping and business rules

- The composite Author Name becomes `FirstName`, `MiddleName`, and `LastName`. The catalog import stores the parts between first and last in `MiddleName` when present.
- The composite Customer Address becomes `Street`, `City`, `State`, and `ZIPCode`. Each field can be absent.
- ISBN is the catalog key and is stored as text to preserve leading zeros and a final `X`. The catalog uses 10-character ISBNs, with nine digits followed by a digit or `X`. The database also accepts 13-digit ISBNs. The source supplies a publication year, which maps directly to `PublicationYear`.
- `OrderPrice` is derived by grouping `Order_Item` by `OOrderID` and computing `SUM(Quantity * UnitPrice)`. Each line stores the sale-time `UnitPrice` so changes to the catalog price leave prior order totals intact.
- Each book should have at least one author and category, and each order should have at least one item. Foreign keys validate existing links. The ETL verifies all three minimums before publishing the database. Other write workflows must check for missing child rows when creating books or orders or removing their links.
