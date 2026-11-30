# Checkpoint 04 · Full query set and user manual

Historical record from checkpoint4submission.zip. The final deliverables use the current schema and database.

The fourth checkpoint submitted the populated database, SQL rebuild inputs, queries (a)–(n), captured results, AI validation, and the first manual. This record preserves the query and manual versions that the professor reviewed.

## Changes reflected in the final submission

- The [relational schema](../Schema/schema.md) documents current names, keys, and referential rules.
- The [ETL report](../Database/etl_report.md) records the added author ties, repeat purchase, cancelled order, spending-average boundary, additional staff, and wider date coverage.
- The [final query results](../Queries/query_results.md) reflect the cancellation rule and exact-cent spending comparison. The [query validation summary](../Queries/ai_validation_summary.md) includes the prompt, corrections, and a tested HAVING version of (f).
- The [final user manual](../UserManual/user_manual.md) uses tested data and keeps sales history intact. Its new prompt and verification are in [ai_prompts.txt](../UserManual/ai_prompts.txt).

## Original queries (a)–(n)

````text
-- All recorded orders count as purchases. Revenue for a coauthored book is
-- credited in full to each author. Customer averages include customers with
-- no orders at $0. Customer-specific questions use a stable sample email.

-- (a) Titles of Terry Pratchett books priced below $10.
SELECT DISTINCT b.Title FROM Book b JOIN Writes w ON w.WISBN=b.ISBN JOIN Author a ON a.AuthorID=w.WAuthorID WHERE a.FirstName='Terry' AND a.LastName='Pratchett' AND b.Price < 10 ORDER BY b.Title;

-- (b) Titles and purchase dates for Avery Reader.
SELECT b.Title, o.OrderDate FROM Customer c JOIN Orders o ON o.OCustomerID=c.CustomerID JOIN Order_Item i ON i.OOrderID=o.OrderID JOIN Book b ON b.ISBN=i.OISBN WHERE c.Email='avery.reader@example.com' ORDER BY o.OrderDate,b.Title;

-- (c) Titles and ISBNs with fewer than five copies.
SELECT Title, ISBN FROM Book WHERE StockQuantity < 5 ORDER BY Title, ISBN;

-- (d) Customers and titles for purchases of Terry Pratchett books.
SELECT DISTINCT c.CustomerID,c.FirstName,c.LastName,b.Title FROM Customer c JOIN Orders o ON o.OCustomerID=c.CustomerID JOIN Order_Item i ON i.OOrderID=o.OrderID JOIN Book b ON b.ISBN=i.OISBN JOIN Writes w ON w.WISBN=b.ISBN JOIN Author a ON a.AuthorID=w.WAuthorID WHERE a.FirstName='Terry' AND a.LastName='Pratchett' ORDER BY c.CustomerID,b.Title;

-- (e) Copies purchased by Avery Reader, including zero if no purchases.
SELECT c.CustomerID,c.FirstName,c.LastName,COALESCE(SUM(i.Quantity),0) AS TotalBooks FROM Customer c LEFT JOIN Orders o ON o.OCustomerID=c.CustomerID LEFT JOIN Order_Item i ON i.OOrderID=o.OrderID WHERE c.Email='avery.reader@example.com' GROUP BY c.CustomerID;

-- (f) All customers tied for the most copies purchased.
WITH totals AS (SELECT c.CustomerID,c.FirstName,c.LastName,COALESCE(SUM(i.Quantity),0) AS TotalBooks FROM Customer c LEFT JOIN Orders o ON o.OCustomerID=c.CustomerID LEFT JOIN Order_Item i ON i.OOrderID=o.OrderID GROUP BY c.CustomerID) SELECT * FROM totals WHERE TotalBooks=(SELECT MAX(TotalBooks) FROM totals) ORDER BY CustomerID;

-- (g) Total spending by every customer, including those with no orders.
SELECT c.CustomerID,c.FirstName,c.LastName,ROUND(COALESCE(SUM(i.Quantity*i.UnitPrice),0),2) AS TotalSpent FROM Customer c LEFT JOIN Orders o ON o.OCustomerID=c.CustomerID LEFT JOIN Order_Item i ON i.OOrderID=o.OrderID GROUP BY c.CustomerID ORDER BY c.CustomerID;

-- (h) Customers spending more than the average across all customers.
WITH totals AS (SELECT c.CustomerID,c.FirstName,c.LastName,ROUND(COALESCE(SUM(i.Quantity*i.UnitPrice),0),2) AS TotalSpent FROM Customer c LEFT JOIN Orders o ON o.OCustomerID=c.CustomerID LEFT JOIN Order_Item i ON i.OOrderID=o.OrderID GROUP BY c.CustomerID) SELECT * FROM totals WHERE TotalSpent>(SELECT AVG(TotalSpent) FROM totals) ORDER BY TotalSpent DESC,CustomerID;

-- (i) Titles and copies sold, including unsold books.
SELECT b.ISBN,b.Title,COALESCE(SUM(i.Quantity),0) AS CopiesSold FROM Book b LEFT JOIN Order_Item i ON i.OISBN=b.ISBN GROUP BY b.ISBN ORDER BY CopiesSold DESC,b.Title,b.ISBN;

-- (j) Titles and sales revenue, including unsold books.
SELECT b.ISBN,b.Title,ROUND(COALESCE(SUM(i.Quantity*i.UnitPrice),0),2) AS Revenue FROM Book b LEFT JOIN Order_Item i ON i.OISBN=b.ISBN GROUP BY b.ISBN ORDER BY Revenue DESC,b.Title,b.ISBN;

-- (k) All authors tied for the most copies sold.
WITH totals AS (SELECT a.AuthorID,a.FirstName,a.MiddleName,a.LastName,COALESCE(SUM(i.Quantity),0) AS CopiesSold FROM Author a LEFT JOIN Writes w ON w.WAuthorID=a.AuthorID LEFT JOIN Order_Item i ON i.OISBN=w.WISBN GROUP BY a.AuthorID) SELECT * FROM totals WHERE CopiesSold=(SELECT MAX(CopiesSold) FROM totals) ORDER BY AuthorID;

-- (l) All authors tied for greatest sales revenue.
WITH totals AS (SELECT a.AuthorID,a.FirstName,a.MiddleName,a.LastName,ROUND(COALESCE(SUM(i.Quantity*i.UnitPrice),0),2) AS Revenue FROM Author a LEFT JOIN Writes w ON w.WAuthorID=a.AuthorID LEFT JOIN Order_Item i ON i.OISBN=w.WISBN GROUP BY a.AuthorID) SELECT * FROM totals WHERE Revenue=(SELECT MAX(Revenue) FROM totals) ORDER BY AuthorID;

-- (m) Customers who purchased a book by any highest-revenue author.
WITH totals AS (SELECT w.WAuthorID,ROUND(SUM(i.Quantity*i.UnitPrice),2) AS Revenue FROM Writes w JOIN Order_Item i ON i.OISBN=w.WISBN GROUP BY w.WAuthorID), top_authors AS (SELECT WAuthorID FROM totals WHERE Revenue=(SELECT MAX(Revenue) FROM totals)) SELECT DISTINCT c.CustomerID,c.FirstName,c.LastName FROM Customer c JOIN Orders o ON o.OCustomerID=c.CustomerID JOIN Order_Item i ON i.OOrderID=o.OrderID JOIN Writes w ON w.WISBN=i.OISBN JOIN top_authors t ON t.WAuthorID=w.WAuthorID ORDER BY c.CustomerID;

-- (n) Authors of books purchased by the high-spenders identified in (h).
WITH totals AS (SELECT c.CustomerID,ROUND(COALESCE(SUM(i.Quantity*i.UnitPrice),0),2) AS TotalSpent FROM Customer c LEFT JOIN Orders o ON o.OCustomerID=c.CustomerID LEFT JOIN Order_Item i ON i.OOrderID=o.OrderID GROUP BY c.CustomerID), high_spenders AS (SELECT CustomerID FROM totals WHERE TotalSpent>(SELECT AVG(TotalSpent) FROM totals)) SELECT DISTINCT a.AuthorID,a.FirstName,a.MiddleName,a.LastName FROM high_spenders h JOIN Orders o ON o.OCustomerID=h.CustomerID JOIN Order_Item i ON i.OOrderID=o.OrderID JOIN Writes w ON w.WISBN=i.OISBN JOIN Author a ON a.AuthorID=w.WAuthorID ORDER BY a.LastName,a.FirstName,a.AuthorID;
````

