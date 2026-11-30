# Bits & Books database user manual

Bits & Books uses SQLite to store the bookstore catalog, inventory, customers, employees, orders, and ratings. The supplied CSV provides the catalog. The customer records, orders, ratings, staff, and stock counts are demonstration data. This manual covers the [delivered database](../Database/database.sqlite) and its [schema](../Database/schema.sql).

## 1. Open a practice copy

From the `UserManual` folder, use the SQLite command-line shell to open a copy. Run the examples in order on one fresh copy. Each copy gets its own folder.

```sh
practice_dir=$(mktemp -d)
cp ../Database/database.sqlite "$practice_dir/database.sqlite"
sqlite3 -bail -header -column "$practice_dir/database.sqlite"
```

SQLite normally starts new connections with foreign-key enforcement off. Enable it on every new connection before starting a transaction. The second statement should return `1`.

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;
```

The write examples group related changes between `BEGIN` and `COMMIT`. If a write fails, stop and run `ROLLBACK;` in the same connection before retrying. If the shell exits, SQLite rolls back any open transaction. Open a fresh practice copy to repeat the complete walkthrough.

## 2. Tables and columns

**PK** means primary key. **FK** means foreign key. An auto-generated integer PK uses `AUTOINCREMENT`. Optional fields accept `NULL`. The types below are the declared SQLite types. The format and range checks listed alongside them describe the rules the database enforces.

### Publisher

A publishing company that releases books. A publisher can be associated with several books.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `PublisherID` | `INTEGER` | PK, auto-generated | Publisher identifier |
| `Name` | `VARCHAR(100)` | `NOT NULL`, `UNIQUE` | Publisher name used in the catalog |

### Book

One catalog entry for a book edition, with its current price and stock count.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `ISBN` | `VARCHAR(13)` | PK, `NOT NULL`, valid ISBN character format in text storage | Edition identifier |
| `Title` | `VARCHAR(200)` | `NOT NULL` | Full book title |
| `PublicationYear` | `INTEGER` | Optional, integer when present | Publication year supplied by the catalog |
| `StockQuantity` | `INTEGER` | `NOT NULL`, default `0`, integer at least `0` | Current copies available |
| `Price` | `DECIMAL(10,2)` | `NOT NULL`, numeric from `0` through `99999999.99`, up to two decimal places | Current selling price per copy |
| `BPublisherID` | `INTEGER` | `NOT NULL`, FK to `Publisher.PublisherID` | Publisher of this edition |

Quote ISBNs in SQL so text identifiers keep leading zeros and a final uppercase `X`. The supplied catalog uses 10-character ISBNs. The database accepts nine digits followed by a digit or `X`, or exactly 13 digits.

### Author

A person who writes books. Co-authors have separate records and separate links to a shared book.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `AuthorID` | `INTEGER` | PK, auto-generated | Author identifier |
| `Bio` | `TEXT` | Optional | Short biography |
| `FirstName` | `VARCHAR(30)` | `NOT NULL` | First name |
| `MiddleName` | `VARCHAR(100)` | Optional | Middle names or initials |
| `LastName` | `VARCHAR(30)` | `NOT NULL` | Last name |

### Category

A genre or subject used to organize the catalog.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `CategoryID` | `INTEGER` | PK, auto-generated | Category identifier |
| `CategoryName` | `VARCHAR(30)` | `NOT NULL`, `UNIQUE` | Name such as Fantasy |
| `Description` | `TEXT` | Optional | Longer description of the category |

### Customer

A person who can place orders and rate books.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `CustomerID` | `INTEGER` | PK, auto-generated | Customer identifier |
| `FirstName` | `VARCHAR(30)` | `NOT NULL` | First name |
| `LastName` | `VARCHAR(30)` | `NOT NULL` | Last name |
| `Email` | `VARCHAR(80)` | `NOT NULL`, `UNIQUE` | Email used to identify one customer in a lookup |
| `Phone` | `VARCHAR(20)` | Optional | Contact phone number |
| `Street` | `VARCHAR(80)` | Optional | Street address |
| `City` | `VARCHAR(50)` | Optional | City |
| `State` | `VARCHAR(30)` | Optional | State or province |
| `ZIPCode` | `VARCHAR(10)` | Optional | Postal code stored as text |

### Employee

A bookstore staff member who can be assigned to process an order.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `EmployeeID` | `INTEGER` | PK, auto-generated | Employee identifier |
| `FirstName` | `VARCHAR(30)` | `NOT NULL` | First name |
| `LastName` | `VARCHAR(30)` | `NOT NULL` | Last name |
| `Email` | `VARCHAR(80)` | `NOT NULL`, `UNIQUE` | Work email |
| `Phone` | `VARCHAR(20)` | Optional | Contact phone number |
| `Position` | `VARCHAR(50)` | Optional | Job title |
| `HourlyRate` | `DECIMAL(8,2)` | Optional, numeric from `0` through `999999.99` with up to two decimal places when present | Hourly pay rate |

### Orders

The order header for one customer purchase. The reports count every recorded order except those marked `Cancelled`.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `OrderID` | `INTEGER` | PK, auto-generated | Order identifier |
| `OrderDate` | `DATE` | `NOT NULL`, valid calendar date stored as `YYYY-MM-DD` text | Date placed |
| `PaymentMethod` | `VARCHAR(30)` | `NOT NULL`, one of `Credit Card`, `Debit Card`, `Cash`, `Gift Card`, `PayPal` | Payment method |
| `OrderStatus` | `VARCHAR(30)` | `NOT NULL`, one of `Pending`, `Processing`, `Shipped`, `Delivered`, `Cancelled` | Current order status |
| `OCustomerID` | `INTEGER` | `NOT NULL`, FK to `Customer.CustomerID` | Customer who placed the order |
| `OEmployeeID` | `INTEGER` | Optional, FK to `Employee.EmployeeID` | Employee assigned to the order, if any |

### Order_Item

A line recording the quantity and sale price of one ISBN on an order. The unique pair `(OOrderID, OISBN)` limits each ISBN to one line per order. Use `Quantity` for multiple copies.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `OrderItemID` | `INTEGER` | PK, auto-generated | Order-line identifier |
| `Quantity` | `INTEGER` | `NOT NULL`, positive integer | Number of copies bought |
| `UnitPrice` | `DECIMAL(10,2)` | `NOT NULL`, numeric from `0` through `99999999.99`, up to two decimal places | Price per copy at the time of sale |
| `OOrderID` | `INTEGER` | `NOT NULL`, FK to `Orders.OrderID` | Order containing the line |
| `OISBN` | `VARCHAR(13)` | `NOT NULL`, FK to `Book.ISBN` | Book bought on this line |

### BookRating

A customer's star rating of a book. The unique pair `(RCustomerID, RISBN)` limits each customer to one rating per book.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `RatingID` | `INTEGER` | PK, auto-generated | Rating identifier |
| `Rating` | `INTEGER` | `NOT NULL`, integer from `1` to `5` | Star score |
| `RISBN` | `VARCHAR(13)` | `NOT NULL`, FK to `Book.ISBN` | Book being rated |
| `RCustomerID` | `INTEGER` | `NOT NULL`, FK to `Customer.CustomerID` | Customer giving the rating |

### Writes

Links books to their authors. The composite PK `(WISBN, WAuthorID)` allows one link per book and author.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `WISBN` | `VARCHAR(13)` | Part of PK, `NOT NULL`, FK to `Book.ISBN` | Book in the authorship link |
| `WAuthorID` | `INTEGER` | Part of PK, `NOT NULL`, FK to `Author.AuthorID` | Author in the link |

### Is_In

Links books to categories. The composite PK `(IISBN, ICategoryID)` allows one link per book and category.

| Column | Type | Constraints | What it stores |
| --- | --- | --- | --- |
| `IISBN` | `VARCHAR(13)` | Part of PK, `NOT NULL`, FK to `Book.ISBN` | Book in the category link |
| `ICategoryID` | `INTEGER` | Part of PK, `NOT NULL`, FK to `Category.CategoryID` | Category assigned to the book |

## 3. Look up inventory and sales

### Check for low stock

```sql
SELECT ISBN, Title, StockQuantity
FROM Book
WHERE StockQuantity < 5
ORDER BY StockQuantity, Title, ISBN;
```

On a fresh copy, this lists *Going Postal* at 0 copies, *Guards! Guards!* at 2, and *A Field Guide to American Houses* at 4.

### Find a customer's purchases

Avery Reader's unique email identifies the customer. The result has five lines. *Going Postal* appears on October 1 and October 20, 2026. The cancelled October 25 order is excluded.

```sql
SELECT b.Title, o.OrderDate, i.Quantity
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
JOIN Book AS b ON b.ISBN = i.OISBN
WHERE c.Email = 'avery.reader@example.com'
  AND o.OrderStatus <> 'Cancelled'
