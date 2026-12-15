# Gym Management System SQL Project

A runnable MySQL project assembled from the supplied Phase 2 and Phase 3 schema documents and Phase 4 stored-program material.

## Requirements

- MySQL Server 8.0.16 or newer (for enforced `CHECK` constraints).
- VS Code with a MySQL extension, or the MySQL command-line client.
- The project uses MySQL syntax; `DELIMITER` is a MySQL client command.

## Run everything

1. Open this folder in VS Code.
2. Open the integrated terminal (**Terminal → New Terminal**).
3. From this folder, run:

   ```bash
   mysql -u root -p < Gym_Management_System_Run_All.sql
   ```

4. Enter your MySQL password. Successful `CREATE`/`INSERT` statements may print no result. The final queries and procedure calls display results.

Alternatively, connect with your MySQL extension and execute `Gym_Management_System_Run_All.sql` using its **Run SQL** action. The extension must support MySQL stored programs and `DELIMITER`; MySQL Workbench is another option.

## Run in stages

Execute these files in order using the same MySQL connection:

1. `01_schema_and_sample_data.sql` — creates `GymManagementDB`, the seven tables, and sample rows.
2. `02_phase4_programs.sql` — creates six stored programs and two triggers.
3. `03_viva_demo_queries.sql` — calls the procedures/functions and shows output queries.

You can run all stages from the terminal individually:

```bash
mysql -u root -p < 01_schema_and_sample_data.sql
mysql -u root -p < 02_phase4_programs.sql
mysql -u root -p < 03_viva_demo_queries.sql
```

Enter the database password for each command. To use one persistent MySQL prompt, run `mysql -u root -p`, then use `SOURCE filename.sql;` for each stage.

## Viva notes

- The project contains seven tables: `Employee`, `Member`, `Trainer`, `MembershipPackage`, `Membership`, `Payment`, and `Attendance`.
- Phase 4 contains two functions, four procedures (two use cursors), and two validation triggers.
- The setup file drops and recreates these tables and inserts demonstration rows. Do not run it on a database containing records you need to keep.
- The demonstration includes a monthly attendance report for November 2026 because that is the month used by the supplied sample attendance row.
- Trigger rejection examples are deliberately not included in the all-in-one run, because their expected errors interrupt a clean demonstration. Run separate invalid `INSERT` examples only when you want to show validation.
- Sample IDs in the demo are 1, based on the included seed data. If you change the seed rows, update those IDs.

## Files

- `Gym_Management_System_Run_All.sql` — one-file setup, Phase 4 definitions, and viva calls.
- `01_schema_and_sample_data.sql` — schema and seed data.
- `02_phase4_programs.sql` — functions, procedures, and triggers.
- `03_viva_demo_queries.sql` — viva execution and verification queries.