## Original query results

### Checkpoint 04 query results

Generated from database.sqlite and queries.sql. Sample email for (b) and (e): avery.reader@example.com.

#### (a) Titles of Terry Pratchett books priced below $10.

| Title |
| --- |
| Going Postal |
| Guards! Guards! |
| Pyramids |
| Small Gods |
| Unseen Academicals |

5 row(s).

#### (b) Titles and purchase dates for Avery Reader.

| Title | OrderDate |
| --- | --- |
| A Field Guide to American Houses | 2026-10-01 |
| Going Postal | 2026-10-01 |
| Guards! Guards! | 2026-10-15 |

3 row(s).

#### (c) Titles and ISBNs with fewer than five copies.

| Title | ISBN |
| --- | --- |
| A Field Guide to American Houses | 0394739698 |
| Going Postal | 0060502935 |
| Guards! Guards! | 0061020648 |

3 row(s).

#### (d) Customers and titles for purchases of Terry Pratchett books.

| CustomerID | FirstName | LastName | Title |
| --- | --- | --- | --- |
| 1 | Avery | Reader | Going Postal |
| 1 | Avery | Reader | Guards! Guards! |
| 2 | Casey | Morgan | Pyramids |
| 3 | Blair | Reed | Going Postal |

4 row(s).

#### (e) Copies purchased by Avery Reader, including zero if no purchases.

| CustomerID | FirstName | LastName | TotalBooks |
| --- | --- | --- | --- |
| 1 | Avery | Reader | 5 |

1 row(s).

#### (f) All customers tied for the most copies purchased.

| CustomerID | FirstName | LastName | TotalBooks |
| --- | --- | --- | --- |
| 1 | Avery | Reader | 5 |
| 2 | Casey | Morgan | 5 |

2 row(s).

#### (g) Total spending by every customer, including those with no orders.

| CustomerID | FirstName | LastName | TotalSpent |
| --- | --- | --- | --- |
| 1 | Avery | Reader | 56.91 |
| 2 | Casey | Morgan | 113.87 |
| 3 | Blair | Reed | 47.94 |
| 4 | Dana | Lee | 0.0 |

4 row(s).

#### (h) Customers spending more than the average across all customers.

| CustomerID | FirstName | LastName | TotalSpent |
| --- | --- | --- | --- |
| 2 | Casey | Morgan | 113.87 |
| 1 | Avery | Reader | 56.91 |

2 row(s).

#### (i) Titles and copies sold, including unsold books.

| ISBN | Title | CopiesSold |
| --- | --- | --- |
| 0060502935 | Going Postal | 3 |
| 0061020656 | Pyramids | 3 |
| 1579550088 | A New Kind of Science | 2 |
| 0061020648 | Guards! Guards! | 2 |
| 0394739698 | A Field Guide to American Houses | 1 |
| 0471288217 | A Visual Dictionary of Architecture | 1 |
| 0446608955 | A Walk to Remember | 0 |
| 0072222743 | A+ Certification All-in-One Exam Guide | 0 |
| 0782140114 | Access 2002 Developer's Handbook Set | 0 |
| 0324107501 | Advanced Accounting | 0 |
| 0385494246 | Amsterdam | 0 |
| 0072315318 | Analysis for Financial Management | 0 |
| 0471286168 | Architecture: Form, Space, and Order | 0 |
| 038572179X | Atonement | 0 |
| 0060934417 | Bel Canto: A Novel | 0 |
| 0471391123 | Beyond Coso : Internal Control to Enhance Corporate Governance | 0 |
| 0399149848 | Birthright | 0 |
| 0385494327 | Black Dogs | 0 |
| 0345336895 | Broca's Brain: Reflections on the Romance of Science | 0 |
| 0471358983 | Building Construction Illustrated | 0 |
| 1561586196 | Building a Shed | 0 |
| 1586851357 | Cabins & Camps | 0 |
| 0425188361 | Cerulean Sins | 0 |
| 0399149392 | Chesapeake Blue | 0 |
| 1579902944 | Choosing & Using Hand Tools | 0 |
| 0321125169 | ColdFusion MX Web Application Construction Kit | 0 |
| 0517576600 | Color: Natural Palettes for Painted Rooms | 0 |
| 0865659982 | Composers' Houses | 0 |
| 067976867X | Consilience: The Unity of Knowledge | 0 |
| 0671004107 | Contact | 0 |
| 0743244249 | Cosmopolis: A Novel | 0 |
| 0375508325 | Cosmos | 0 |
| 0972263608 | Creating Documents with BusinessObjects 5.1 | 0 |
| 1558605525 | Data Mining: Practical Machine Learning Tools and Techniques with Java Implementations | 0 |
| 0743467523 | Dreamcatcher | 0 |
| 0262232197 | Econometric Analysis of Cross Section and Panel Data | 0 |
| 0385494149 | Enduring Love | 0 |
| 0373218192 | Engaging The Enemy | 0 |
| 0743457358 | Everything's Eventual: 14 Dark Tales | 0 |
| 0609610570 | Execution: The Discipline of Getting Things Done | 0 |
| 0072294337 | Financial Markets & Corporate Strategy | 0 |
| 0262024829 | Financial Modeling | 0 |
| 0130323519 | Financial Reporting and Analysis | 0 |
| 0805317554 | Fundamentals of Database Systems | 0 |
| 0596004478 | Google Hacks | 0 |
| 0375703764 | House of Leaves | 0 |
| 0072227710 | How To Do Everything with Your Tablet PC | 0 |
| 0393318486 | How the Mind Works | 0 |
| 0471363049 | Intermediate Accounting | 0 |
| 0324113641 | Introductory Econometrics: A Modern Approach | 0 |
| 0071414339 | Investing in Fixer-Uppers : A Complete Guide to Buying Low, Fixing Smart, Adding Value, and Selling (or Renting) High | 0 |
| 0312276702 | Jinn: A Novel | 0 |
| 1565924916 | Ldap System Administration | 0 |
| 0373272839 | Letters to Kelly | 0 |
| 0738206679 | Linked: The New Science of Networks | 0 |
| 0373218257 | Love By Design | 0 |
| 0316096199 | Lucky: A Memoir | 0 |
| 0385504470 | Lullaby: A Novel | 0 |
| 0735713170 | Mac OS X v. 10.2 Jaguar Killer Tips | 0 |
| 0446606812 | Message in a Bottle | 0 |
| 0735712123 | MySQL | 0 |
| 0262521415 | Numerical Techniques in Finance | 0 |
| 0782140661 | OCP: Oracle9i Certification Kit | 0 |
| 0684843285 | ON FOOD AND COOKING | 0 |
| 067463442X | On Human Nature | 0 |
| 0743455967 | On Writing | 0 |
| 0345376595 | Pale Blue Dot: A Vision of the Human Future in Space | 0 |
| 0060540753 | Patron Saint of Liars | 0 |
| 1558606432 | Persuasive Technology: Using Computers to Change What We Think and Do | 0 |
| 0735712379 | Photoshop 7 Down & Dirty Tricks | 0 |
| 1586851322 | Prefab | 0 |
| 1861004486 | Professional SQL Server 2000 Programming | 0 |
| 0130998516 | Real World FPGA Design with Verilog | 0 |
| 0072227885 | SQL Server 2000 for Experienced DBA's | 0 |
| 0061092177 | Small Gods | 0 |
| 0670031518 | The Blank Slate: The Modern Denial of Human Nature | 0 |
| 0060855925 | The Color of Magic | 0 |
| 1561584029 | The Complete Illustrated Guide to Furniture and Cabinet Construction | 0 |
| 0440237556 | The Dark Highlander | 0 |
| 0471200247 | The Data Warehouse Toolkit: The Complete Guide to Dimensional Modeling | 0 |
| 0345409469 | The Demon-Haunted World: Science As a Candle in the Dark | 0 |
| 0393319407 | The Diversity of Life | 0 |
| 0787960756 | The Five Dysfunctions of a Team: A Leadership Fable | 0 |
| 0679450785 | The Future of Life | 0 |
| 0312287941 | The Girl in the Red Coat: A Memoir | 0 |
| 0446527793 | The Guardian | 0 |
| 0201615762 | The Guru's Guide to Transact-SQL | 0 |
| 0312243022 | The Hours | 0 |
| 0316602051 | The Jester | 0 |
| 0060958332 | The Language Instinct: How the Mind Creates Language | 0 |
| 0316666343 | The Lovely Bones: A Novel | 0 |
| 0156006219 | The Magician's Assistant | 0 |
| 0679722955 | The Names | 0 |
| 156158648X | The New City Home: Smart Solutions for Metro Living | 0 |
| 0446676098 | The Notebook | 0 |
| 0735712360 | The Photoshop Book for Digital Photographers | 0 |
| 0312311354 | The Pianist | 0 |
| 1590520734 | The Rescuer: The O'Malley Series | 0 |
| 0743206061 | The Second Time Around | 0 |
| 0142001740 | The Secret Life of Bees | 0 |
| 0345452089 | The Vampire's Violin | 0 |
| 0743222008 | The Vanished Man: A Lincoln Rhyme Novel | 0 |
| 0066214750 | Twelve Times Blessed | 0 |
| 0684848155 | UNDERWORLD: A NOVEL | 0 |
| 0061161721 | Unseen Academicals | 0 |
| 0140077022 | White Noise | 0 |
| 1880418568 | Wolves of the Calla | 0 |
| 0060958405 | Words and Rules: The Ingredients of Language | 0 |