ORDER BY o.OrderDate, b.Title, o.OrderID, b.ISBN;
```

### Calculate order totals

An order total is derived from the sum of each line's quantity times its sale-time unit price. Using the stored `UnitPrice` keeps historical totals accurate when the catalog price changes. This query sums cents, then displays dollars. Avery's three eligible orders total $40.93, $15.98, and $31.96 by date.

```sql
SELECT o.OrderID, o.OrderDate,
       SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)) / 100.0 AS OrderPrice
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
WHERE c.Email = 'avery.reader@example.com'
  AND o.OrderStatus <> 'Cancelled'
GROUP BY o.OrderID, o.OrderDate
ORDER BY o.OrderDate, o.OrderID;
```

The [complete query file](../Queries/queries.sql) also covers author rankings, revenue, and above-average spenders. The [saved results](../Queries/query_results.md) show their output on the submitted data.

## 4. Add a book, then record a sale

### Add the book and both catalog links

This transaction adds a fictional publisher, category, book, and author. It uses the unique publisher and category names to find their generated IDs. The `Writes` insert immediately follows the author insert, so `last_insert_rowid()` is the new author's ID on this connection.

Each book should have at least one author and category. Add both links before committing. The foreign keys check the referenced rows, and the write workflow must supply the links.

```sql
BEGIN IMMEDIATE;

