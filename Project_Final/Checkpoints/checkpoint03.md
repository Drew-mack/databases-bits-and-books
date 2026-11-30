# Checkpoint 03 · SQLite implementation and first six queries

Historical record from Checkpoint_03.zip. The final deliverables use the current schema and database.

The third checkpoint implemented SQLite, loaded the catalog and sample sales, and submitted queries (a)–(f) with captured output.

## Changes reflected in the final submission

- The [final ETL report](../Database/etl_report.md) documents the author split, middle names, both categories for ISBN 0743206061, and verification of all 108 books against the course CSV.
- The [final SQL rebuild](../Database/data.sql) includes the DDL and rows. Final query (f) retains both customers tied for the maximum copies purchased.

## Original submission overview

### Checkpoint 03: SQLite Implementation and Query Output

This package contains the SQLite database built from `schema.sql`, the supplied book catalog, related sample records, and captured results for queries (a)-(f).

Run `python3 etl.py` from this folder to recreate `bits_and_books.db` from the included CSV and schema. `queries.sql` contains the six executable queries; `query_output.md` records their results against the included database.

The source `queries.sql` in the project had a stray `SQLite format 3` line and a malformed ending on query (f). Those were removed/corrected in this package. Query (a) returns the supplied Terry Pratchett titles priced below $10.

## Original ETL notes

### ETL notes

`etl.py` recreates the database locally from the supplied schema and source CSV.

1. It reads the CSV as Windows-1252 because the source includes characters outside UTF-8.
2. It skips the title/header rows and parses each book's ISBN, title, first author, publisher, year, price, and category.
3. Rows with a blank ISBN and a populated author cell are coauthors of the preceding book. The loader attaches those names to that book rather than treating them as separate records.
4. Publisher and category records are reused by name. Author records are reused by first and last name. It inserts the normalized catalog records and their `Writes` and `Is_In` relationships.
5. It adds a small sample set of customers, an employee, linked orders and order items, and one rating. The customer with email `email_example` gives the customer-specific queries a stable example. Foreign key checks are enabled.

The sample order and stock values are demonstration data because the source CSV only supplies catalog information. The supplied CSV remains unchanged in the package.

## Original queries (a)–(f)

````text
-- (a) Terry Pratchett books priced below $10
SELECT B.Title, B.Price
FROM Book AS B
JOIN Writes AS W ON B.ISBN = W.WISBN
JOIN Author AS A ON W.WAuthorID = A.AuthorID
WHERE A.FirstName = 'Terry' AND A.LastName = 'Pratchett' AND B.Price < 10
ORDER BY B.Title;

-- (b) Purchase history for the selected sample customer
SELECT B.Title, O.OrderDate AS PurchaseDate
FROM Customer AS C
JOIN Orders AS O ON C.CustomerID = O.OCustomerID
JOIN Order_Item AS I ON O.OrderID = I.OOrderID
JOIN Book AS B ON I.OISBN = B.ISBN
WHERE C.Email = 'email_example'
ORDER BY O.OrderDate, B.Title;

-- (c) Books with fewer than five copies in stock
SELECT B.Title, B.ISBN, B.StockQuantity
FROM Book AS B
WHERE B.StockQuantity < 5
ORDER BY B.StockQuantity, B.Title;

-- (d) Customers who purchased Terry Pratchett books
SELECT DISTINCT C.FirstName, C.LastName, B.Title
FROM Customer AS C
JOIN Orders AS O ON C.CustomerID = O.OCustomerID
JOIN Order_Item AS I ON O.OrderID = I.OOrderID
JOIN Book AS B ON I.OISBN = B.ISBN
JOIN Writes AS W ON B.ISBN = W.WISBN
JOIN Author AS A ON W.WAuthorID = A.AuthorID
WHERE A.FirstName = 'Terry' AND A.LastName = 'Pratchett'
ORDER BY C.LastName, C.FirstName, B.Title;