108 row(s).

#### (j) Titles and sales revenue, including unsold books.

| ISBN | Title | Revenue |
| --- | --- | --- |
| 1579550088 | A New Kind of Science | 89.9 |
| 0471288217 | A Visual Dictionary of Architecture | 39.95 |
| 0394739698 | A Field Guide to American Houses | 24.95 |
| 0060502935 | Going Postal | 23.97 |
| 0061020656 | Pyramids | 23.97 |
| 0061020648 | Guards! Guards! | 15.98 |
| 0446608955 | A Walk to Remember | 0.0 |
| 0072222743 | A+ Certification All-in-One Exam Guide | 0.0 |
| 0782140114 | Access 2002 Developer's Handbook Set | 0.0 |
| 0324107501 | Advanced Accounting | 0.0 |
| 0385494246 | Amsterdam | 0.0 |
| 0072315318 | Analysis for Financial Management | 0.0 |
| 0471286168 | Architecture: Form, Space, and Order | 0.0 |
| 038572179X | Atonement | 0.0 |
| 0060934417 | Bel Canto: A Novel | 0.0 |
| 0471391123 | Beyond Coso : Internal Control to Enhance Corporate Governance | 0.0 |
| 0399149848 | Birthright | 0.0 |
| 0385494327 | Black Dogs | 0.0 |
| 0345336895 | Broca's Brain: Reflections on the Romance of Science | 0.0 |
| 0471358983 | Building Construction Illustrated | 0.0 |
| 1561586196 | Building a Shed | 0.0 |
| 1586851357 | Cabins & Camps | 0.0 |
| 0425188361 | Cerulean Sins | 0.0 |
| 0399149392 | Chesapeake Blue | 0.0 |
| 1579902944 | Choosing & Using Hand Tools | 0.0 |
| 0321125169 | ColdFusion MX Web Application Construction Kit | 0.0 |
| 0517576600 | Color: Natural Palettes for Painted Rooms | 0.0 |
| 0865659982 | Composers' Houses | 0.0 |
| 067976867X | Consilience: The Unity of Knowledge | 0.0 |
| 0671004107 | Contact | 0.0 |
| 0743244249 | Cosmopolis: A Novel | 0.0 |
| 0375508325 | Cosmos | 0.0 |
| 0972263608 | Creating Documents with BusinessObjects 5.1 | 0.0 |
| 1558605525 | Data Mining: Practical Machine Learning Tools and Techniques with Java Implementations | 0.0 |
| 0743467523 | Dreamcatcher | 0.0 |
| 0262232197 | Econometric Analysis of Cross Section and Panel Data | 0.0 |
| 0385494149 | Enduring Love | 0.0 |
| 0373218192 | Engaging The Enemy | 0.0 |
| 0743457358 | Everything's Eventual: 14 Dark Tales | 0.0 |
| 0609610570 | Execution: The Discipline of Getting Things Done | 0.0 |
| 0072294337 | Financial Markets & Corporate Strategy | 0.0 |
| 0262024829 | Financial Modeling | 0.0 |
| 0130323519 | Financial Reporting and Analysis | 0.0 |
| 0805317554 | Fundamentals of Database Systems | 0.0 |
| 0596004478 | Google Hacks | 0.0 |
| 0375703764 | House of Leaves | 0.0 |
| 0072227710 | How To Do Everything with Your Tablet PC | 0.0 |
| 0393318486 | How the Mind Works | 0.0 |
| 0471363049 | Intermediate Accounting | 0.0 |
| 0324113641 | Introductory Econometrics: A Modern Approach | 0.0 |
| 0071414339 | Investing in Fixer-Uppers : A Complete Guide to Buying Low, Fixing Smart, Adding Value, and Selling (or Renting) High | 0.0 |
| 0312276702 | Jinn: A Novel | 0.0 |
| 1565924916 | Ldap System Administration | 0.0 |
| 0373272839 | Letters to Kelly | 0.0 |
| 0738206679 | Linked: The New Science of Networks | 0.0 |
| 0373218257 | Love By Design | 0.0 |
| 0316096199 | Lucky: A Memoir | 0.0 |
| 0385504470 | Lullaby: A Novel | 0.0 |
| 0735713170 | Mac OS X v. 10.2 Jaguar Killer Tips | 0.0 |
| 0446606812 | Message in a Bottle | 0.0 |
| 0735712123 | MySQL | 0.0 |
| 0262521415 | Numerical Techniques in Finance | 0.0 |
| 0782140661 | OCP: Oracle9i Certification Kit | 0.0 |
| 0684843285 | ON FOOD AND COOKING | 0.0 |
| 067463442X | On Human Nature | 0.0 |
| 0743455967 | On Writing | 0.0 |
| 0345376595 | Pale Blue Dot: A Vision of the Human Future in Space | 0.0 |
| 0060540753 | Patron Saint of Liars | 0.0 |
| 1558606432 | Persuasive Technology: Using Computers to Change What We Think and Do | 0.0 |
| 0735712379 | Photoshop 7 Down & Dirty Tricks | 0.0 |
| 1586851322 | Prefab | 0.0 |
| 1861004486 | Professional SQL Server 2000 Programming | 0.0 |
| 0130998516 | Real World FPGA Design with Verilog | 0.0 |
| 0072227885 | SQL Server 2000 for Experienced DBA's | 0.0 |
| 0061092177 | Small Gods | 0.0 |
| 0670031518 | The Blank Slate: The Modern Denial of Human Nature | 0.0 |
| 0060855925 | The Color of Magic | 0.0 |
| 1561584029 | The Complete Illustrated Guide to Furniture and Cabinet Construction | 0.0 |
| 0440237556 | The Dark Highlander | 0.0 |
| 0471200247 | The Data Warehouse Toolkit: The Complete Guide to Dimensional Modeling | 0.0 |
| 0345409469 | The Demon-Haunted World: Science As a Candle in the Dark | 0.0 |
| 0393319407 | The Diversity of Life | 0.0 |
| 0787960756 | The Five Dysfunctions of a Team: A Leadership Fable | 0.0 |
| 0679450785 | The Future of Life | 0.0 |
| 0312287941 | The Girl in the Red Coat: A Memoir | 0.0 |
| 0446527793 | The Guardian | 0.0 |
| 0201615762 | The Guru's Guide to Transact-SQL | 0.0 |
| 0312243022 | The Hours | 0.0 |
| 0316602051 | The Jester | 0.0 |
| 0060958332 | The Language Instinct: How the Mind Creates Language | 0.0 |
| 0316666343 | The Lovely Bones: A Novel | 0.0 |
| 0156006219 | The Magician's Assistant | 0.0 |
| 0679722955 | The Names | 0.0 |
| 156158648X | The New City Home: Smart Solutions for Metro Living | 0.0 |
| 0446676098 | The Notebook | 0.0 |
| 0735712360 | The Photoshop Book for Digital Photographers | 0.0 |
| 0312311354 | The Pianist | 0.0 |
| 1590520734 | The Rescuer: The O'Malley Series | 0.0 |
| 0743206061 | The Second Time Around | 0.0 |
| 0142001740 | The Secret Life of Bees | 0.0 |
| 0345452089 | The Vampire's Violin | 0.0 |
| 0743222008 | The Vanished Man: A Lincoln Rhyme Novel | 0.0 |
| 0066214750 | Twelve Times Blessed | 0.0 |
| 0684848155 | UNDERWORLD: A NOVEL | 0.0 |
| 0061161721 | Unseen Academicals | 0.0 |
| 0140077022 | White Noise | 0.0 |
| 1880418568 | Wolves of the Calla | 0.0 |
| 0060958405 | Words and Rules: The Ingredients of Language | 0.0 |