INSERT INTO Publisher (Name)
VALUES ('Bits & Books Practice Press');

INSERT INTO Category (CategoryName, Description)
VALUES ('Practice Guides', 'Fictional titles used in the manual walkthrough');

INSERT INTO Book (ISBN, Title, PublicationYear, StockQuantity, Price, BPublisherID)
VALUES (
    '9780000000002', 'The Practice Bookshelf', 2026, 10, 14.95,
    (SELECT PublisherID FROM Publisher WHERE Name = 'Bits & Books Practice Press')
);

INSERT INTO Author (FirstName, MiddleName, LastName, Bio)
VALUES ('Robin', 'Quinn', 'Example', 'Fictional author for the practice catalog');

INSERT INTO Writes (WISBN, WAuthorID)
VALUES ('9780000000002', last_insert_rowid());

INSERT INTO Is_In (IISBN, ICategoryID)
VALUES (
    '9780000000002',
    (SELECT CategoryID FROM Category WHERE CategoryName = 'Practice Guides')
);

COMMIT;
```

Check the linked rows. The result should show *The Practice Bookshelf* with Bits & Books Practice Press, Robin Quinn Example, and Practice Guides.

```sql
SELECT b.Title, p.Name AS Publisher,
       a.FirstName || ' ' || COALESCE(a.MiddleName || ' ', '') || a.LastName AS Author,
       category.CategoryName
FROM Book AS b
JOIN Publisher AS p ON p.PublisherID = b.BPublisherID
JOIN Writes AS w ON w.WISBN = b.ISBN
JOIN Author AS a ON a.AuthorID = w.WAuthorID
JOIN Is_In AS link ON link.IISBN = b.ISBN
JOIN Category AS category ON category.CategoryID = link.ICategoryID
WHERE b.ISBN = '9780000000002';
```

### Add a customer, assign an employee, and record the purchase

An order needs at least one line. Create the order, its line, and the stock adjustment in the same transaction. Here the line insert immediately follows the order insert and uses the generated order ID. Two copies sell at a discounted unit price of $12.50, and the explicit stock update records the two copies leaving inventory. The transaction also records the customer's first rating of this book.

```sql
BEGIN IMMEDIATE;

INSERT INTO Customer (FirstName, LastName, Email, City, State)
VALUES ('Jamie', 'Reader', 'jamie.reader@example.com', 'Columbus', 'OH');

INSERT INTO Employee (FirstName, LastName, Email, Position, HourlyRate)
VALUES ('Sam', 'Practice', 'sam.practice@example.com', 'Bookseller', 18.50);