-- (e) Number of books purchased by the selected sample customer
SELECT C.FirstName, C.LastName, SUM(I.Quantity) AS TotalBooks
FROM Customer AS C
JOIN Orders AS O ON C.CustomerID = O.OCustomerID
JOIN Order_Item AS I ON O.OrderID = I.OOrderID
WHERE C.Email = 'email_example'
GROUP BY C.CustomerID, C.FirstName, C.LastName;

-- (f) Number of books purchased by each customer
SELECT C.FirstName, C.LastName, SUM(I.Quantity) AS TotalBooks
FROM Customer AS C
JOIN Orders AS O ON C.CustomerID = O.OCustomerID
JOIN Order_Item AS I ON O.OrderID = I.OOrderID
GROUP BY C.CustomerID, C.FirstName, C.LastName
ORDER BY TotalBooks DESC;
````

## Original captured query output

### Captured query output

Executed against the included `bits_and_books.db` after running `etl.py`. Each result below is the output of its corresponding query.

#### Query (a)

5 row(s).

| Title | Price |
| --- | --- |
| Going Postal | 7.99 |
| Guards! Guards! | 7.99 |
| Pyramids | 7.99 |
| Small Gods | 7.99 |
| Unseen Academicals | 7.99 |

#### Query (b)

2 row(s).

| Title | PurchaseDate |
| --- | --- |
| Going Postal | 2026-10-01 |
| Guards! Guards! | 2026-10-15 |

#### Query (c)

3 row(s).

| Title | ISBN | StockQuantity |
| --- | --- | --- |
| OCP: Oracle9i Certification Kit | 0782140661 | 2 |
| SQL Server 2000 for Experienced DBA's | 0072227885 | 2 |
| The Data Warehouse Toolkit: The Complete Guide to Dimensional Modeling | 0471200247 | 2 |

#### Query (d)

3 row(s).

| FirstName | LastName | Title |
| --- | --- | --- |
| Avery | Reader | Going Postal |
| Avery | Reader | Guards! Guards! |
| Blair | Reader | Pyramids |

#### Query (e)

1 row(s).

| FirstName | LastName | TotalBooks |
| --- | --- | --- |
| Avery | Reader | 3 |

#### Query (f)

3 row(s).

| FirstName | LastName | TotalBooks |
| --- | --- | --- |
| Avery | Reader | 3 |
| Casey | Reader | 3 |
| Blair | Reader | 1 |

#### Execution note

Query (f) ends in `ORDER BY TotalBooks DESC;` in this runnable copy; the project source had the invalid trailing text `total 928`. The stray leading text `SQLite format 3` was removed from the runnable SQL copy.

## Original query validation notes

### AI query validation summary

**Tool:** OpenAI Codex

**Scope:** Reviewed queries (a)-(f), executed them against the included SQLite database, and compared the returned rows with each query's filters, joins, grouping, and sort order.

| Query | Validation | Result |
|---|---|---|
| (a) | Filters Terry Pratchett books to prices below $10 and sorts titles alphabetically. | Pass: five matching titles. |
| (b) | Selects the sample customer by email and returns purchased titles in purchase-date/title order. | Pass: two purchased titles across two dates. |
| (c) | Selects books with stock below five and sorts by stock then title. | Pass: three low-stock sample books. |
| (d) | Joins purchases to authors and returns distinct customers/titles for Terry Pratchett. | Pass: three customer/title rows. |
| (e) | Sums item quantities for the selected customer. | Pass: Avery Reader purchased three books. |
| (f) | Sums item quantities per customer and sorts totals descending. | Pass: three customers with totals 3, 3, and 1. |

**Feedback and changes:** The supplied query file began with the non-SQL text `SQLite format 3`, and query (f) ended with invalid trailing text `total 928`. These prevented direct execution. The runnable `queries.sql` copy removes the leading text and ends query (f) with `ORDER BY TotalBooks DESC;`. All six queries then executed successfully. The source catalog contains six Terry Pratchett titles; only five meet query (a)'s under-$10 condition. The sample email and purchase records are documented in `ETL.md` because the CSV does not contain customers or orders.

**Validation boundary:** These results confirm the queries against this package's included sample database. Customer, order, employee, rating, and stock values are demonstration data, not source-provided business records.