108 row(s).

#### (k) All authors tied for the most copies sold.

| AuthorID | FirstName | MiddleName | LastName | CopiesSold |
| --- | --- | --- | --- | --- |
| 101 | Terry |  | Pratchett | 8 |

1 row(s).

#### (l) All authors tied for greatest sales revenue.

| AuthorID | FirstName | MiddleName | LastName | Revenue |
| --- | --- | --- | --- | --- |
| 49 | Stephen |  | Wolfram | 89.9 |

1 row(s).

#### (m) Customers who purchased a book by any highest-revenue author.

| CustomerID | FirstName | LastName |
| --- | --- | --- |
| 2 | Casey | Morgan |

1 row(s).

#### (n) Authors of books purchased by the high-spenders identified in (h).

| AuthorID | FirstName | MiddleName | LastName |
| --- | --- | --- | --- |
| 54 | Lee |  | McAlester |
| 53 | Virginia |  | McAlester |
| 101 | Terry |  | Pratchett |
| 49 | Stephen |  | Wolfram |

4 row(s).

## Original AI query validation

### AI query validation summary

**AI tool:** OpenAI Codex  
**Validation scope:** Queries (a)–(n) in `queries.sql`, run against the submitted `database.sqlite` and compared with `query_results.md` and the Checkpoint 04 questions.

All 14 queries executed successfully. Their results matched independent calculations from the database, and the saved `query_results.md` matched a fresh execution. The checks below apply to the submitted sample data.

| Query | Feedback | Rows |
|---|---|---:|
| (a) | Returned the five Terry Pratchett titles priced below $10. | 5 |
| (b) | Returned Avery Reader's purchased titles and dates. | 3 |
| (c) | Returned books with stock below five, including the zero-stock example. | 3 |
| (d) | Returned the customers and Pratchett titles they purchased. | 4 |
| (e) | Avery Reader purchased five copies, summing item quantities. | 1 |
| (f) | Avery Reader and Casey Morgan tied for the most, at five copies each; both appeared. | 2 |
| (g) | Returned each customer's spending, including $0 for the customer with no orders. | 4 |
| (h) | Returned Casey and Avery, whose spending exceeds the $54.68 average across all four customers. | 2 |
| (i) | Returned book copy totals in descending order, including unsold books. | 108 |
| (j) | Returned book sales revenue in descending order, including unsold books. | 108 |
| (k) | Returned Terry Pratchett as the author with the most copies sold: eight. | 1 |
| (l) | Returned Stephen Wolfram as the highest-revenue author: $89.90. | 1 |
| (m) | Returned Casey Morgan, who purchased a book by the highest-revenue author. | 1 |
| (n) | Returned the four authors of books purchased by the high-spending customers from (h). | 4 |

A separate in-memory test verified that (f), (k), and (l) retain ties, and that (m) and (n) return the expected customers and authors in that test. Spending averages include customers with no purchases; all recorded orders count as purchases; and each coauthor receives full credit for a book's sales. For (i) and (j), unsold books are included with zero totals. The source CSV supplies the catalog; customer, order, employee, rating, and stock data are examples.

**Changes made after this validation:** None to the database, queries, or query results. The checks found no query changes necessary for the tested data and tie cases.

## Original user manual

````text
# Bits & Books Database – User Manual

**Version:** 1.0  
**Last Updated:** November 17, 2026  
**Database Engine:** SQLite  

---

## 1. Introduction

The Bits & Books database supports the daily operations of an online bookstore. It stores information about books, authors, publishers, customers, employees, orders, and ratings. The design uses primary keys, foreign keys, and check constraints to maintain data integrity and realistic relationships between entities.

This manual explains every table, its attributes, and how to safely add or remove records. The catalog originates in the supplied CSV; customers, orders, employees, ratings, and stock levels are demonstration data. Examples use illustrative IDs and ISBNs; check that referenced rows exist in your database.

---

## 2. Table Descriptions & Real-World Mappings

### 2.1 Publisher
**Real-world entity:** A publishing company that releases books (e.g., HarperCollins, Penguin Random House).

| Attribute     | Data Type      | Constraints                          | Description |
|---------------|----------------|--------------------------------------|-------------|
| PublisherID   | INTEGER        | PRIMARY KEY, AUTOINCREMENT           | Unique identifier for the publisher |
| Name          | VARCHAR(100)   | NOT NULL                             | Official name of the publishing company |

### 2.2 Book
**Real-world entity:** An individual book title available for sale in the store.

| Attribute        | Data Type      | Constraints                                      | Description |
|------------------|----------------|--------------------------------------------------|-------------|
| ISBN             | VARCHAR(13)    | PRIMARY KEY                                      | International Standard Book Number (unique identifier) |
| Title            | VARCHAR(200)   | NOT NULL                                         | Full title of the book |
| PublicationYear  | INTEGER        | —                                                | Year the book was published; the source does not supply a full date |
| StockQuantity    | INTEGER        | NOT NULL, DEFAULT 0, CHECK (≥ 0)                 | Number of physical copies currently in inventory |
| Price            | DECIMAL(10,2)  | NOT NULL, CHECK (≥ 0)                            | Current selling price |
| BPublisherID     | INTEGER        | NOT NULL, FOREIGN KEY → Publisher(PublisherID)   | Publisher that released this book |

**Foreign key behavior:**  
- `ON UPDATE CASCADE` – if a PublisherID changes, the book is updated automatically.  
- `ON DELETE RESTRICT` – a publisher cannot be deleted while books still reference it.

### 2.3 Author
**Real-world entity:** A person who writes books.

| Attribute  | Data Type     | Constraints                | Description |
|------------|---------------|----------------------------|-------------|
| AuthorID   | INTEGER       | PRIMARY KEY, AUTOINCREMENT | Unique identifier for the author |
| Bio        | TEXT          | —                          | Optional short biography |
| FirstName  | VARCHAR(30)   | NOT NULL                   | Author’s first name |
| MiddleName | VARCHAR(100)  | —                          | Author’s middle name or initials, when present |
| LastName   | VARCHAR(30)   | NOT NULL                   | Author’s last name |

### 2.4 Category
**Real-world entity:** A genre or subject classification used to organize books (e.g., Fantasy, Technical, Fiction).

| Attribute     | Data Type     | Constraints                | Description |
|---------------|---------------|----------------------------|-------------|
| CategoryID    | INTEGER       | PRIMARY KEY, AUTOINCREMENT | Unique identifier for the category |
| CategoryName  | VARCHAR(30)   | NOT NULL                   | Name of the category |
| Description   | TEXT          | —                          | Optional longer description of the category |

### 2.5 Customer
**Real-world entity:** A person who buys books from the store.

| Attribute   | Data Type     | Constraints                | Description |
|-------------|---------------|----------------------------|-------------|
| CustomerID  | INTEGER       | PRIMARY KEY, AUTOINCREMENT | Unique identifier for the customer |
| FirstName   | VARCHAR(30)   | NOT NULL                   | Customer’s first name |
| LastName    | VARCHAR(30)   | NOT NULL                   | Customer’s last name |
| Email       | VARCHAR(80)   | NOT NULL, UNIQUE           | Email address (must be unique) |
| Phone       | VARCHAR(20)   | —                          | Contact phone number |
| Street      | VARCHAR(80)   | —                          | Street address |
| City        | VARCHAR(50)   | —                          | City |
| State       | VARCHAR(30)   | —                          | State or province |
| ZIPCode     | VARCHAR(10)   | —                          | Postal / ZIP code |

### 2.6 Employee
**Real-world entity:** A staff member who works at the bookstore and may process orders.

