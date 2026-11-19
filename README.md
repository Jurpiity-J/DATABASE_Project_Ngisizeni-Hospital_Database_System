# Ngisizeni Public Hospital Database System

An **Oracle SQL/PLSQL database coursework project** for managing the relationships and workflows involved in hospital operations.

**Course context:** CMPG311 · Phase 3: Physical Database Design  
**Status:** Academic database implementation; not a deployed hospital system.

## Problem and approach

A hospital needs consistent records across patients, medical staff, appointments, treatments, medicine, bed occupancy and billing. This project models those records in a relational database with keys, constraints and database-side logic.

## What the database covers

- Patient details, medical records, doctors and staff
- Appointments, treatments and prescriptions
- Wards, beds, admissions and transfers
- Medication inventory and suppliers
- Invoices, payments and patient feedback

The SQL script defines **19 tables** and includes sample data along with sequences, views, triggers, stored procedures and reporting queries.

## Technologies and demonstrated skills

| Technology | Use in this project |
| --- | --- |
| Oracle Database | Relational data storage and integrity constraints |
| Oracle SQL Developer | Running and inspecting the database script |
| SQL | DDL, inserts, joins, views and reports |
| PL/SQL | Procedures, triggers and database workflow logic |

## Project files

```text
.
├── sql/
│   └── phase3_final.sql        # Database objects, sample data and queries
├── docs/
│   └── phase3_documentation   # Original phase documentation
└── README.md                  # This overview
```

## How to explore it

1. Use an Oracle Database instance and Oracle SQL Developer.
2. Create or select a **dedicated disposable development schema**, separate from any real application data.
3. Open [`sql/phase3_final.sql`](sql/phase3_final.sql) and review it before execution.
4. Run it as a script in SQL Developer (typically **F5**). Inspect any errors in the script output.
5. Explore the created tables, views, procedures and sample reporting queries.

> **Important:** The script begins with cleanup blocks that **drop existing objects with matching names** in the current Oracle schema before recreating them. Do not run it against a schema containing valuable or production data.

## Design highlights

- **Related data:** foreign keys link clinical and administrative records.
- **Operational rules:** the implementation explores triggers and procedures for workflows such as admissions, bed status, billing and stock updates.
- **Reporting:** SQL views and queries support summaries of hospital activity.
- **Sample records:** inserted records make it possible to inspect relationships and test queries.

## Scope and limitations

This is a database implementation for learning and demonstration. It is **not a medical application**, does not provide a user interface and has not been assessed here for production security, privacy compliance or clinical use.

Any sample patient names, identifiers, contact details and medical notes should be verified as **synthetic/test-only data** before reusing or publishing them elsewhere. Never load real patient data into a public demonstration.

## Future improvements

- Publish a labelled entity-relationship diagram.
- Include screenshots of SQL query output and expected results.
- Add repeatable tests for constraints, triggers and procedures.
- Separate schema creation, sample data and reporting scripts for easier execution.
