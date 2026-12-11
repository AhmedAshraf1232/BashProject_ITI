# Database Management System (DBMS)

A lightweight, menu-driven Database Management System built with **Bash** and **Zenity**. The application provides a graphical interface for creating and managing databases and tables, inserting records, viewing data, filtering rows, updating values, and deleting records.

## Features

### Database Management
- Create a database.
- List available databases.
- Connect to a database.
- Drop a database, including its tables and stored data.

### Table Management
- Create tables with a user-defined number of columns.
- Choose `int` or `string` as a column datatype.
- Assign a primary key to a column.
- List tables in the connected database.
- Drop tables.

### Record Management
- Insert records through graphical input dialogs.
- Validate required values and integer fields.
- Prevent duplicate primary-key values during insertion.
- Display all records in a graphical table.
- Filter records by a selected column and value.
- Delete records matching a selected column and value.
- Update a selected column for matching records.

## Technologies Used

- **Bash** — application logic and file handling.
- **Zenity** — graphical dialogs, menus, confirmations, and data display.
- **Linux** — execution environment.

## Requirements

- A Linux environment.
- Bash.
- Zenity.

On Ubuntu or Debian-based distributions, install Zenity with:

```bash
sudo apt update
sudo apt install zenity
```

## Getting Started

1. Clone the repository:

   ```bash
   git clone <repository-url>
   ```

2. Open the project directory:

   ```bash
   cd <repository-directory>
   ```

3. Make the script executable:

   ```bash
   chmod +x finalProject.sh
   ```

4. Run the application:

   ```bash
   ./finalProject.sh
   ```

The application opens its main menu in a graphical window.

## How It Works

1. **Create Database:** Enter a database name. The application creates a corresponding directory.
2. **Connect to Database:** Select an existing database to access its tables.
3. **Create Table:** Enter a table name, define the number of columns, and specify each column's name and datatype. You can designate the first selected primary-key column.
4. **Insert Records:** Select a table and enter a value for each column.
5. **Read Records:** Display all rows or filter rows by a column value.
6. **Update Records:** Select a condition column and matching value, then choose the column and new value to apply.
7. **Delete Records:** Select a column and value to identify the rows to delete.
8. **Drop Objects:** Remove a selected table or database after confirmation.

## Data Storage

The application stores data locally in a `databases` directory created beside the script.

Each database is represented by a directory. Each table uses two files:

- `<table-name>.meta` — stores column names, datatypes, and primary-key information.
- `<table-name>.data` — stores table records.

Records and metadata use a colon (`:`) as the field separator. Values containing this separator are not accepted.

Example structure:

```text
project/
├── finalProject.sh
├── README.md
└── databases/
    └── company/
        ├── employees.meta
        └── employees.data
```

The `databases/` directory is created automatically when the script runs. The example database and table above are illustrative; they are not created automatically.

## Notes and Limitations

- This project uses local text files for storage; it does not use an external database engine.
- The graphical interface depends on Zenity and a Linux desktop session.
- Supported column datatypes are `int` and `string`.
- Values cannot be empty or contain the colon (`:`) separator.
- Integer columns accept whole-number values.
- The application does not currently provide SQL command execution, concurrent-user access, or database server functionality.
- Keep a backup of the `databases/` directory if you need to preserve your stored data.

## Project Purpose

This project demonstrates basic DBMS concepts and CRUD operations (Create, Read, Update, and Delete) using Bash scripting, file-based storage, input validation, and a graphical user interface.
