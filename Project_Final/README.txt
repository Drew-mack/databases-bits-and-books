Bits & Books Database Project
CSE 3241 Final Submission
Group 10

Submission contents

ERD/
  ERD.png                     Chen entity-relationship diagram
  ERD.drawio                  Editable diagram
  ai_validation_summary.md    ERD review, prompt, and revisions

Schema/
  schema.md                   Tables, keys, constraints, and ERD mappings
  ai_validation_summary.md    Relational schema review, prompt, and revisions

Database/
  database.sqlite             Populated SQLite database
  schema.sql                  Table definitions and integrity rules
  data.sql                    Insert script for the delivered data
  source_catalog.csv          Original course catalog in Windows-1252
  etl.py                      Importer for the catalog and demonstration data
  etl_report.md                Import, sample data, and rebuild instructions
  ai_validation_summary.md    SQLite and ETL review, prompt, and checks

Queries/
  queries.sql                 SQL for questions (a) through (n)
  query_results.md            Complete results on the delivered database
  ai_validation_summary.md    Query review, prompt, corrections, and test results

UserManual/
  user_manual.md              Schema reference and tested SQLite walkthrough
  ai_prompts.txt              Prompt used to generate the manual and verification

Checkpoints/
  checkpoint01.md             Conceptual design and original review
  checkpoint02.md             ERD and relational mapping milestone
  checkpoint03.md             SQLite, CSV import, and queries (a)-(f)
  checkpoint04.md             Full query and manual milestone with feedback

The checkpoint files are historical records. Use the ERD, Schema, Database,
Queries, and UserManual folders for the final versions.

Start with Database/database.sqlite. From the folder containing this README,
run the complete query file with the SQLite CLI:

  sqlite3 -readonly -bail Database/database.sqlite ".read Queries/queries.sql"

To rebuild, follow Database/etl_report.md. Load schema.sql before data.sql,
or use etl.py with source_catalog.csv. Enable foreign keys on each SQLite
connection before making writes.

The catalog comes from the supplied CSV. The customer, order, employee,
stock, and rating values are demonstration data. The sales queries exclude
cancelled orders.
