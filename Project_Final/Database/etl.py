"""Build a new Bits & Books database from the supplied catalog and demo records."""

import argparse
import csv
import os
import sqlite3
from contextlib import closing
from decimal import Decimal
from pathlib import Path
from tempfile import TemporaryDirectory

BASE = Path(__file__).resolve().parent
CATALOG_HEADER = ["ISBN", "Title", "Author(s)", "Publisher", "Year", "Price", "Category"]

DEMO_CUSTOMERS = [
    ("Avery", "Reader", "avery.reader@example.com", "614-555-0101", "41 Novel Lane", "Columbus", "OH", "43215"),
    ("Casey", "Morgan", "casey.morgan@example.com", "614-555-0102", "26 Chapter Court", "Columbus", "OH", "43201"),
    ("Blair", "Reed", "blair.reed@example.com", "614-555-0103", "17 Folio Drive", "Dublin", "OH", "43017"),
    ("Dana", "Lee", "dana.lee@example.com", "614-555-0104", None, "Westerville", "OH", None),
    ("Ellis", "Park", "ellis.park@example.com", "614-555-0105", "35 Quill Way", "Columbus", "OH", "43212"),
]

DEMO_EMPLOYEES = [
    ("Morgan", "Staff", "morgan.staff@example.com", "Fulfillment", 20),
    ("Jordan", "Lane", "jordan.lane@example.com", "Sales", 22.50),
]

# Each line holds ISBN, quantity, and an optional sale-time discount price.
# None uses the catalog price. IDs follow the order of the demo lists above.
DEMO_ORDERS = [
    (1, "2026-10-01", "Credit Card", "Delivered", 1, [
        ("0060502935", 2, None), ("0394739698", 1, None),
    ]),
    (1, "2026-10-15", "PayPal", "Shipped", 1, [("0061020648", 2, None)]),
    (2, "2026-10-02", "Debit Card", "Delivered", 1, [
        ("0061020656", 3, None), ("1579550088", 2, None),
    ]),
    (3, "2026-10-18", "Gift Card", "Processing", 1, [
        ("0060502935", 1, None), ("0471288217", 1, None),
    ]),
    (1, "2026-10-20", "Credit Card", "Delivered", 2, [
        ("0060502935", 1, None), ("0743467523", 3, None),
    ]),
    (2, "2026-10-21", "Debit Card", "Shipped", 2, [("0743455967", 4, None)]),
    (3, "2026-10-22", "Gift Card", "Delivered", 2, [
        ("0743457358", 2, None), ("0471391123", 2, 44.95),
    ]),
    (5, "2026-10-23", "Credit Card", "Delivered", 2, [
        ("1558605525", 1, None), ("0471200247", 1, 47.18),
    ]),
    (1, "2026-10-25", "Credit Card", "Cancelled", None, [("0060502935", 2, None)]),
]

MINIMUM_LINKS = [
    ("Book", "ISBN", "Writes", "WISBN"),
    ("Book", "ISBN", "Is_In", "IISBN"),
    ("Orders", "OrderID", "Order_Item", "OOrderID"),
]


def named_id(db, table, key, column, value):
    row = db.execute(
        f"SELECT {key} FROM {table} WHERE {column} = ?", (value,)
    ).fetchone()
    if row:
        return row[0]
    return db.execute(f"INSERT INTO {table} ({column}) VALUES (?)", (value,)).lastrowid


def add_authors(db, isbn, names):
    for name in names.split(","):
        parts = name.split()
        if not parts:
            continue
        if len(parts) < 2:
            raise ValueError(f"Cannot split author name for ISBN {isbn}: {name}")
        first, last = parts[0], parts[-1]
        middle = " ".join(parts[1:-1]) or None
        author = db.execute(
            "SELECT AuthorID FROM Author WHERE FirstName = ? AND MiddleName IS ? AND LastName = ?",
            (first, middle, last),
        ).fetchone()
        author_id = author[0] if author else db.execute(
            "INSERT INTO Author (FirstName, MiddleName, LastName) VALUES (?, ?, ?)",
            (first, middle, last),
        ).lastrowid
        db.execute(
            "INSERT INTO Writes (WISBN, WAuthorID) VALUES (?, ?) "
            "ON CONFLICT (WISBN, WAuthorID) DO NOTHING",
            (isbn, author_id),
        )