| Attribute   | Data Type      | Constraints                                      | Description |
|-------------|----------------|--------------------------------------------------|-------------|
| EmployeeID  | INTEGER        | PRIMARY KEY, AUTOINCREMENT                       | Unique identifier for the employee |
| FirstName   | VARCHAR(30)    | NOT NULL                                         | Employee’s first name |
| LastName    | VARCHAR(30)    | NOT NULL                                         | Employee’s last name |
| Email       | VARCHAR(80)    | NOT NULL, UNIQUE                                 | Work email address |
| Phone       | VARCHAR(20)    | —                                                | Contact phone number |
| Position    | VARCHAR(50)    | —                                                | Job title (e.g., Cashier, Manager) |
| HourlyRate  | DECIMAL(8,2)   | CHECK (NULL or ≥ 0)                              | Pay rate per hour (optional) |

### 2.7 Orders
**Real-world entity:** A customer purchase transaction.

| Attribute      | Data Type     | Constraints                                                                 | Description |
|----------------|---------------|-----------------------------------------------------------------------------|-------------|
| OrderID        | INTEGER       | PRIMARY KEY, AUTOINCREMENT                                                  | Unique identifier for the order |
| OrderDate      | DATE          | NOT NULL                                                                    | Date the order was placed |
| PaymentMethod  | VARCHAR(30)   | NOT NULL, CHECK (IN ('Credit Card','Debit Card','Cash','Gift Card','PayPal')) | How the customer paid |
| OrderStatus    | VARCHAR(30)   | NOT NULL, CHECK (IN ('Pending','Processing','Shipped','Delivered','Cancelled')) | Current status of the order |
| OCustomerID    | INTEGER       | NOT NULL, FOREIGN KEY → Customer(CustomerID)                                | Customer who placed the order |
| OEmployeeID    | INTEGER       | FOREIGN KEY → Employee(EmployeeID)                                          | Employee who handled the order (optional) |

**Foreign key behavior:**  
- Customer: `ON DELETE RESTRICT` (cannot delete a customer who has orders).  
- Employee: `ON DELETE SET NULL` (if the employee is removed, the order keeps its history).

### 2.8 Order_Item
**Real-world entity:** A single line item inside an order (one book + quantity).

| Attribute    | Data Type      | Constraints                                      | Description |
|--------------|----------------|--------------------------------------------------|-------------|
| OrderItemID  | INTEGER        | PRIMARY KEY, AUTOINCREMENT                       | Unique identifier for the line item |
| Quantity     | INTEGER        | NOT NULL, CHECK (> 0)                            | Number of copies ordered |
| UnitPrice    | DECIMAL(10,2)  | NOT NULL, CHECK (≥ 0)                            | Price charged for one copy at the time of order |
| OOrderID     | INTEGER        | NOT NULL, FOREIGN KEY → Orders(OrderID)          | Parent order |
| OISBN        | VARCHAR(13)    | NOT NULL, FOREIGN KEY → Book(ISBN)               | Book that was ordered |

**Foreign key behavior:**  
- Deleting an Order automatically deletes its Order_Items (`ON DELETE CASCADE`).  
- A book cannot be deleted while it appears in any order (`ON DELETE RESTRICT`).

### 2.9 BookRating
**Real-world entity:** A customer’s star rating of a book.

| Attribute    | Data Type  | Constraints                                      | Description |
|--------------|------------|--------------------------------------------------|-------------|
| RatingID     | INTEGER    | PRIMARY KEY, AUTOINCREMENT                       | Unique identifier for the rating |
| Rating       | INTEGER    | NOT NULL, CHECK (BETWEEN 1 AND 5)                | Star rating (1–5) |
| RISBN        | VARCHAR(13)| NOT NULL, FOREIGN KEY → Book(ISBN)               | Book being rated |
| RCustomerID  | INTEGER    | NOT NULL, FOREIGN KEY → Customer(CustomerID)     | Customer who gave the rating |

The pair `(RCustomerID, RISBN)` is UNIQUE: each customer can rate each book once.

### 2.10 Writes (Junction Table)
**Real-world entity:** The many-to-many relationship between books and authors (a book can have multiple authors; an author can write many books).

| Attribute  | Data Type   | Constraints                                      | Description |
|------------|-------------|--------------------------------------------------|-------------|
| WISBN      | VARCHAR(13) | PRIMARY KEY (composite), FOREIGN KEY → Book      | Book ISBN |
| WAuthorID  | INTEGER     | PRIMARY KEY (composite), FOREIGN KEY → Author    | Author ID |

Both foreign keys use `ON DELETE CASCADE` so that removing a book or author cleans up the relationship automatically.

### 2.11 Is_In (Junction Table)
**Real-world entity:** The many-to-many relationship between books and categories.

| Attribute    | Data Type   | Constraints                                      | Description |
|--------------|-------------|--------------------------------------------------|-------------|
| IISBN        | VARCHAR(13) | PRIMARY KEY (composite), FOREIGN KEY → Book      | Book ISBN |
| ICategoryID  | INTEGER     | PRIMARY KEY (composite), FOREIGN KEY → Category  | Category ID |

---

## 3. Important Relationships

```
Publisher 1 ─── * Book
Author    * ─── * Book          (via Writes)
Category  * ─── * Book          (via Is_In)
Customer  1 ─── * Orders
Employee  1 ─── * Orders        (optional)
Orders    1 ─── * Order_Item
Book      1 ─── * Order_Item
Book      1 ─── * BookRating
Customer  1 ─── * BookRating
```

**Note on derived data:**  
The total price of an order is **not stored**. It is calculated when needed:

```sql
SELECT OOrderID, SUM(Quantity * UnitPrice) AS OrderPrice
FROM Order_Item
GROUP BY OOrderID;
```

---

## 4. Instructions for Adding Records

Always enable foreign-key enforcement before making changes:

```sql
PRAGMA foreign_keys = ON;
```

### 4.1 Adding a Publisher
```sql
INSERT INTO Publisher (Name)
VALUES ('HarperCollins');
```

### 4.2 Adding an Author
```sql
INSERT INTO Author (FirstName, LastName, Bio)
VALUES ('Terry', 'Pratchett', 'British author of the Discworld series.');
```

### 4.3 Adding a Book
```sql
INSERT INTO Book (ISBN, Title, PublicationYear, StockQuantity, Price, BPublisherID)
VALUES ('9780060853983', 'Going Postal', 2004, 12, 7.99, 1);
```

### 4.4 Linking an Author to a Book
```sql
INSERT INTO Writes (WISBN, WAuthorID)
VALUES ('9780060853983', 1);
```

### 4.5 Adding a Customer
```sql
INSERT INTO Customer (FirstName, LastName, Email, City, State)
VALUES ('Avery', 'Reader', 'avery.reader@example.com', 'Austin', 'TX');
```

### 4.6 Creating an Order and Order Items
```sql
-- 1. Create the order header
INSERT INTO Orders (OrderDate, PaymentMethod, OrderStatus, OCustomerID)
VALUES ('2026-10-15', 'Credit Card', 'Delivered', 1);

-- 2. Immediately capture the generated ID, e.g. SELECT last_insert_rowid();
-- 3. Use that saved order ID for every item (replace :order_id).
INSERT INTO Order_Item (Quantity, UnitPrice, OOrderID, OISBN)
VALUES (2, 7.99, :order_id, '9780060853983');
```

### 4.7 Adding a Rating
```sql
INSERT INTO BookRating (Rating, RISBN, RCustomerID)
VALUES (5, '9780060853983', 1);
```

---

## 5. Instructions for Removing Records

**Important warnings:**
- Foreign-key constraints will prevent deletion if dependent records exist.
- Use `ON DELETE CASCADE` relationships carefully — they will automatically remove related rows.
- Always back up the database before bulk deletes.

### 5.1 Safe deletion examples

```sql
-- Delete a rating (no other tables depend on it)
DELETE FROM BookRating WHERE RatingID = 5;

-- Delete an order (Order_Items are automatically removed because of CASCADE)
DELETE FROM Orders WHERE OrderID = 12;

-- Delete a book that has no order history or ratings
DELETE FROM Book WHERE ISBN = '9780000000000';
```

### 5.2 Deletions that will be blocked

```sql
-- This will FAIL if the book appears in any Order_Item or BookRating
DELETE FROM Book WHERE ISBN = '9780060853983';

-- This will FAIL if the customer has any orders
DELETE FROM Customer WHERE CustomerID = 1;
```

### 5.3 Recommended approach for complex deletions

1. First remove dependent records (Order_Items, BookRatings, Writes, Is_In).
2. Then delete the parent record.
3. Or use a transaction so you can roll back if something goes wrong:

