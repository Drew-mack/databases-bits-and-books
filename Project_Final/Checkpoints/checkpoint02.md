# Checkpoint 02 · ERD and relational mapping

Historical record from checkpoint2.zip. The final deliverables use the current schema and database.

The second checkpoint submitted a revised ERD, an annotated relational schema, and an AI review of how the design maps to keys and tables.

## Changes reflected in the final submission

- The [final schema](../Schema/schema.md) uses ISBN, PublicationYear, and MiddleName, and distinguishes PK and FK notation.
- The [final schema review](../Schema/ai_validation_summary.md) maps all nine ERD relationships and verifies the foreign-key rules and single rating per customer and book.

## Original relational schema

### Relational Schema: Bits & Books

**Notation:** `#` = primary key, `FK` = foreign key. Composite primary keys are marked with `#` on every attribute in the key. Underlined primary keys from the ERD are shown with `#`.

---

#### Tables

##### Book
**Book (ISBN#, BookID, Title, PublicationDate, StockQuantity, Price, BPublisherID#FK)**

- Foreign Key BPublisherID references Publisher
- Data types: ISBN – VARCHAR(13), BookID – INT (UNIQUE), Title – VARCHAR(200), PublicationDate – DATE, StockQuantity – INT, Price – DECIMAL(10,2), BPublisherID – INT (NOT NULL)

##### Publisher
**Publisher (PublisherID#, Name)**

- Data types: PublisherID – INT, Name – VARCHAR(100)

##### Author
**Author (AuthorID#, Bio, FirstName, LastName)**

- Data types: AuthorID – INT, Bio – TEXT, FirstName – VARCHAR(30), LastName – VARCHAR(30)

##### Category
**Category (CategoryID#, CategoryName, Description)**

- Data types: CategoryID – INT, CategoryName – VARCHAR(30), Description – TEXT

##### BookRating
**BookRating (RatingID#, Rating, RISBN#FK, RCustomerID#FK)**

- Foreign Key RISBN references Book
- Foreign Key RCustomerID references Customer
- Data types: RatingID – INT, Rating – INT (CHECK between 1 and 5), RISBN – VARCHAR(13) (NOT NULL), RCustomerID – INT (NOT NULL)

##### Customer
**Customer (CustomerID#, FirstName, LastName, Email, Phone, Street, City, State, ZIPCode)**

- Data types: CustomerID – INT, FirstName – VARCHAR(30), LastName – VARCHAR(30), Email – VARCHAR(80), Phone – VARCHAR(20), Street – VARCHAR(80), City – VARCHAR(50), State – VARCHAR(30), ZIPCode – VARCHAR(10)

##### Order
**Order (OrderID#, OrderDate, PaymentMethod, OrderStatus, OCustomerID#FK, OEmployeeID#FK)**

- Foreign Key OCustomerID references Customer
- Foreign Key OEmployeeID references Employee
- Data types: OrderID – INT, OrderDate – DATE, PaymentMethod – VARCHAR(30), OrderStatus – VARCHAR(30), OCustomerID – INT (NOT NULL), OEmployeeID – INT (NULL allowed)
- OrderPrice is a derived attribute in the ERD, so it is not stored. It is computed as SUM(Quantity × UnitPrice) over the order's items.
- `Order` is a reserved word in SQL, so use `Orders` (or quote the name) when creating the table.

##### Employee
**Employee (EmployeeID#, FirstName, LastName, Email, Phone, Position, HourlyRate)**

- Data types: EmployeeID – INT, FirstName – VARCHAR(30), LastName – VARCHAR(30), Email – VARCHAR(80), Phone – VARCHAR(20), Position – VARCHAR(50), HourlyRate – DECIMAL(8,2)

##### Order_Item
**Order_Item (OrderItemID#, Quantity, UnitPrice, OOrderID#FK, OISBN#FK)**

- Foreign Key OOrderID references Order
- Foreign Key OISBN references Book
- Data types: OrderItemID – INT, Quantity – INT (CHECK > 0), UnitPrice – DECIMAL(10,2), OOrderID – INT (NOT NULL), OISBN – VARCHAR(13) (NOT NULL)

##### Writes (junction table for Book and Author)
**Writes (WISBN#FK, WAuthorID#FK)**

- Composite primary key (WISBN, WAuthorID)
- Foreign Key WISBN references Book
- Foreign Key WAuthorID references Author
- Data types: WISBN – VARCHAR(13), WAuthorID – INT

##### Is_In (junction table for Book and Category)
**Is_In (IISBN#FK, ICategoryID#FK)**

- Composite primary key (IISBN, ICategoryID)
- Foreign Key IISBN references Book
- Foreign Key ICategoryID references Category
- Data types: IISBN – VARCHAR(13), ICategoryID – INT

---

#### Design Decisions

##### Many-to-many relationships
WRITES (Book and Author) and IS_IN (Book and Category) are both many-to-many, so each one became its own table: **Writes** and **Is_In**. Each junction table's primary key is the combination of its two foreign keys, which prevents the same pairing from being stored twice. A book can have many authors and categories, and an author or category can be linked to many books.

##### Surrogate keys
Every entity table except Book uses a surrogate key: a system-generated integer ID (auto-increment) with no real-world meaning. This covers Employee, Customer, Order, Order_Item, Publisher, Author, Category and BookRating. Names, emails and addresses are not guaranteed to be unique and can change, so a surrogate key lets each row be found and referenced reliably. Book instead uses the natural key ISBN, since it is a real-world unique identifier for a book, and BookID is kept as a UNIQUE alternate key. Writes and Is_In use composite keys made of their foreign keys.

##### Mapping choices
- One-to-many relationships are represented by a foreign key on the "many" side (PLACES, PROCESSES, CONTAINS, GIVES, ABOUT, PUBLISHED_BY).
- Composite attributes (Customer Address, Author Name) are split into atomic columns.
- A 1..1 participation in the ERD became a NOT NULL foreign key. PROCESSES is 0..1, so Order.OEmployeeID allows NULL, meaning an order can be unassigned.

---

#### Constraints and Assumptions

##### Keys and relationships
- Every foreign key references a primary key that exists, and every entity that needs a primary key has one.
- ISBN uniquely identifies a book. Each edition or format has its own ISBN.
- Every order is placed by a customer who is in the system, so there are no guest orders.
- An order may be unassigned to an employee (OEmployeeID is NULL), for example an order not yet processed.
- Every book has exactly one publisher.
- Every book has at least one author, and every order has at least one item. A plain foreign key cannot enforce a minimum count, so the application or a transaction enforces these.
- Every order item refers to exactly one book through OISBN.

##### Data and values
- All prices are in a single currency (USD).
- Order_Item.UnitPrice stores the price at the time of sale, so later changes to Book.Price do not change past orders.
- Quantity is greater than 0, Price is at least 0, StockQuantity is at least 0, and Rating is between 1 and 5.
- PaymentMethod and OrderStatus come from a fixed set of values (for example Pending, Shipped, Delivered, Cancelled).
- Email is unique for each customer and each employee.
- Phone is stored as text, since it may include symbols or leading zeros.
- Each customer has one address, stored in the Customer table.

##### Integrity and design
- Deleting a customer, book or publisher that is referenced elsewhere is blocked (RESTRICT) to preserve history. Deleting an order cascades to its order items, and deleting a book or author cascades to the junction rows.
- If an employee is removed, their orders remain and OEmployeeID is set to NULL.
- All attributes are atomic (first normal form). City, State and ZIPCode stay together in Customer for simplicity, even though ZIPCode determines city and state.
- A customer may rate the same book more than once, unless a UNIQUE (RCustomerID, RISBN) constraint is added.

## Original AI validation notes

### AI Validation Summary: Bits & Books Relational Schema

**Tool used:** Claude (Anthropic)
**Input:** the Relational Schema document and the revised Chen-notation ERD
**Checks performed:** consistency with the ERD, representation of all relationships, key constraints

---

#### 1. Consistency with the ERD

| Check | Result |
|---|---|
| All 9 entities (Employee, Customer, Order, Order_Item, Book, Publisher, Author, Category, BookRating) have a table | Pass |
| Attributes match the ERD | Pass, with one exception: OrderPrice (see feedback item 2) |
| Composite attributes (Customer Address, Author Name) flattened into atomic columns | Pass |
| Table and column names are consistent with the ERD | Pass |

#### 2. Relationship coverage

| ERD relationship | Cardinality | Schema representation | Result |
|---|---|---|---|
| PROCESSES | Employee 0..N, Order 0..1 | Order.OEmployeeID references Employee | Pass |
| PLACES | Customer 0..N, Order 1..1 | Order.OCustomerID references Customer | Pass |
| CONTAINS | Order 1..N, Order_Item 1..1 | Order_Item.OOrderID references Order | Pass |
| GIVES | Customer 0..N, BookRating 1..1 | BookRating.RCustomerID references Customer | Pass |
| ABOUT | BookRating 1..1, Book 0..N | BookRating.RISBN references Book | Pass |
| PUBLISHED_BY | Book 1..1, Publisher 0..N | Book.BPublisherID references Publisher | Pass |
| WRITES | Many-to-many | Writes (WISBN, WAuthorID) | Pass |
| IS_IN | Many-to-many | Is_In (IISBN, ICategoryID) | Pass |
| Order_Item to Book | Not clearly drawn in the ERD | Order_Item.OISBN references Book | Pass in the schema, but the ERD needs a relationship drawn for it |

All relationships are represented. The two many-to-many relationships are correctly split into junction tables, and every one-to-many foreign key is on the "many" side.

#### 3. Key constraint validation

- **Primary keys:** every table has one. Book uses the natural key ISBN, Writes and Is_In use composite keys, and the remaining tables use surrogate integer IDs.
- **Foreign keys:** every foreign key references an existing table and a primary key of matching data type.
- **Referential paths:** there are no orphan tables, and no foreign key points to the wrong table.

#### 4. AI feedback and changes made

| # | Feedback | Change made |
|---|---|---|
| 1 | ISBN is typed INT, which cannot hold a 13-digit ISBN (the INT maximum is about 2.1 billion). ISBNs can also have leading zeros, and ISBN-10 can end in "X". | Changed ISBN to VARCHAR(13), and changed RISBN, OISBN, WISBN and IISBN to match. |
| 2 | OrderPrice is stored as a column, but the ERD shows it as a derived (dashed) attribute. | Removed OrderPrice from the Order table. It is computed as SUM(Quantity × UnitPrice) over the order's items. |
| 3 | The schema does not state which foreign keys are NOT NULL, so the ERD's participation constraints (1..1 vs 0..1) are not visible. | Marked BPublisherID, OCustomerID, OOrderID, RCustomerID, RISBN and OISBN as NOT NULL. OEmployeeID stays nullable (0..1). |
| 4 | BookID is an extra identifier in Book but has no uniqueness rule. | Declared BookID UNIQUE, as an alternate key. |
| 5 | Title is VARCHAR(30) and Publisher Name is VARCHAR(30), which will truncate many real values. | Increased Title to VARCHAR(200) and Publisher Name to VARCHAR(100). |
| 6 | The Order entry runs together with its Foreign Key lines. The notation "#" and "FK" is not defined, and the composite keys of Writes and Is_In are not stated. | Separated the lines, added a notation legend ("# = primary key, FK = foreign key"), and stated that Writes and Is_In have composite primary keys. |
| 7 | The assumptions contain a typo ("only once publisher") and do not cover minimum cardinalities (Order 1..N items, Book 1..N authors), the Rating range, or delete behavior. | Fixed the typo. Added assumptions on minimum cardinalities, Rating between 1 and 5, ON DELETE behavior, and UnitPrice storing the price at the time of sale. |
| 8 | The ERD does not clearly show how Order_Item connects to Book. | Documented the assumption that each order item refers to exactly one book. Recommended updating the ERD with a separate relationship (Order_Item 1..1, Book 0..N). |

The updated schema with all of these changes is in `Relational_Schema_Updated.md`.

#### 5. Conclusion

The schema covers all entities and all eight ERD relationships, and its primary and foreign keys are valid. The main problems were the ISBN data type, the stored derived attribute (OrderPrice), unstated NOT NULL constraints, and thin documentation of assumptions. After the changes above, the schema is consistent with the ERD.