INSERT INTO Orders (OrderDate, PaymentMethod, OrderStatus, OCustomerID, OEmployeeID)
VALUES (
    '2026-10-28', 'Credit Card', 'Delivered',
    (SELECT CustomerID FROM Customer WHERE Email = 'jamie.reader@example.com'),
    (SELECT EmployeeID FROM Employee WHERE Email = 'sam.practice@example.com')
);

INSERT INTO Order_Item (OOrderID, OISBN, Quantity, UnitPrice)
VALUES (last_insert_rowid(), '9780000000002', 2, 12.50);

UPDATE Book
SET StockQuantity = StockQuantity - 2
WHERE ISBN = '9780000000002';

INSERT INTO BookRating (Rating, RISBN, RCustomerID)
VALUES (
    5, '9780000000002',
    (SELECT CustomerID FROM Customer WHERE Email = 'jamie.reader@example.com')
);

COMMIT;
```

The practice sale should show two copies, a $25.00 total, and eight copies left in stock.

```sql
SELECT o.OrderDate, b.Title, i.Quantity, i.UnitPrice,
       i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER) / 100.0 AS LineTotal,
       b.StockQuantity
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
JOIN Book AS b ON b.ISBN = i.OISBN
WHERE c.Email = 'jamie.reader@example.com' AND b.ISBN = '9780000000002';
```

## 5. Remove records and preserve sales history

Enable foreign keys again if you opened a new connection. Run this before starting the deletion examples.

```sql
PRAGMA foreign_keys = ON;
PRAGMA foreign_keys;
```

### Understand what a deletion affects

Every FK uses `ON UPDATE CASCADE` so an updated parent key is reflected in its references. Deletion rules depend on the relationship.

| Rule | Effect in Bits & Books |
| --- | --- |
| `RESTRICT` | A publisher, author, or category with catalog links cannot be deleted. A customer with orders or ratings and a book with order items or ratings are also protected. This includes references from cancelled orders. |
| `SET NULL` | Deleting an employee clears the assignment on their orders and preserves the order records. |
| `CASCADE` | Deleting an order removes its item lines. Deleting an eligible book removes its `Writes` and `Is_In` links. Authors and categories remain available for other books. |

Keep historical orders and their item lines for reporting. To record a cancellation, change the order's status to `Cancelled` and reconcile any prior stock adjustments as part of the same operation. The status change excludes the order from sales reporting and leaves its item records available for reference.

### Remove the practice rating

After the walkthrough, run this on the same copy. The email and ISBN identify exactly the rating created above. `RowsDeleted` should be `1`.

```sql
BEGIN IMMEDIATE;

DELETE FROM BookRating
WHERE RISBN = '9780000000002'
  AND RCustomerID = (SELECT CustomerID FROM Customer WHERE Email = 'jamie.reader@example.com');

SELECT changes() AS RowsDeleted;
COMMIT;
```

### Preview deleting an unsold book

In the supplied database, *The Second Time Around* has authorship and category links and has no order items or ratings. The following transaction checks for sales and ratings before deleting the row. The expected output is `1` book deleted and zero remaining links within the transaction. The rollback restores the book and its links.

```sql
BEGIN IMMEDIATE;

DELETE FROM Book
WHERE ISBN = '0743206061'
  AND NOT EXISTS (SELECT 1 FROM Order_Item WHERE OISBN = Book.ISBN)
  AND NOT EXISTS (SELECT 1 FROM BookRating WHERE RISBN = Book.ISBN);

SELECT changes() AS BooksDeleted;
SELECT
    (SELECT COUNT(*) FROM Writes WHERE WISBN = '0743206061') AS AuthorLinks,
    (SELECT COUNT(*) FROM Is_In WHERE IISBN = '0743206061') AS CategoryLinks;

ROLLBACK;
```

### Take a sold book out of stock

Keep the book and its history when inventory runs out. On the practice copy, set *Guards! Guards!* to zero stock. Its existing order lines remain available to the reports.

```sql
UPDATE Book
SET StockQuantity = 0
WHERE ISBN = '0061020648';

SELECT Title, StockQuantity
FROM Book
WHERE ISBN = '0061020648';
```

### Try a deletion that SQLite blocks

Run this last example by itself on the practice copy. *Going Postal* has order items and a rating. With foreign keys enabled, the `DELETE` returns `FOREIGN KEY constraint failed` and leaves the book and its history intact.

```sql
PRAGMA foreign_keys = ON;

DELETE FROM Book
WHERE ISBN = '0060502935';
```