```sql
BEGIN TRANSACTION;
-- delete dependent rows first
DELETE FROM Order_Item WHERE OISBN = '9780060853983';
DELETE FROM BookRating WHERE RISBN = '9780060853983';
DELETE FROM Writes WHERE WISBN = '9780060853983';
DELETE FROM Is_In WHERE IISBN = '9780060853983';
-- finally delete the book
DELETE FROM Book WHERE ISBN = '9780060853983';
COMMIT;
```

---

## 6. Quick Reference – Common Maintenance Tasks

| Task                        | Recommended Approach                                      |
|-----------------------------|-----------------------------------------------------------|
| Reduce stock after a sale   | `UPDATE Book SET StockQuantity = StockQuantity - ? WHERE ISBN = ?` |
| Change book price           | `UPDATE Book SET Price = ? WHERE ISBN = ?`                   |
| Cancel an order             | `UPDATE Orders SET OrderStatus = 'Cancelled' WHERE OrderID = ?` |
| Find low-stock books        | `SELECT Title, StockQuantity FROM Book WHERE StockQuantity < 5` |

---

**End of User Manual**
````

## Original manual AI prompt

````text
# AI Prompt Used to Generate the User Manual

**Tool used:** Grok (xAI)

**Date:** November 15, 2026

---

## Primary Prompt

```
You are a technical writer creating a professional user manual for a bookstore database system called "Bits & Books".

Generate a clear, well-structured user manual based on the following SQLite schema. The manual must include:

1. An introduction explaining the purpose of the database.
2. For every table:
   - A real-world description (what business entity it represents)
   - A complete list of every attribute with:
     - Data type
     - Constraints (PRIMARY KEY, FOREIGN KEY, NOT NULL, UNIQUE, CHECK, DEFAULT, etc.)
     - A short plain-English explanation of what the attribute stores
3. Clear instructions for:
   - Adding new records (with example INSERT statements)
   - Removing records (with example DELETE statements and important warnings about foreign key constraints)
4. A short section on important relationships between tables.
5. A note about derived data (OrderPrice is calculated, not stored).

Use professional but accessible language suitable for a developer or database administrator. Format the manual in clean Markdown.

Here is the complete schema:

PRAGMA foreign_keys = ON;

CREATE TABLE Publisher (
    PublisherID INTEGER PRIMARY KEY AUTOINCREMENT,
    Name VARCHAR(100) NOT NULL
);

CREATE TABLE Book (
    ISBN VARCHAR(13) PRIMARY KEY,
    BookID INTEGER UNIQUE,
    Title VARCHAR(200) NOT NULL,
    PublicationDate DATE,
    StockQuantity INTEGER NOT NULL DEFAULT 0 CHECK (StockQuantity >= 0),
    Price DECIMAL(10,2) NOT NULL CHECK (Price >= 0),
    BPublisherID INTEGER NOT NULL,
    FOREIGN KEY (BPublisherID) REFERENCES Publisher(PublisherID)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE Author (
    AuthorID INTEGER PRIMARY KEY AUTOINCREMENT,
    Bio TEXT,
    FirstName VARCHAR(30) NOT NULL,
    LastName VARCHAR(30) NOT NULL
);

CREATE TABLE Category (
    CategoryID INTEGER PRIMARY KEY AUTOINCREMENT,
    CategoryName VARCHAR(30) NOT NULL,
    Description TEXT
);

CREATE TABLE Customer (
    CustomerID INTEGER PRIMARY KEY AUTOINCREMENT,
    FirstName VARCHAR(30) NOT NULL,
    LastName VARCHAR(30) NOT NULL,
    Email VARCHAR(80) NOT NULL UNIQUE,
    Phone VARCHAR(20),
    Street VARCHAR(80),
    City VARCHAR(50),
    State VARCHAR(30),
    ZIPCode VARCHAR(10)
);

CREATE TABLE Employee (
    EmployeeID INTEGER PRIMARY KEY AUTOINCREMENT,
    FirstName VARCHAR(30) NOT NULL,
    LastName VARCHAR(30) NOT NULL,
    Email VARCHAR(80) NOT NULL UNIQUE,
    Phone VARCHAR(20),
    Position VARCHAR(50),
    HourlyRate DECIMAL(8,2) CHECK (HourlyRate IS NULL OR HourlyRate >= 0)
);

CREATE TABLE Orders (
    OrderID INTEGER PRIMARY KEY AUTOINCREMENT,
    OrderDate DATE NOT NULL,
    PaymentMethod VARCHAR(30) NOT NULL
        CHECK (PaymentMethod IN ('Credit Card', 'Debit Card', 'Cash', 'Gift Card', 'PayPal')),
    OrderStatus VARCHAR(30) NOT NULL
        CHECK (OrderStatus IN ('Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled')),
    OCustomerID INTEGER NOT NULL,
    OEmployeeID INTEGER,
    FOREIGN KEY (OCustomerID) REFERENCES Customer(CustomerID)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (OEmployeeID) REFERENCES Employee(EmployeeID)
        ON UPDATE CASCADE ON DELETE SET NULL
);

CREATE TABLE Order_Item (
    OrderItemID INTEGER PRIMARY KEY AUTOINCREMENT,
    Quantity INTEGER NOT NULL CHECK (Quantity > 0),
    UnitPrice DECIMAL(10,2) NOT NULL CHECK (UnitPrice >= 0),
    OOrderID INTEGER NOT NULL,
    OISBN VARCHAR(13) NOT NULL,
    FOREIGN KEY (OOrderID) REFERENCES Orders(OrderID)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (OISBN) REFERENCES Book(ISBN)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE BookRating (
    RatingID INTEGER PRIMARY KEY AUTOINCREMENT,
    Rating INTEGER NOT NULL CHECK (Rating BETWEEN 1 AND 5),
    RISBN VARCHAR(13) NOT NULL,
    RCustomerID INTEGER NOT NULL,
    FOREIGN KEY (RISBN) REFERENCES Book(ISBN)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (RCustomerID) REFERENCES Customer(CustomerID)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE Writes (
    WISBN VARCHAR(13) NOT NULL,
    WAuthorID INTEGER NOT NULL,
    PRIMARY KEY (WISBN, WAuthorID),
    FOREIGN KEY (WISBN) REFERENCES Book(ISBN)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (WAuthorID) REFERENCES Author(AuthorID)
        ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE Is_In (
    IISBN VARCHAR(13) NOT NULL,
    ICategoryID INTEGER NOT NULL,
    PRIMARY KEY (IISBN, ICategoryID),
    FOREIGN KEY (IISBN) REFERENCES Book(ISBN)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (ICategoryID) REFERENCES Category(CategoryID)
        ON UPDATE CASCADE ON DELETE CASCADE
);
```

---

## Follow-up Prompt (used for minor polishing)

```
Please refine the user manual you just generated. Make sure:
- Every table has a clear real-world mapping
- Attribute explanations are concise but complete
- Adding and removing instructions include important foreign-key warnings
- The tone remains professional and suitable for a final project submission
```
````

## Professor feedback on Checkpoint 04

### Group 10 Checkpoint 04 Feedback

#### Summary

This is a strong, complete submission. All eight deliverables are present, the database rebuilds exactly from `schema.sql` and `data.sql`, and all 108 books match the course CSV on title, price, year, publisher, authors, and categories. All 14 queries run, the output matches `query_results.md` line for line, and every result is correct for your data. You fixed all five data and query problems from Checkpoint 03, including the author split, the `MiddleName` column, the lost category, and query (f). The main gaps are a relational schema document that was not updated, thin sample data that does not test ties in (k) and (l), AI prompts that do not match the manual you submitted, and user manual examples that do not fit your real data.

#### What Is Working Well

