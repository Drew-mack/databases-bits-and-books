# Bits & Books SQLite and ETL AI validation

**Tool** OpenAI Codex

**Inputs** The supplied catalog, Checkpoint 04 ETL and database, the current relational design, the final schema and dataset, the grading rubric, and the professor and TA feedback.

## Validation prompt

> Review the final SQLite schema and populated database against the SQLite Database and ETL criteria and the Checkpoint 04 and TA feedback. Compare every catalog field and the full author and category associations with the supplied CSV. Rebuild the database independently from the CSV and from schema.sql plus data.sql, then compare the schema, rows, and ID sequences. Test invalid ISBNs, numeric storage, date formats, uniqueness, foreign-key actions, and the importer failure path. Calculate the sample sales and verify the author ties, repeated title, cancelled order, and above-average boundary. Report revisions, evidence, and remaining enforcement limits.

## Findings and revisions

| Finding | Revision |
| --- | --- |
| SQLite column declarations allowed malformed ISBNs and values such as `'$7.99'` for price or `'two'` for quantity. | Added storage-class and range checks for integers and money, a canonical calendar-date check, and a text-format check for 10-character or 13-digit ISBNs. The ISBN check preserves leading zeros and permits a final uppercase `X` in ISBN-10. |
| Duplicate publisher or category names and duplicate ISBN lines on the same order were possible. | Added `UNIQUE` for publisher and category names and for `(OOrderID, OISBN)`. The same title can still appear on separate orders. |
| The author and category relationships required restrictive delete actions and ISBN needed an explicit non-null key. | Carried the revised Section 2 key rules into the populated database. The build checks for an author and category for each book and an item for each order. |
| The sample data lacked author ties, a repeat purchase, a cancellation, and a spender exactly at the average. | Expanded the demonstration data, kept the no-order customer, and verified the expected results under the documented non-cancelled sales rule. |
| The final package lacked an ETL report and self-contained database build inputs. | Included the source catalog, importer, DDL, insert script, and populated database. Documented transformations, counts, sample cases, and rebuild steps in the ETL report. |

## Verification results

- An independent CSV comparison matched title, price, year, publisher, authors, and categories for all 108 ISBNs. It also confirmed that the packaged CSV matches the supplied file byte for byte.
- A CSV rebuild and a separate SQL rebuild both matched the delivered schema, all stored rows, and the auto-generated ID sequences. Both passed the SQLite integrity and foreign-key checks. The importer refused an existing destination and published no database when given a malformed catalog.
- Ran 36 negative tests on a rebuilt copy with foreign keys enabled. SQLite rejected missing and malformed ISBNs, currency strings in prices, text or fractional quantities, invalid dates, duplicate publisher/category names, duplicate order lines or ratings, and deletes that would remove referenced authors, categories, customers, or books. A valid 13-digit ISBN and the existing 10-character ISBNs with a final `X` passed. The employee `SET NULL` and order-item `CASCADE` actions also passed.
- Verified that nine copies tie for the top author count and $89.90 ties for the top author revenue. The data has two completed purchases of the same title by Avery, a separate cancelled purchase of that title, and a customer whose $97.13 spending equals the average exactly.

The ISBN check validates length and character format. The ETL checks the three parent-side minimums before publishing the database. Other write workflows must check that removing or replacing links leaves every book with an author and category and every order with an item.
