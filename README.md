# ASKVisaHub - Visa Management System (VMS)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Node.js Version](https://img.shields.io/badge/Node.js-v16%2B-blue)](https://nodejs.org/)
[![React Version](https://img.shields.io/badge/React-v18.2-blue)](https://react.dev/)
[![Database](https://img.shields.io/badge/Database-MS%20SQL%20Server-red)](https://www.microsoft.com/sql-server)

ASKVisaHub is a full-stack, secure, multi-role Visa Management System designed to streamline the connection between applicants, travel agents, and administrators by automating workflows, real-time tracking, payments, and system auditing.

---

## 🌟 Key Features

### 1. Multi-Role Portals
*   **Applicant Dashboard:** Apply for visas with an intuitive multi-step form, review agent profiles (including rating, fee, availability, bio), link with an agent for handling, pay visa fees securely, track progress, and view transaction history.
*   **Agent Dashboard:** Setup professional profiles, accept/decline connection requests from applicants, update real-time completion progress, and track active and historical client applications.
*   **Admin Dashboard:** Approve/reject pending registration requests, monitor system activities, manage user status (block/unblock), view complaints, blacklist suspicious users, and analyze application stats using interactive charts.

### 2. Secure Administrative Workflows
*   **Pending Registration Queue:** Standard registrations for both applicants and agents do not immediately access the system. They are put in a `Pending_Registrations` queue until an administrator reviews and approves/rejects them.
*   **Real-time Blacklist & Security Actions:** Blacklisting an applicant automatically notifies associated agents, cancels active pending applications, and forces an immediate logout of the target user sessions.

### 3. Transactional Integrity & Automation
*   **MSSQL Triggers:** Built-in triggers automatically handle session updates (`is_active`), cascading profile setup on agent onboarding, security logs, and custom system notifications.
*   **Stored Procedures:** Uses SQL Server stored procedures (e.g., `sp_DeleteApplication`) to wrap application removals in isolated transactions, preventing deletions of paid-up accounts and keeping dependencies in sync.

### 4. Interactive & Responsive Interface
*   **Modern Visuals:** Glassmorphic design styling, seamless dashboard layouts, collapsible sidebars, custom-designed selectors, and toast alerts.
*   **Data Analytics:** Integrated dashboards featuring clean stats grids and interactive charts representing application rates and system distribution.

---

## 🛠️ Technologies Used

### Frontend
*   **React (v18.2.0)** - Component-based user interface.
*   **React Router DOM (v6.22.2)** - Client-side routing and protected paths.
*   **Tailwind CSS (v4)** - Sleek utility-first UI styling.
*   **Recharts** - Responsive charting for administrative metrics.
*   **Framer Motion** - Smooth transitions and micro-animations.
*   **Lucide React** - High-quality utility icons.
*   **Axios** - Network client configured with authorization interceptors.

### Backend
*   **Node.js & Express.js** - Rest API framework.
*   **Microsoft SQL Server Driver (`mssql`)** - Relational database connector.
*   **JWT (`jsonwebtoken`) & `bcrypt`** - Secure user authentication and password hashing.
*   **Multer** - Multipart file uploading support.
*   **Dotenv** - Multi-environment configuration.

### Database
*   **Microsoft SQL Server (MSSQL)** - Relational engine with advanced T-SQL scripting (Triggers, Stored Procedures, Views).

---

## 📁 Project Structure

```
ASKVisaHub/
├── backend/
│   ├── config/
│   │   └── db.js              # Database configuration and connection pool setup
│   ├── middleware/
│   │   └── auth.js            # JWT verification & role authorization middleware
│   ├── routes/
│   │   ├── admin.js           # Admin routes: user mgmt, blacklist, pending approval, complaints, stats
│   │   ├── agent.js           # Agent routes: profile setup, connection requests, application progress, stats
│   │   ├── applicant.js       # Applicant routes: create apps, link agents, payment processing, check progress
│   │   ├── auth.js            # Authentication endpoints (login, register via pending, logout)
│   │   ├── lookup.js          # Core static lookup endpoints (countries, visa types, agents, statuses)
│   │   └── notifications.js   # Notification fetching & read status updates
│   ├── server.js              # Express app entry point & server runner
│   ├── package.json           # Backend dependency configurations
│   └── .env                   # Environment variables (DB credentials, JWT secrets, port)
├── frontend/
│   ├── public/                # Static public assets (index.html, manifest, icons)
│   ├── src/
│   │   ├── api/
│   │   │   └── axios.js       # Configure Axios client with base URL & interceptors for token attachment
│   │   ├── components/
│   │   │   ├── DashboardLayout.jsx  # Layout structure containing Sidebar and TopBar
│   │   │   ├── IOSSelect.jsx        # Premium styling custom drop-downs
│   │   │   ├── NotificationBox.jsx  # Real-time dropdown overlays for notification items
│   │   │   ├── ProtectedRoute.jsx   # Role-based frontend navigation guard
│   │   │   ├── Sidebar.jsx          # Interactive collapsible menu
│   │   │   ├── StatCard.jsx         # Card component for numeric displays
│   │   │   └── Toast.jsx            # Dynamic alert system notifications
│   │   ├── context/
│   │   │   └── AuthContext.jsx      # Global state context manager for logged-in user
│   │   ├── pages/
│   │   │   ├── LandingPage.jsx      # Portal gateway interface
│   │   │   ├── Login.jsx            # Secure login interface
│   │   │   ├── Register.jsx         # Multi-role sign up form
│   │   │   ├── AdminDashboard.jsx   # Admin statistics grids, status controls & reports
│   │   │   ├── AgentDashboard.jsx   # Agent application manager, client lists & profile editor
│   │   │   ├── ApplicantDashboard.jsx  # Applicant tracker, connection helpers & invoice history
│   │   │   └── NewApplication.jsx   # Multi-step visa application form
│   │   ├── App.css            # Custom CSS configurations
│   │   ├── App.jsx            # Root route declarations
│   │   ├── index.css          # Main Tailwind styles entry point
│   │   └── index.js           # Client renderer initialization
│   ├── eslint.config.js       # ESLint rules
│   ├── postcss.config.js      # PostCSS configuration
│   ├── tailwind.config.js     # Tailwind setup
│   └── package.json           # Frontend dependencies and dev scripts
├── DB_Base_Setup.sql          # MS SQL database schema, stored procedures, triggers, seed data
└── .gitignore                 # Files and folders ignored in Git version control
```

---

## 🚀 Setup & Installation Guide

Follow these step-by-step instructions to set up and run ASKVisaHub on your local development environment:

### Prerequisites
Make sure you have the following installed on your machine:
*   [Node.js](https://nodejs.org/en) (v16.x or higher)
*   [npm](https://www.npmjs.com/) (installed automatically with Node.js)
*   [Microsoft SQL Server](https://www.microsoft.com/en-us/sql-server/sql-server-downloads) (Express, Developer, or Enterprise edition)
*   [SQL Server Management Studio (SSMS)](https://learn.microsoft.com/en-us/sql/ssms/download-sql-server-management-studio-ssms) or the SQL Server VS Code Extension.

---

### Step 1: Database Setup
1.  Launch **SQL Server Management Studio (SSMS)** or your preferred T-SQL client.
2.  Connect to your local database server instance (e.g., `localhost` or `.\SQLEXPRESS`).
3.  Open the [DB_Base_Setup.sql](file:///c:/Users/DELL E5590/Desktop/ASKVisaHub/DB_Base_Setup.sql) file located in the root of the project directory.
4.  Execute the script (`F5` or click **Execute**). This creates the database `VisaManagementDB`, tables, triggers, constraints, stored procedures, and populates the database with initial countries, visa types, and test profiles.

---

### Step 2: Backend Configuration
1.  Open your terminal and navigate to the backend folder:
    ```powershell
    cd backend
    ```
2.  Install the required dependencies:
    ```powershell
    npm install
    ```
3.  Check or create the file [.env](file:///c:/Users/DELL E5590/Desktop/ASKVisaHub/backend/.env) in the root of the `backend` folder. It should look like this:
    ```env
    # Database Configuration
    DB_USER=sa
    DB_PASSWORD=your_database_password
    DB_SERVER=localhost
    DB_NAME=VisaManagementDB
    DB_PORT=1433

    # JWT Configuration
    JWT_SECRET=vms_super_secret_key_2026_shehryar_waheed
    JWT_EXPIRES_IN=24h

    # Server Configuration
    PORT=5000
    ```
    *(Note: Replace `your_database_password` with your SQL Server `sa` password or configure it to point to your custom user credentials).*

---

### Step 3: Frontend Configuration
1.  Open a separate terminal window and navigate to the frontend folder:
    ```powershell
    cd frontend
    ```
2.  Install the required dependencies:
    ```powershell
    npm install
    ```

---

## 💻 Running the Project Locally

### 1. Launch Backend Server
In your backend terminal, run:
```powershell
npm run dev
```
The server will boot up using `nodemon` on **Port 5000**.
*   **Expected Console Output:**
    ```text
    [nodemon] starting `node server.js`
    ✅ Connected to MSSQL Database
    🚀 Server running on port 5000
    ```

### 2. Launch Frontend Application
In your frontend terminal, run:
```powershell
npm start
```
The browser will automatically launch the project on **http://localhost:3000**.

---

## 🔐 Demo Accounts & Verification
You can test the multi-role configuration using the pre-seeded accounts in the database. 
All accounts are registered with the password: **`password123`** (or refer to the generated hashes in the SQL seed script).

*   **Administrator Portal:** 
    *   **Email:** `sheryadmin@gmail.com`
*   **Travel Agent Portal:** 
    *   **Email:** `sharjeel@gmail.com`
*   **Applicant Portal:** 
    *   **Email:** `aqsa@gmail.com` / `awais@gmail.com`

*Tip: You can also use the registration form to sign up a new account. Then, log in as Admin (`sheryadmin@gmail.com`) to approve the registration request before attempting to log in with the new account!*

---

## 📸 Screenshots

*Below are placeholders for the user interface walkthrough:*

| Welcome Page | Applicant Dashboard |
| :---: | :---: |
| ![Welcome screen placeholder](https://via.placeholder.com/600x350?text=Welcome+and+Portal+Gateway) | ![Applicant tracker placeholder](https://via.placeholder.com/600x350?text=Applicant+Application+Tracker) |

| Agent Management Grid | Administrator Console |
| :---: | :---: |
| ![Agent dashboard placeholder](https://via.placeholder.com/600x350?text=Agent+Client+Progress+Manager) | ![Admin charts placeholder](https://via.placeholder.com/600x350?text=Admin+KPI+Analytics+Dashboard) |

---

## 🔮 Future Improvements
*   **Live Chat Support:** Enable real-time websocket discussions between applicants and travel agents directly inside the portal.
*   **Multi-document Uploads:** Integrate cloud storage (AWS S3 or Azure Blob Storage) for applicants to submit passports, letters of support, and photos securely.
*   **Real-time Email Alerts:** Connect Nodemailer or SendGrid to dispatch transactional updates, block alerts, and confirmation documents straight to user emails.
*   **Enhanced Payment Gateways:** Transition from simulated fields to Stripe/PayPal sandbox integrations for actual payment processing.

---

## 👥 Author
*   **Shehryar Waheed** (Lead Database Architect & Fullstack Developer)

---

## 📄 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