- **The CSV load is fully correct.** A script checked every CSV book against the database and found 0 mismatches. `Author` has 101 rows, `Writes` 141, `Publisher` 61, `Category` 9, and `Is_In` 109.
- **Author names are split into three parts.** `Author` now has `FirstName`, `MiddleName`, and `LastName`. 28 authors have a middle name, such as `Ian` `H.` `Witten` and `Francis` `D. K.` `Ching`.
- **The two-author cell is fixed.** `Simon Benninga` (AuthorID 66) and `Benjamin Czaczkes` (AuthorID 67) are separate authors, both linked to `0262024829`.
- **Data types are right.** All 108 ISBNs are text, with 95 leading zeros and 4 trailing `X` values intact. Every `Price` is a number with no `$`. `Albert-László Barabási` keeps the accents.
- **The database rebuilds cleanly.** Running `schema.sql` and `data.sql` with foreign keys on gives the same 11 tables, the same row counts, and the same rows as `database.sqlite`. `PRAGMA integrity_check` returns `ok`, and `PRAGMA foreign_key_check` returns no rows.
- **Every query is correct for your data.** All 14 run without errors. The reported results match a fresh run exactly.
- **Queries use equality, not `LIKE`.** (a) and (d) match `FirstName` and `LastName`. (b) and (e) match one customer by `Email`, which is unique.
- **Quantities are added, not rows counted.** (e), (f), (i), and (k) use `SUM` of `Quantity`. (g), (h), (j), and (l) use `Quantity * UnitPrice`.
- **The sample data has useful test cases.** Avery Reader and Casey Morgan tie at 5 books, so (f) proves it keeps ties. Dana Lee has no orders. Going Postal has 0 copies in stock. A co-authored book, `A Field Guide to American Houses`, was sold.
- **Your assumptions are written down.** The comment at the top of `queries.sql` says all orders count as purchases, each co-author gets full revenue credit, and the average includes customers with $0.
- **`schema.sql` now has a short comment above each table**, and `BookRating` now has `UNIQUE (RCustomerID, RISBN)`.

#### Top Priorities Before the Final Submission

1. **Update the relational schema document to match `schema.sql`.** The latest `relational_schema.md` (Checkpoint 03) is unchanged since Checkpoint 02. It still lists `BookID` and `PublicationDate`, has no `MiddleName`, and has no `UNIQUE` rule on `BookRating`. It also still says a customer may rate a book more than once. Include an updated copy in the final package and fix the `#FK` notation noted in earlier feedback.
2. **Add sample data that tests ties in (k) and (l) and more edge cases.** Only one author wins in (k) and in (l), so those results cannot prove the tie logic works. Add sales so two authors tie on copies sold and two tie on revenue. Also add a customer who buys the same book in two different orders, and a `Cancelled` order so you can decide how it should count.
3. **Record the exact AI prompts for query validation and the manual you submitted.** `ai_validation_summary.md` names OpenAI Codex but shows no prompts. The prompt in `ai_prompt.md` contains the old Checkpoint 03 schema, with `BookID`, `PublicationDate`, and no `MiddleName`. The manual describes the new schema, so some prompt or hand edit is missing from the record.
4. **Fix the user manual examples so they work on your database.** Section 4.5 inserts `avery.reader@example.com`, which fails with `UNIQUE constraint failed: Customer.Email`. Sections 4.3 and 4.4 use a 13-digit ISBN `9780060853983` for Going Postal, which already exists as `0060502935`, with `BPublisherID` 1 (`Sybex`, not `Harper`) and `WAuthorID` 1 (`Chip Dawes`, not Terry Pratchett). Use example values that are new, valid, and consistent with your data.
5. **Be ready to explain the `WITH` clauses in (f), (h), and (k)–(n), or write them with plain subqueries.** They are correct. The course covers subqueries in `HAVING` and `WHERE`, so make sure each team member can write the same logic that way. For example, (f) can compare each customer's grouped total with a subquery that finds `MAX` of the grouped totals.

#### Detailed Feedback

##### Submission Files and Formats

- **Present:** `database.sqlite`, `schema.sql`, `data.sql`, `queries.sql`, `query_results.md`, `ai_validation_summary.md`, `user_manual.md`, and `ai_prompt.md`. Every required deliverable is there with the expected name.
- **Folder layout:** the files sit directly in the submission folder, not inside a `Checkpoint_04/` folder as the deliverables list shows. Use the folder layout from the project description for the final ZIP, with a `README.txt`.
- **Clutter:** none. There are no `__MACOSX`, `.DS_Store`, or `desktop.ini` files, and no file names with spaces or `(1)`.
- **Missing context:** `data.sql` line 2 says the catalog comes from `source_catalog.csv`. No file with that name is in the package, and no ETL script or report is included. An ETL report is not required this time, but the final package needs `etl_report.md`.
- **Formats:** all files are Markdown, SQL, or SQLite, which follow the AI-readable rule.
- **Files that could not be parsed:** All submitted files could be parsed.

##### Checkpoint 03 Feedback Follow-Up

- **Priority 1, split multi-author cells: fixed.** `Simon Benninga` and `Benjamin Czaczkes` are separate rows, and `Writes` has 141 rows.
- **Priority 2, add `MiddleName`: fixed.** The column exists, and 28 authors have a middle name stored. The CSV check found no author name mismatches.
- **Priority 3, fix query (f): fixed.** (f) now returns only Avery Reader and Casey Morgan, tied at 5. Blair Reed (2) and Dana Lee (0) are left out.
- **Priority 4, both categories for `0743206061`: fixed.** It is linked to both `Accounting & Finance` and `Literature & Fiction`. `Is_In` has 109 rows.
- **Priority 5, submit `data.sql`: fixed.** It rebuilds the database exactly.
- **Priority 6, exact AI prompts and CSV validation: partly fixed.** `ai_prompt.md` gives the manual prompts, but they do not match the manual you submitted. No prompts are shown for the query validation, and the AI summary does not say it checked the data against the CSV.
- **Other Checkpoint 03 notes:** `BookID` was removed and `PublicationDate` became `PublicationYear`, which fixes the invented dates. The customer names are now distinct. `Publisher.Name` and `Category.CategoryName` still have no `UNIQUE` rule.

##### Core Entities and Table Design

- All core entities are present: `Book`, `Author`, `Writes`, `Customer`, `Orders` with `Order_Item`, and `Publisher`. `Category` with `Is_In`, `Employee`, and `BookRating` are good extras.
- **Author:** split into `FirstName`, `MiddleName`, and `LastName`. Middle names that are absent are stored as `NULL`, not as empty strings, which is correct.
- **Stock:** `Book.StockQuantity` is `NOT NULL DEFAULT 0` with `CHECK (StockQuantity >= 0)`. There is one store, so no adding up across stores is needed.
- **Keys and rules:** every table has a primary key. `Writes` and `Is_In` have composite keys. Foreign keys have sensible rules: `ON DELETE RESTRICT` for publishers, customers, and books with sales, and `ON DELETE CASCADE` from `Orders` to `Order_Item`. A test delete of customer 1 and of book `0060502935` was correctly blocked.
- **Small gaps:**
  - `Publisher.Name` and `Category.CategoryName` are not `UNIQUE`. The database would accept a second `Harper`.
  - `Order_Item` has no `UNIQUE (OOrderID, OISBN)`, so the same book could appear twice on one order. Consider whether one line per book per order is what you want.
  - `ISBN` is `VARCHAR(13)` but all your ISBNs have 10 characters. That is fine, but say in the manual which ISBN form you store.

##### Alignment With Your Relational Schema

`schema.sql` and `database.sqlite` match each other exactly. The gaps are between them and `relational_schema.md`, which was last changed in Checkpoint 02.

| Item | `relational_schema.md` (Checkpoint 03) | `schema.sql` and database (Checkpoint 04) |
|---|---|---|
| `Book.BookID` | Present, `INT UNIQUE` | Removed |
| Book publication column | `PublicationDate DATE` | `PublicationYear INTEGER` |
| `Author.MiddleName` | Missing | `VARCHAR(100)` |
| `BookRating` customer and book pair | "may rate the same book more than once" | `UNIQUE (RCustomerID, RISBN)` |
| Foreign key notation | `#FK`, which reads as part of the primary key | Plain foreign keys |
| Order table name | `Order` | `Orders` |

The changes in the database are all improvements. Update the document so a reader sees the same design in both places.

##### ETL Accuracy and Sample Data

- **Books: correct.** 108 books. The repeated ISBN `0743206061` is stored once with both categories.
- **Every CSV value matches.** A Python check of title, price, year, publisher, authors, and categories for all 108 ISBNs found 0 differences. Titles and publishers have no leading or trailing spaces, and there are 61 distinct publisher names.
- **Pratchett:** all 6 books are linked to AuthorID 101. Five are priced at 7.99 and `The Color of Magic` at 13.99.
- **Prices:** 30 whole-dollar prices are stored as SQLite integers, such as `50`, and 78 as reals. Both are numeric, so comparisons and sums work.
- **Sample data is correct but thin.** There are 4 customers, 4 orders, 7 order lines, 1 employee, and 2 ratings. All orders are in October 2026 and all are handled by employee 1. `Street` and `ZIPCode` are `NULL` for every customer.
- **Good test cases already present:**
  - A tie for most books: Avery and Casey at 5 each.
  - A customer with no orders: Dana Lee.
  - Quantity above 1 on 4 of 7 lines.
  - Stock values of 0 (`0060502935`), 2 (`0061020648`), and 4 (`0394739698`) below the limit of 5, while the other 105 books have 12.
  - Three customers bought Pratchett books.
  - A two-author book was sold, so the co-author credit in (k), (l), and (n) is exercised.
