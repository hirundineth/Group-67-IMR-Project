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

## How to Run the Application

You can run the web application in **two ways**:
- **Option A (Fastest — Recommended for Evaluation):** Connect directly to our hosted **Azure SQL Database** (already populated with all 13 tables, sample data, UDFs, views, stored procedures, and triggers).
- **Option B (Fully Offline — Local SQL Server):** Build `AIFreelancingDB` locally using `database/full_database.sql`.

---

### Option A: Quick Start with Live Azure SQL Database (Recommended)

#### Prerequisites
- **Node.js** (v18+ recommended)

#### Step 1: Clone or Download the Repository
Open a terminal in the project root folder (`Group-67-IMR-Project`).

#### Step 2: Create the `.env` File
Create a new file named **`.env`** in the project root folder (same folder as `package.json`) and paste the following:

```env
DB_USER=teamdev
DB_PASSWORD=control@group67
DB_SERVER=hirun-sql-server01.database.windows.net
DB_NAME=AIFreelancingDB
DB_ENCRYPT=true
DB_TRUST_SERVER_CERTIFICATE=false
```

#### Step 3: Install Dependencies & Start the Server
Run these commands in the project root folder:
```bash
npm install
npm start
```
Wait until the terminal prints **`Server running on port 5000`**, then open **`http://localhost:5000`** in your web browser.

*(Note: Azure SQL Database may take 15–30 seconds to wake up on the very first request if it was idle. If the first page load times out, simply refresh the browser once.)*

---

### Option B: Run Fully Offline with Local Microsoft SQL Server

#### Prerequisites
- **Microsoft SQL Server** (2017 or newer, including SQL Server Express) + **SSMS**
- **Node.js** (v18+ recommended)
- Ensure **SQL Server Authentication (Mixed Mode)** and **TCP/IP** (in SQL Server Configuration Manager) are enabled.

#### Step 1: Build the Local Database (`AIFreelancingDB`)
1. Open **SSMS** and connect to your local SQL Server instance.
2. Create an empty database named **`AIFreelancingDB`** (right-click **Databases** → **New Database...** → `AIFreelancingDB`).
3. Right-click **`AIFreelancingDB`** → **New Query**.
4. Open **`database/full_database.sql`** and click **Execute** (`F5`).
   - This creates all 13 tables, constraints, sample records (10+ rows per table), 5 user-defined functions, 5 views, 5 stored procedures, and 5 triggers in the required dependency order.

#### Step 2: Create the `.env` File
Copy `.env.example` to **`.env`** in the project root folder and set your local SQL Server login:

```env
DB_USER=sa
DB_PASSWORD=your_local_sql_password
DB_SERVER=localhost
DB_NAME=AIFreelancingDB
DB_ENCRYPT=false
DB_TRUST_SERVER_CERTIFICATE=true
```
*(If using SQL Server Express, set `DB_SERVER=localhost\SQLEXPRESS`.)*

#### Step 3: Install Dependencies & Start the Server
```bash
npm install
npm start
```
Then open **`http://localhost:5000`** in your web browser.
