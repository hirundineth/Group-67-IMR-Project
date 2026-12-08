# Database

Microsoft SQL Server / Azure SQL Database, database name `AIFreelancingDB`.

## Files

| Path | Content |
|---|---|
| `schema/01_create_tables.sql` | 13 tables with primary keys, foreign keys and constraints |
| `data/sample_data.sql` | Sample data, 10 or more rows per table |
| `objects/functions.sql` | 5 user defined functions |
| `objects/views.sql` | 5 views |
| `procedures/01 stored procedures.sql` | 5 stored procedures |
| `triggers/01 triggers.sql` | 5 triggers |
| `reporting/01 reporting queries.sql` | 6 reporting queries |
| `full_database.sql` | Everything above in the correct order |

## Build the database

1. Connect to your Azure SQL server in SSMS and open a new query on `AIFreelancingDB`.
2. Open `full_database.sql` and click Execute.

`full_database.sql` drops and recreates all tables, so it deletes any existing data. Triggers are created last because they would block the sample data.