def import_catalog(db):
    seen_books = {}
    current_isbn = None
    with (BASE / "source_catalog.csv").open(encoding="cp1252", newline="") as source:
        rows = csv.reader(source)
        next(rows, None)  # Title row
        if next(rows, [])[:7] != CATALOG_HEADER:
            raise ValueError("Unrecognized catalog header")
        for line_number, row in enumerate(rows, start=3):
            if not any(field.strip() for field in row):
                continue
            if len(row) < len(CATALOG_HEADER):
                raise ValueError(f"Incomplete catalog row {line_number}")
            isbn, title, authors, publisher, year, price, category = (
                field.strip() for field in row[:7]
            )
            if isbn:
                current_isbn = isbn
                if not all((title, publisher, year, price, category)):
                    raise ValueError(f"Missing book data in catalog row {line_number}")
                publication_year = int(year)
                book_price = Decimal(price.removeprefix("$").replace(",", ""))
                book_values = (title, publisher, publication_year, book_price)
                if isbn not in seen_books:
                    publisher_id = named_id(db, "Publisher", "PublisherID", "Name", publisher)
                    db.execute(
                        "INSERT INTO Book (ISBN, Title, PublicationYear, StockQuantity, Price, BPublisherID) "
                        "VALUES (?, ?, ?, 12, ?, ?)",
                        (isbn, title, publication_year, float(book_price), publisher_id),
                    )
                    seen_books[isbn] = book_values
                elif seen_books[isbn] != book_values:
                    raise ValueError(f"Conflicting metadata for ISBN {isbn} in catalog row {line_number}")
                category_id = named_id(db, "Category", "CategoryID", "CategoryName", category)
                db.execute(
                    "INSERT INTO Is_In (IISBN, ICategoryID) VALUES (?, ?) "
                    "ON CONFLICT (IISBN, ICategoryID) DO NOTHING",
                    (isbn, category_id),
                )
            elif not current_isbn or not authors or any((title, publisher, year, price, category)):
                raise ValueError(f"Unexpected continuation in catalog row {line_number}")
            add_authors(db, current_isbn, authors)


def load_demo_data(db):
    db.executemany(
        "INSERT INTO Customer (FirstName, LastName, Email, Phone, Street, City, State, ZIPCode) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        DEMO_CUSTOMERS,
    )
    db.executemany(
        "INSERT INTO Employee (FirstName, LastName, Email, Position, HourlyRate) "
        "VALUES (?, ?, ?, ?, ?)",
        DEMO_EMPLOYEES,
    )
    db.executemany(
        "UPDATE Book SET StockQuantity = ? WHERE ISBN = ?",
        [(0, "0060502935"), (2, "0061020648"), (4, "0394739698")],
    )
    for customer, date, payment, status, employee, items in DEMO_ORDERS:
        order_id = db.execute(
            "INSERT INTO Orders (OCustomerID, OrderDate, PaymentMethod, OrderStatus, OEmployeeID) "
            "VALUES (?, ?, ?, ?, ?)",
            (customer, date, payment, status, employee),
        ).lastrowid
        for isbn, quantity, unit_price in items:
            catalog_price = db.execute("SELECT Price FROM Book WHERE ISBN = ?", (isbn,)).fetchone()
            if catalog_price is None:
                raise ValueError(f"Sample order references unknown ISBN {isbn}")
            if unit_price is None:
                unit_price = catalog_price[0]
            db.execute(
                "INSERT INTO Order_Item (Quantity, UnitPrice, OOrderID, OISBN) VALUES (?, ?, ?, ?)",
                (quantity, unit_price, order_id, isbn),
            )
    db.executemany(
        "INSERT INTO BookRating (Rating, RISBN, RCustomerID) VALUES (?, ?, ?)",
        [(5, "0060502935", 1), (4, "0061020656", 2)],
    )


def validate_load(db):
    for table, key, child, reference in MINIMUM_LINKS:
        missing = db.execute(
            f"SELECT {key} FROM {table} WHERE NOT EXISTS "
            f"(SELECT 1 FROM {child} WHERE {child}.{reference} = {table}.{key}) LIMIT 1"
        ).fetchone()
        if missing:
            raise ValueError(f"{table} {missing[0]} needs at least one {child} row")
    violations = db.execute("PRAGMA foreign_key_check").fetchall()
    if violations:
        raise ValueError(f"Foreign-key violations: {violations}")
    integrity = db.execute("PRAGMA integrity_check").fetchall()
    if integrity != [("ok",)]:
        raise ValueError(f"SQLite integrity check failed: {integrity}")


def build_database(path):
    if path.exists():
        raise FileExistsError(f"Refusing to overwrite {path}")

    # Publish only the database that passed validation. A hard link in the
    # destination directory also avoids overwriting a file created concurrently.
    with TemporaryDirectory(prefix=".bits-books-", dir=path.parent) as directory:
        staged = Path(directory) / "database.sqlite"
        with closing(sqlite3.connect(staged)) as db:
            db.executescript((BASE / "schema.sql").read_text(encoding="utf-8"))
            with db:
                import_catalog(db)
                load_demo_data(db)
                validate_load(db)
        os.link(staged, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path, help="Path of the new SQLite database")
    path = parser.parse_args().database.expanduser().absolute()
    try:
        build_database(path)
    except (OSError, sqlite3.Error, ValueError, ArithmeticError) as error:
        parser.exit(1, f"ETL failed: {error}\n")
    print(f"Built and validated {path}")


if __name__ == "__main__":
    main()
