-- Bits & Books final queries (a)-(n)
-- Run against Database/database.sqlite. Each statement can run on its own.
-- Sales include all recorded orders except those marked Cancelled.
-- Co-authors each receive full credit for a book's copies and revenue.
-- Spending averages include every customer, with zero for customers without sales.
-- Quantities count copies. Revenue uses the sale-time UnitPrice in integer cents.
-- The sample customer for (b) and (e) is Avery Reader, selected by unique email.

-- (a) Titles of Terry Pratchett books priced below $10.
SELECT DISTINCT b.Title
FROM Book AS b
JOIN Writes AS w ON w.WISBN = b.ISBN
JOIN Author AS a ON a.AuthorID = w.WAuthorID
WHERE a.FirstName = 'Terry' AND a.LastName = 'Pratchett'
  AND b.Price < 10
ORDER BY b.Title;

-- (b) Titles and purchase dates for Avery Reader.
-- Keep separate purchase events when the same book was bought on different orders.
SELECT b.Title, o.OrderDate
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
JOIN Book AS b ON b.ISBN = i.OISBN
WHERE c.Email = 'avery.reader@example.com'
  AND o.OrderStatus <> 'Cancelled'
ORDER BY o.OrderDate, b.Title, o.OrderID, b.ISBN;

-- (c) Titles and ISBNs with fewer than five copies in stock.
SELECT Title, ISBN
FROM Book
WHERE StockQuantity < 5
ORDER BY Title, ISBN;

-- (d) Customers and titles for purchases of Terry Pratchett books.
-- Collapse repeat purchases to one row per customer and title.
SELECT DISTINCT c.CustomerID, c.FirstName, c.LastName, b.Title
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
JOIN Book AS b ON b.ISBN = i.OISBN
JOIN Writes AS w ON w.WISBN = b.ISBN
JOIN Author AS a ON a.AuthorID = w.WAuthorID
WHERE a.FirstName = 'Terry' AND a.LastName = 'Pratchett'
  AND o.OrderStatus <> 'Cancelled'
ORDER BY c.CustomerID, b.Title;

-- (e) Copies purchased by Avery Reader.
-- Filter orders in the left join so the customer still appears at zero.
SELECT c.CustomerID, c.FirstName, c.LastName,
       COALESCE(SUM(i.Quantity), 0) AS TotalBooks
FROM Customer AS c
LEFT JOIN Orders AS o ON o.OCustomerID = c.CustomerID
    AND o.OrderStatus <> 'Cancelled'
LEFT JOIN Order_Item AS i ON i.OOrderID = o.OrderID
WHERE c.Email = 'avery.reader@example.com'
GROUP BY c.CustomerID, c.FirstName, c.LastName;

-- (f) All customers tied for the most copies purchased.
-- Sum once per customer who made a purchase, then keep every maximum.
WITH CustomerCopies AS (
    SELECT o.OCustomerID AS CustomerID, SUM(i.Quantity) AS TotalBooks
    FROM Orders AS o
    JOIN Order_Item AS i ON i.OOrderID = o.OrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY o.OCustomerID
)
SELECT c.CustomerID, c.FirstName, c.LastName, s.TotalBooks
FROM CustomerCopies AS s
JOIN Customer AS c ON c.CustomerID = s.CustomerID
WHERE s.TotalBooks = (SELECT MAX(TotalBooks) FROM CustomerCopies)
ORDER BY c.CustomerID;

-- (g) Total spending by every customer.
-- Convert each sale price to cents, sum quantity times price, and display dollars.
SELECT c.CustomerID, c.FirstName, c.LastName,
       COALESCE(SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)), 0)
           / 100.0 AS TotalSpent
FROM Customer AS c
LEFT JOIN Orders AS o ON o.OCustomerID = c.CustomerID
    AND o.OrderStatus <> 'Cancelled'
LEFT JOIN Order_Item AS i ON i.OOrderID = o.OrderID
GROUP BY c.CustomerID, c.FirstName, c.LastName
ORDER BY c.CustomerID;

-- (h) Customers spending more than the average across all customers.
-- Spending > total spending / customer count, compared by cross-multiplying cents.
WITH CustomerSpending AS (
    SELECT c.CustomerID,
           COALESCE(SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)), 0)
               AS SpentCents
    FROM Customer AS c
    LEFT JOIN Orders AS o ON o.OCustomerID = c.CustomerID
        AND o.OrderStatus <> 'Cancelled'
    LEFT JOIN Order_Item AS i ON i.OOrderID = o.OrderID
    GROUP BY c.CustomerID
)
SELECT c.CustomerID, c.FirstName, c.LastName, s.SpentCents / 100.0 AS TotalSpent
FROM CustomerSpending AS s
JOIN Customer AS c ON c.CustomerID = s.CustomerID
WHERE s.SpentCents * (SELECT COUNT(*) FROM CustomerSpending)
    > (SELECT SUM(SpentCents) FROM CustomerSpending)
ORDER BY s.SpentCents DESC, c.CustomerID;

