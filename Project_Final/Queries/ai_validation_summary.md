# Bits & Books SQL query AI validation

**Tool** OpenAI Codex

**Inputs** The Checkpoint 04 questions and feedback, the earlier working queries, the final database and its schema and data SQL, and the final queries and generated results.

## Validation prompt

> Review queries (a) through (n) against the rubric, the Checkpoint 04 feedback, and the final database. Compute expected results independently from the base tables using integer cents. Compare all columns, rows, and ordering with executions of queries.sql and with the saved output. Verify repeated purchases, cancelled orders, zero-purchase customers, unsold books, customer and author ties, the exact average boundary, co-author credit, and the dynamic results for (m) and (n). Explain every correction and show the main arithmetic.

## Findings and corrections

| Finding | Correction |
| --- | --- |
| The Checkpoint 04 queries counted all orders. Against the final data, they counted Avery's cancelled October 25 purchase, returned 11 copies and $104.85 for Avery, and hid the customer and author copies-sold ties. | Apply the non-cancelled sales rule in every purchase-related query. Avery's totals are 9 copies and $88.87. Date history preserves both eligible Going Postal purchases, and the Pratchett buyer/title report counts the pair once. |
| The previous spending comparisons rounded customer totals before comparing with the average. Author revenue was also compared in rounded dollars. | Aggregate sale-time unit prices in integer cents. Queries (h) and (n) compare each customer's cents times the customer count with total cents. Queries (l) and (m) compare author revenue in cents. Convert to dollars for display. |
| Left joins that support zero totals need to retain their parent rows when every related order is cancelled. | Filter the order status inside the spending and quantity left joins. For book reports (i) and (j), aggregate qualifying sales first and then join them to all catalog books. Rankings in (f), (k), and (l) use groups with qualifying purchases. |
| The previous author ranking conclusions reflected the Checkpoint 04 sample and did not exercise both author ties in the submitted data. | Re-run all queries on the final database and publish the complete results, with both ties, downstream buyer and author sets, two-decimal dollar amounts, and stable sorting. |

## Independent check of all 14 queries

Read the base tables directly and calculated expected rows in Python using quantities, unit prices in cents, order statuses, and ISBN-to-author links. Compared column names, row values, row counts, and order with the submitted SQL. All 14 matched, and a fresh run reproduced the saved Markdown.

| Query | Rows | Check on the submitted data |
| --- | ---: | --- |
| (a) | 5 | Five Pratchett titles are below $10. The Color of Magic costs $13.99. |
| (b) | 5 | Avery has five eligible purchase lines, including Going Postal on October 1 and October 20. |
| (c) | 3 | A Field Guide to American Houses, Going Postal, and Guards! Guards! have 4, 0, and 2 copies in stock. |
| (d) | 4 | Three Pratchett buyers yield four distinct buyer/title pairs. Avery's two Going Postal purchases produce one pair. |
| (e) | 1 | Avery purchased `2 + 1 + 2 + 1 + 3 = 9` copies. |
| (f) | 2 | Avery and Casey tie at nine copies. Casey purchased `3 + 2 + 4`. |
| (g) | 5 | Avery $88.87, Casey $145.83, Blair $153.82, Dana $0.00, and Ellis $97.13. Avery's $88.87 is eight copies at $7.99 plus the $24.95 field guide. |
| (h) | 2 | The average is $485.65 divided by five, or $97.13. Blair and Casey are above it. Ellis equals it. |
| (i) | 108 | The rows sum to 26 copies, including four each for Going Postal and On Writing. The 96 unsold titles have zero copies sold. |
| (j) | 108 | Book revenues sum to $485.65. A New Kind of Science and Beyond Coso each lead at two copies times $44.95, or $89.90. |
| (k) | 2 | Stephen King sold `4 + 3 + 2 = 9` copies. Terry Pratchett sold `4 + 3 + 2 = 9` across his sold titles. |
| (l) | 2 | Stephen Wolfram and Steven J. Root each earned $89.90 from the two books leading in (j). |
| (m) | 2 | Casey bought Wolfram's book and Blair bought Root's. Both buyers appear. |
| (n) | 5 | Blair and Casey's distinct authors are Francis D. K. Ching, Stephen King, Terry Pratchett, Steven J. Root, and Stephen Wolfram. |

## Additional checks on in-memory copies

| Test change | Verified result |
| --- | --- |
| Add a delivered order for Ellis with 12 copies of A Field Guide to American Houses at $24.95 each. | The two McAlesters each become top authors with 13 copies and $324.35. Query (m) switches to Avery and Ellis. Ellis becomes the only above-average spender, and (n) returns the six authors of the three books Ellis bought. |
| Reduce Blair's order 4 price for A Visual Dictionary of Architecture by one cent, from $39.95 to $39.94. | The exact mean becomes $97.128. Ellis at $97.13 qualifies in (h), and (n) includes the authors of Ellis's books. |
| Set all orders to `Cancelled`. | Purchase histories and sales winners are empty. Customer and book totals that include zero sales still show the full customer or book list with zeros. |

The `WITH` clauses name intermediate results for a single statement. In (f), (k), and (l), the grouped totals are compared with the maximum using a scalar subquery in `WHERE`, so every tied group survives. In (h) and (n), scalar subqueries count customers and sum their cents, and the same comparison identifies the high spenders in both reports. Queries (m) and (n) join live groups back to the sales tables, so they follow changes in the data.

### Course-style version of (f)

For practice, the same customer ranking can be written with `HAVING` and a nested subquery. The inner query sums the eligible quantities for each customer, the middle query finds the maximum, and `HAVING` keeps every customer whose total equals it. This version also returns Avery and Casey, tied at nine copies.

```sql
SELECT c.CustomerID, c.FirstName, c.LastName, SUM(i.Quantity) AS TotalBooks
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
WHERE o.OrderStatus <> 'Cancelled'
GROUP BY c.CustomerID, c.FirstName, c.LastName
HAVING SUM(i.Quantity) = (
    SELECT MAX(CustomerTotals.TotalBooks)
    FROM (
        SELECT SUM(line.Quantity) AS TotalBooks
        FROM Orders AS purchase
        JOIN Order_Item AS line ON line.OOrderID = purchase.OrderID
        WHERE purchase.OrderStatus <> 'Cancelled'
        GROUP BY purchase.OCustomerID
    ) AS CustomerTotals
)
ORDER BY c.CustomerID;
```

Use the same pattern for (k) with grouped author quantities and for (l) with grouped author cents. For (m), use that maximum-revenue test to select the authors, then trace purchases of their books back to customers. For (h) and (n), start with spending totals for all customers, including zeros. Compare each total with the average, then in (n) trace purchases by those customers back to authors.

### Run the submitted queries

From the Queries folder, run the complete file with the SQLite CLI.

```sh
sqlite3 -readonly -bail ../Database/database.sqlite ".read queries.sql"
```