- **Missing test cases:**
  - No tie for the top author in (k) or (l).
  - No customer buys the same book in two orders. That case tests whether (b) shows both dates and whether (d) needs `DISTINCT`.
  - No `Cancelled` order. Your comment says all orders count as purchases. Decide whether a cancelled order should count and add one to show it.
  - No customer whose total equals the average exactly, so the `>` boundary in (h) is untested.
- **Referential integrity: clean.** Every order has at least one line, and every line points to a real book and order.

##### Queries (a)–(n)

Every query runs, matches `query_results.md` line for line, and gives the right answer for your data. The checks below were done with separate hand calculations.

- **(a) Pratchett under $10.** Returns 5 titles. Correct, since `The Color of Magic` at 13.99 is left out. Equality on first and last name is the right approach.
- **(b) Titles and dates for one customer.** Returns 3 rows for Avery. Correct: order 1 on 2026-10-01 had Going Postal and A Field Guide to American Houses, and order 2 on 2026-10-15 had Guards! Guards!.
- **(c) Fewer than 5 in stock.** Returns the 3 books with stock 0, 2, and 4. Correct. Including the 0-stock book is good.
- **(d) Pratchett buyers and titles.** Returns 4 rows for Avery, Casey, and Blair. Correct. Including `CustomerID` keeps two customers with the same name apart.
- **(e) Total books for one customer.** Returns 5 for Avery. Correct: 2 + 1 + 2 copies across 3 lines. Counting rows would wrongly give 3.
- **(f) Most books.** Returns Avery and Casey tied at 5. Correct, and the tie in your data proves it. See priority 5 about writing this without `WITH`.
- **(g) Spending per customer.** Returns 56.91, 113.87, 47.94, and 0.0. Correct. Dana shows $0 because of the `LEFT JOIN` and `COALESCE`.
- **(h) Above-average spenders.** Returns Casey and Avery. Correct for your stated rule. The average is taken over per-customer totals, which is right, and it includes Dana at $0, giving 54.68. If only customers with orders counted, the average would be 72.91 and only Casey would qualify. Your comment in `queries.sql` explains this choice, which is good. One small point: each total is rounded before the average is taken. Round only the final display value so rounding never changes who qualifies.
- **(i) Copies sold.** Returns 108 rows, highest first, with Going Postal and Pyramids tied at 3. Correct.
- **(j) Revenue.** Returns 108 rows, highest first, with A New Kind of Science at 89.90. Correct.
- **(k) Most popular author.** Returns Terry Pratchett with 8 copies (3 + 3 + 2). Correct. The query compares each total with the maximum, so it would keep ties, but your data has no tie to prove it.
- **(l) Most profitable author.** Returns Stephen Wolfram with 89.90. Correct. Pratchett is second at 63.92. Same note on ties as (k). Co-authors each get full credit for a book's revenue, as your header comment says. Mention this rule in `query_results.md` too.
- **(m) Buyers of the top author.** Returns Casey Morgan. Correct. The top author is found inside the query, not typed in by name or ID, which is what the question needs.
- **(n) Authors bought by high spenders.** Returns 4 distinct authors: Lee and Virginia McAlester, Terry Pratchett, and Stephen Wolfram. Correct. The high-spender rule from (h) is repeated inside the query, not copied in as customer IDs, and `DISTINCT` removes repeats.

##### Query Optimization

- **No wildcards.** No query uses `LIKE`. Author and customer filters use equality on split name columns or a unique email.
- **No hard-coded results.** (m) and (n) work out the top authors and high spenders inside the query.
- **Correct joins.** `LEFT JOIN` is used only where rows with no sales must stay, as in (e), (f), (g), (h), (i), (j), (k), and (l). (m) and (n) use inner joins, since they need actual purchases.
- **`WITH` clauses.** Six queries use `WITH`. They are correct, but the course builds these answers from subqueries in `HAVING` or `WHERE`. For (f), (k), and (l), group, then keep only groups whose total equals a subquery that finds the `MAX` of the same grouped totals. For (h) and (n), compare with a subquery that takes `AVG` of the per-customer totals.

##### AI Validation and Prompting

- **Good:**
  - The tool is named: OpenAI Codex for validation and Grok for the manual.
  - The summary gives row counts and key values for each query, such as the 54.68 average for (h).
  - It states your assumptions about co-author credit and $0 customers.
  - Every claim in the table matches what the queries return.
- **Missing:**
  - The prompts used for validation. A reader cannot tell what the AI was asked to check.
  - The "separate in-memory test" for ties is described but not shown. Since your submitted data has no author tie, include that test data or its results so the claim can be checked.
- **Prompt and manual do not match.** The schema pasted into `ai_prompt.md` is the Checkpoint 03 version. It has `BookID`, `PublicationDate`, no `MiddleName`, and no `UNIQUE` on `BookRating`. The submitted manual describes the new schema, so record the later prompt or say what you changed by hand.
- **What the AI missed:**
  - The user manual examples that fail or do not match your data (see User Manual below).
  - The out-of-date `relational_schema.md`.
  - That the sample data does not test ties in (k) and (l).

Example prompts you could use:

> I am attaching `schema.sql`, `data.sql`, `queries.sql`, and `query_results.md`. Without running our queries, use the rows in `data.sql` to work out by hand the correct answer to each of questions (a) to (n), which I will paste below. Show your arithmetic for (e) through (l). Then compare your answers with `query_results.md` and list every difference.

> Using our `schema.sql` and `data.sql`, list every edge case that questions (f), (h), (k), (l), (m), and (n) should handle, such as ties for the top total, a customer exactly at the average, a cancelled order, or the same book bought twice. For each one, say whether our current sample data contains that case. Suggest new rows for any case that is missing, but do not change our queries.

> Here is our `user_manual.md` and our `database.sqlite`. Run every SQL example in the manual against a copy of the database with foreign keys on. Report which examples fail, which ones insert data that conflicts with existing rows, and which ones use IDs or ISBNs that point to the wrong publisher or author.

> Compare our `relational_schema.md` with `schema.sql` table by table and column by column. List every table, column, type, key, or constraint that appears in one and not the other.

##### User Manual

- **Coverage is good.** Every one of the 11 tables has a real-world description and a table of attributes with type, constraints, and meaning. There are sections on relationships, adding records, removing records, and common tasks.
- **It matches the real schema.** Spot checks of `Book`, `Author`, `Orders`, `Order_Item`, and `BookRating` found the same column names, types, `CHECK` rules, defaults, and `ON DELETE` rules as `schema.sql`. The `UNIQUE (RCustomerID, RISBN)` rule is described correctly.
- **Examples that do not work on your data:**
  - Section 4.5 inserts Avery Reader with `avery.reader@example.com`. That email already exists, so the insert fails with `UNIQUE constraint failed: Customer.Email`. It also places her in Austin, TX, while your data has Columbus, OH.
  - Section 4.3 adds Going Postal again with ISBN `9780060853983`, while it already exists as `0060502935`. It uses `BPublisherID` 1, which is `Sybex`.
  - Section 4.4 links that book to `WAuthorID` 1, which is `Chip Dawes`. Terry Pratchett is AuthorID 101.
  - Section 4.2 inserts Terry Pratchett as a new author. He already exists, and nothing in the schema stops a duplicate. The example also leaves out `MiddleName`, so show how to insert an author who has one.
- **Removal advice needs a warning.** Section 5.3 shows deleting a book's `Order_Item` rows so the book can be removed. That erases sales history and changes the results of (g) through (n). Say when that is acceptable, or suggest keeping the book and setting `StockQuantity` to 0 instead.
- **Small additions:**
  - Say that `ISBN` is stored as text so leading zeros and `X` are kept, and that your catalog uses 10-character ISBNs.
  - Section 4 already shows `PRAGMA foreign_keys = ON`. Add that it must be run in every new connection, since SQLite turns it off by default, and repeat it before the delete examples in section 5.