-- (i) Title and copies sold for every book, ranked by copies sold.
-- Aggregate eligible lines before the left join so unsold books remain at zero.
SELECT b.ISBN, b.Title, COALESCE(s.CopiesSold, 0) AS CopiesSold
FROM Book AS b
LEFT JOIN (
    SELECT i.OISBN, SUM(i.Quantity) AS CopiesSold
    FROM Order_Item AS i
    JOIN Orders AS o ON o.OrderID = i.OOrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY i.OISBN
) AS s ON s.OISBN = b.ISBN
ORDER BY CopiesSold DESC, b.Title, b.ISBN;

-- (j) Title and sales revenue for every book, ranked by revenue.
SELECT b.ISBN, b.Title, COALESCE(s.RevenueCents, 0) / 100.0 AS Revenue
FROM Book AS b
LEFT JOIN (
    SELECT i.OISBN,
           SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)) AS RevenueCents
    FROM Order_Item AS i
    JOIN Orders AS o ON o.OrderID = i.OOrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY i.OISBN
) AS s ON s.OISBN = b.ISBN
ORDER BY COALESCE(s.RevenueCents, 0) DESC, b.Title, b.ISBN;

-- (k) All authors tied for the most copies sold.
-- The Writes join credits each co-author with the full quantity.
WITH AuthorCopies AS (
    SELECT w.WAuthorID AS AuthorID, SUM(i.Quantity) AS CopiesSold
    FROM Writes AS w
    JOIN Order_Item AS i ON i.OISBN = w.WISBN
    JOIN Orders AS o ON o.OrderID = i.OOrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY w.WAuthorID
)
SELECT a.AuthorID, a.FirstName, a.MiddleName, a.LastName, s.CopiesSold
FROM AuthorCopies AS s
JOIN Author AS a ON a.AuthorID = s.AuthorID
WHERE s.CopiesSold = (SELECT MAX(CopiesSold) FROM AuthorCopies)
ORDER BY a.AuthorID;

-- (l) All authors tied for the greatest sales revenue.
-- Compare integer-cent author totals, then display dollars.
WITH AuthorRevenue AS (
    SELECT w.WAuthorID AS AuthorID,
           SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)) AS RevenueCents
    FROM Writes AS w
    JOIN Order_Item AS i ON i.OISBN = w.WISBN
    JOIN Orders AS o ON o.OrderID = i.OOrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY w.WAuthorID
)
SELECT a.AuthorID, a.FirstName, a.MiddleName, a.LastName,
       s.RevenueCents / 100.0 AS Revenue
FROM AuthorRevenue AS s
JOIN Author AS a ON a.AuthorID = s.AuthorID
WHERE s.RevenueCents = (SELECT MAX(RevenueCents) FROM AuthorRevenue)
ORDER BY a.AuthorID;

-- (m) Customers who bought a book by any highest-revenue author.
-- Find the same revenue winners as (l), then follow sales back to the buyers.
WITH AuthorRevenue AS (
    SELECT w.WAuthorID AS AuthorID,
           SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)) AS RevenueCents
    FROM Writes AS w
    JOIN Order_Item AS i ON i.OISBN = w.WISBN
    JOIN Orders AS o ON o.OrderID = i.OOrderID
    WHERE o.OrderStatus <> 'Cancelled'
    GROUP BY w.WAuthorID
)
SELECT DISTINCT c.CustomerID, c.FirstName, c.LastName
FROM Customer AS c
JOIN Orders AS o ON o.OCustomerID = c.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
JOIN Writes AS w ON w.WISBN = i.OISBN
JOIN AuthorRevenue AS s ON s.AuthorID = w.WAuthorID
WHERE o.OrderStatus <> 'Cancelled'
  AND s.RevenueCents = (SELECT MAX(RevenueCents) FROM AuthorRevenue)
ORDER BY c.CustomerID;

-- (n) Distinct authors purchased by customers who spent more than average.
-- Use the same exact-cent spending comparison as (h) and trace qualifying sales.
WITH CustomerSpending AS (
    SELECT c.CustomerID,
           COALESCE(SUM(i.Quantity * CAST(ROUND(i.UnitPrice * 100) AS INTEGER)), 0)
               AS SpentCents
    FROM Customer AS c
    LEFT JOIN Orders AS o ON o.OCustomerID = c.CustomerID
        AND o.OrderStatus <> 'Cancelled'
    LEFT JOIN Order_Item AS i ON i.OOrderID = o.OrderID
    GROUP BY c.CustomerID
)
SELECT DISTINCT a.AuthorID, a.FirstName, a.MiddleName, a.LastName
FROM CustomerSpending AS s
JOIN Orders AS o ON o.OCustomerID = s.CustomerID
JOIN Order_Item AS i ON i.OOrderID = o.OrderID
JOIN Writes AS w ON w.WISBN = i.OISBN
JOIN Author AS a ON a.AuthorID = w.WAuthorID
WHERE o.OrderStatus <> 'Cancelled'
  AND s.SpentCents * (SELECT COUNT(*) FROM CustomerSpending)
      > (SELECT SUM(SpentCents) FROM CustomerSpending)
ORDER BY a.LastName, a.FirstName, a.AuthorID;
