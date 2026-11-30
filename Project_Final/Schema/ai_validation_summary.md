# Bits & Books relational schema AI validation

**Tool** OpenAI Codex

**Inputs** The final Chen ERD and its editable source, the relational schema document, `schema.sql`, the Checkpoint 04 feedback, the TA's constraint findings, and the Checkpoint 04 data and database.

## Validation prompt

> Compare the relational schema document with the final Chen ERD and SQLite DDL. Check that the nine entities, flattened composite attributes, derived OrderPrice, and all nine relationships map to the correct tables and columns. Verify primary keys, the order of composite keys, unique constraints, foreign-key targets and compatible declared types, nullability, defaults, checks, and referential actions. Flag outdated names, ambiguous notation, key rules SQLite fails to enforce, and any minimum participation that depends on a check outside the foreign keys. Report each revision and how you verified it against a fresh build from the Checkpoint 04 data.

## Findings and revisions

| Finding | Revision |
| --- | --- |
| Control characters replaced the FK arrows in the earlier document, and the key notation used different markers in the legend and column lists. | Replaced the inline lists with column tables that identify PKs, FKs, types, nullability, defaults, and constraints. Each junction table states its composite key in column order. |
| Earlier schema materials listed `BookID` and `PublicationDate`. The earlier validation also flagged an unclear `Order_Item`–`Book` relationship. | Verified the current ISBN key, `PublicationYear`, optional `MiddleName`, `Orders` table name, and `REFERS_TO` relationship against the final ERD and DDL. The document also shows the unique customer/book pair in `BookRating`. |
| The mapping lacked a relationship-by-relationship comparison of cardinalities and referential actions. It omitted the minimum category participation for books. | Mapped all nine ERD relationships to eleven foreign keys and documented every delete rule and the shared `ON UPDATE CASCADE` rule. The mapping distinguishes optional employee assignment from required references and records the minimum book and order participation. |
| SQLite accepted a missing ISBN despite the text primary key. | Added explicit `NOT NULL` to `Book.ISBN`. A missing ISBN and a duplicate ISBN both failed in the rebuilt database. |
| Deleting a linked author or category removed its junction rows. | Changed the author-side FK in `Writes` and the category-side FK in `Is_In` to `ON DELETE RESTRICT`. Deleting a linked author or category now fails and preserves its catalog links. |

## Section 2 verification

- Compared the document with SQLite metadata and the editable ERD. All 11 tables, 51 columns, nine relationships, and 11 foreign-key mappings matched. Both composite primary keys and all three additional unique constraints matched.
- Built a fresh in-memory database using the revised `schema.sql` and Checkpoint 04 `data.sql`. Compared every user table with the Checkpoint 04 database. All rows matched, `PRAGMA integrity_check` returned `ok`, and `PRAGMA foreign_key_check` found no violations.
- Tested the keys and delete rules with foreign keys enabled. SQLite rejected missing and duplicate keys, invalid references, duplicate junction rows, duplicate customer/book ratings, and deletion of a linked author or category. Removing an employee cleared the order assignment, and removing an order deleted its items.
- Confirmed that author Name and customer Address flatten into columns, and that `OrderPrice` is derived from quantities and sale-time unit prices. The loaded data meets the ERD minimums for authors and categories per book and items per order. Those minimums require a check for missing child rows beyond the FK declarations.

Section 3 adds ISBN, numeric, and date checks and three more unique constraints. The relational schema document reflects the current implementation. The [database validation summary](../Database/ai_validation_summary.md) records the follow-up checks.
