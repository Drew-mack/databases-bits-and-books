# Bits & Books ETL report

The supplied Windows-1252 catalog is included as `source_catalog.csv`. It contains 109 rows with an ISBN and 32 author continuation rows, following a title row and a header. The import produces 108 distinct books because one ISBN appears under two categories.

## Catalog import

1. Read the seven catalog fields and trim surrounding whitespace. Store the ISBN as text, convert the currency field to a number, and store the supplied publication year as an integer. The imported records retain 95 ISBNs with a leading zero, four with a final `X`, and accented names such as Albert-László Barabási.
2. Reuse catalog publishers and categories by trimmed name. Split comma-separated author cells, attach blank-ISBN continuation rows to the preceding book, and store each author's first, middle, and last names separately. Reuse an author when all three name parts match. Twenty-eight authors have a middle name or initial.
3. Store each ISBN once and record authors and categories through `Writes` and `Is_In`. A repeated ISBN may add links, while conflicting title, publisher, year, or price data stops the import. ISBN `0743206061` has both source categories, Accounting & Finance and Literature & Fiction. ISBN `0262024829` is linked to both Simon Benninga and Benjamin Czaczkes.
4. Load demonstration records and verify that every book has an author and a category and every order has an item. Check foreign keys and database integrity before publishing the SQLite file.

| Catalog table | Rows | Demonstration table | Rows |
| --- | ---: | --- | ---: |
| Book | 108 | Customer | 5 |
| Author | 101 | Employee | 2 |
| Publisher | 61 | Orders | 9 |
| Category | 9 | Order_Item | 15 |
| Writes | 141 | BookRating | 2 |
| Is_In | 109 | | |

## Demonstration data

Customers, addresses, employees, orders, ratings, and stock values are fictional. Orders span October and November 2026. They include assignments to two employees and one unassigned order. Four customers have a street address and ZIP code. Dana Lee's street address and ZIP code are left blank. Stock is a current snapshot. Each item stores the price at the time of sale, including two illustrative discounts. Each order has at most one line per ISBN, and the quantity gives the number of copies on that line.

The sales cases below count recorded orders other than `Cancelled`. The average includes Dana Lee at zero, and each co-author receives full credit for a shared title in author rankings.

| Case | Expected result |
| --- | --- |
| Repeat purchase | Avery Reader buys Going Postal on October 1 and October 20, 2026. A purchase history shows both dates, and the distinct Pratchett buyer/title list shows the title once for Avery. |
| Cancelled order | Avery's October 25 order holds two copies of Going Postal at $7.99 each. Its two copies and $15.98 are excluded from sales totals. The order has no employee assignment. |
| Customers tied for copies purchased | Avery Reader and Casey Morgan tie at nine copies each. |
| Authors tied for copies sold | Stephen King and Terry Pratchett each sell nine copies. |
| Authors tied for revenue | Stephen Wolfram and Steven Root each earn $89.90. Casey Morgan and Blair Reed buy from the two different winners. |
| Above-average boundary | Total spending is $485.65 across five customers. Ellis Park spends exactly the $97.13 average. Only Blair Reed at $153.82 and Casey Morgan at $145.83 exceed it. |
| Co-authored sale and low stock | Avery purchases A Field Guide to American Houses, credited to Lee and Virginia McAlester. The stock snapshot includes counts of 0, 2, and 4. |

## Rebuild and verification

From this folder, build with Python 3.9 or newer and provide a new destination. The importer refuses to overwrite a database.

```sh
python3 etl.py /path/to/new-database.sqlite
```

Alternatively, rebuild the same data from the SQL files with the SQLite CLI and an unused destination.

```sh
sqlite3 -bail /path/to/new-database.sqlite <<'SQL'
.read schema.sql
.read data.sql
PRAGMA integrity_check;
PRAGMA foreign_key_check;
SQL
```

Both rebuilds matched the delivered schema, all 11 tables, and the auto-generated ID sequences. `PRAGMA integrity_check` returned `ok` and `PRAGMA foreign_key_check` returned no rows. An independent comparison of all 108 books found zero differences in title, price, publication year, publisher, author links, or category links. See the [database validation summary](ai_validation_summary.md) for the integrity tests and results.
