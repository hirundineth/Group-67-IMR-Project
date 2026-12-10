# Group-67-IMR-Project
PUSL2019 Information Management & Retrieval – Group 67 Coursework Project  
**AI Projects and Services Freelancing Platform (`AIFreelancingDB`)**

## Project Structure
- `database/` — Complete SQL Server schema, sample data, 5 UDFs, 5 views, 5 stored procedures, 5 triggers, 6 reporting queries, and combined `full_database.sql`
- `backend/` — Node.js + Express REST API connected to SQL Server via `mssql`
- `frontend/` — Multi-page Bootstrap + JavaScript web interface served by Express
- `documentation/` — Screenshots, database diagram, and presentation link
- `testing/` — SQL test scripts, test cases, and test results

---

## How to Run Locally (Database + Web Application)

### Prerequisites
- **Microsoft SQL Server** (2017 or newer, including SQL Server Express) + **SSMS**
- **Node.js** (v18+ recommended)
- *(For local SQL Server)* Ensure **SQL Server Authentication (Mixed Mode)** and **TCP/IP** (in SQL Server Configuration Manager) are enabled.

### Step 1: Set Up the Database (`AIFreelancingDB`)
1. Open **SSMS** and connect to your local SQL Server (or Azure SQL Server).
2. Create an empty database named **`AIFreelancingDB`** (right-click **Databases** → **New Database...** → `AIFreelancingDB`).
3. Right-click **`AIFreelancingDB`** → **New Query**.
4. Open **`database/full_database.sql`** and click **Execute** (`F5`).
   - This creates all 13 tables, constraints, sample records (10+ rows per table), 5 user-defined functions, 5 views, 5 stored procedures, and 5 triggers in the required dependency order.

### Step 2: Configure Environment Variables
1. In the project root, copy `.env.example` to `.env`.
2. Fill in your SQL Server connection details in `.env`:
   ```env
   DB_USER=sa
   DB_PASSWORD=your_sql_password
   DB_SERVER=localhost
   DB_NAME=AIFreelancingDB
   DB_ENCRYPT=false
   DB_TRUST_SERVER_CERTIFICATE=true
   ```
   *(If using SQL Server Express, set `DB_SERVER=localhost\SQLEXPRESS`. If connecting to Azure SQL, set `DB_ENCRYPT=true` and `DB_TRUST_SERVER_CERTIFICATE=false`.)*

### Step 3: Start the Web Application
Run these commands in the project root folder:
```bash
npm install
npm start
```
Then open **`http://localhost:5000`** in your browser.
