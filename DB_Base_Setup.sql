USE master;
GO

IF DB_ID('VisaManagementDB') IS NOT NULL
BEGIN
    ALTER DATABASE [VisaManagementDB]
    SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

    DROP DATABASE [VisaManagementDB];
END
GO

CREATE DATABASE [VisaManagementDB];
GO

USE VisaManagementDB;
GO

-- ============================================================
--  SECTION 1: CORE LOOKUP TABLES
-- ============================================================

-- ------------------------------------------------------------
-- Table: Country
-- ------------------------------------------------------------
CREATE TABLE Country (
    country_id      INT IDENTITY(1,1) PRIMARY KEY,
    country_name    VARCHAR(100) NOT NULL UNIQUE,
    country_code    VARCHAR(10)  NOT NULL UNIQUE
);
GO

-- ------------------------------------------------------------
-- Table: Visa_Type
--   Generic visa categories — NO country_id here.
--   Country is selected separately in Visa_Application.
--   Flow: Applicant picks Country -> Visa Type -> Duration
-- ------------------------------------------------------------
CREATE TABLE Visa_Type (
    visa_type_id   INT IDENTITY(1,1) PRIMARY KEY,
    visa_name      VARCHAR(50)   NOT NULL UNIQUE,
    category       VARCHAR(30)   NOT NULL
                   CHECK (category IN ('Work','Travel','Study','Transit','Family','Medical','Business')),
    duration_days  INT           NOT NULL,
    base_fee       DECIMAL(10,2) NOT NULL,
    description    VARCHAR(255)
);
GO

-- ============================================================
--  SECTION 2: USER & ROLE TABLES
-- ============================================================

-- ------------------------------------------------------------
-- Table: Users  (generic auth table — all roles)
-- ------------------------------------------------------------
CREATE TABLE Users (
    user_id               INT IDENTITY(1,1) PRIMARY KEY,
    username              VARCHAR(50)  NOT NULL UNIQUE,
    email                 VARCHAR(100) NOT NULL UNIQUE,
    password_hash         VARCHAR(255) NOT NULL,
    role                  VARCHAR(20)  NOT NULL CHECK (role IN ('applicant','agent','admin','embassy_admin')),
    is_active             BIT          NOT NULL DEFAULT 0, -- 0 for Offline, 1 for Online
    is_blocked            BIT          NOT NULL DEFAULT 0, -- 0 for Normal, 1 for Blocked
    last_login            DATETIME2,
    created_at            DATETIME2    NOT NULL DEFAULT GETDATE()
);
GO

GO

-- ------------------------------------------------------------
-- Table: Applicant  (FK -> Users)
-- ------------------------------------------------------------
CREATE TABLE Applicant (
    applicant_id   INT IDENTITY(1,1) PRIMARY KEY,
    user_id        INT          NOT NULL UNIQUE REFERENCES Users(user_id) ON DELETE CASCADE,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    cnic           VARCHAR(15)  NOT NULL UNIQUE,
    passport_no    VARCHAR(20)  NOT NULL UNIQUE,
    date_of_birth  DATE         NOT NULL,
    gender         VARCHAR(10),
    phone          VARCHAR(20),
    email          VARCHAR(100),
    address        VARCHAR(255)
);
GO

-- ------------------------------------------------------------
-- Table: Travel_Agent
-- ------------------------------------------------------------
CREATE TABLE Travel_Agent (
    agent_id         INT IDENTITY(1,1) PRIMARY KEY,
    user_id          INT          NOT NULL UNIQUE REFERENCES Users(user_id) ON DELETE CASCADE,
    first_name       VARCHAR(50)  NOT NULL,
    last_name        VARCHAR(50)  NOT NULL,
    email            VARCHAR(100) NOT NULL UNIQUE,
    role             VARCHAR(50)  NOT NULL DEFAULT 'agent'
                                  CHECK (role IN ('Junior','Senior','Supervisor','agent')),
    assigned_country INT          REFERENCES Country(country_id)
);
GO

-- ------------------------------------------------------------
-- Table: Agent_Profile  (rating, fees, experience — shown to applicants)
-- ------------------------------------------------------------
CREATE TABLE Agent_Profile (
    profile_id       INT IDENTITY(1,1) PRIMARY KEY,
    agent_id         INT            NOT NULL UNIQUE REFERENCES Travel_Agent(agent_id) ON DELETE CASCADE,
    rating           DECIMAL(3,2)   DEFAULT 0.0 CHECK (rating BETWEEN 0.0 AND 5.0),
    total_ratings    INT            DEFAULT 0,
    hourly_fee       DECIMAL(10,2)  DEFAULT 0.0,
    experience_years INT            DEFAULT 0,
    available_hours  VARCHAR(100),
    bio              VARCHAR(500)
);
GO

-- ------------------------------------------------------------
-- Table: Admin
-- ------------------------------------------------------------
CREATE TABLE Admin (
    admin_id    INT IDENTITY(1,1) PRIMARY KEY,
    user_id     INT          NOT NULL UNIQUE REFERENCES Users(user_id) ON DELETE CASCADE,
    first_name  VARCHAR(50)  NOT NULL,
    last_name   VARCHAR(50)  NOT NULL,
    email       VARCHAR(100) NOT NULL UNIQUE
);
GO

-- ============================================================
--  SECTION 3: APPLICATION & WORKFLOW TABLES
-- ============================================================

-- ------------------------------------------------------------
-- Table: Visa_Application  (progress_percentage + update_allowed_flag added)
-- ------------------------------------------------------------
CREATE TABLE Visa_Application (
    application_id        INT IDENTITY(1,1) PRIMARY KEY,
    applicant_id          INT          NOT NULL REFERENCES Applicant(applicant_id),
    agent_id              INT          REFERENCES Travel_Agent(agent_id),
    visa_type_id          INT          NOT NULL REFERENCES Visa_Type(visa_type_id),
    country_id            INT          NOT NULL REFERENCES Country(country_id),
    application_date      DATE         NOT NULL DEFAULT GETDATE(),
    intended_travel_date  DATE         NOT NULL,
    status_id             VARCHAR(20)  NOT NULL DEFAULT 'PENDING',
    remarks               VARCHAR(255),
    progress_percentage   INT          NOT NULL DEFAULT 0 CHECK (progress_percentage BETWEEN 0 AND 100),
    update_allowed_flag   BIT          NOT NULL DEFAULT 0,
    flight_preference     VARCHAR(100),
    created_at            DATETIME2    NOT NULL DEFAULT GETDATE(),
    updated_at            DATETIME2    NOT NULL DEFAULT GETDATE()
);
GO

-- ------------------------------------------------------------
-- Table: Agent_Applicant_Connection
-- ------------------------------------------------------------
CREATE TABLE Agent_Applicant_Connection (
    connection_id       INT IDENTITY(1,1) PRIMARY KEY,
    applicant_id        INT          NOT NULL REFERENCES Applicant(applicant_id),
    agent_id            INT          NOT NULL REFERENCES Travel_Agent(agent_id),
    application_id      INT          NOT NULL REFERENCES Visa_Application(application_id) ON DELETE CASCADE,
    request_date        DATETIME2    NOT NULL DEFAULT GETDATE(),
    is_approved         BIT          NOT NULL DEFAULT 0,
    approved_date       DATETIME2,
    is_active           BIT          NOT NULL DEFAULT 1,
    ended_date          DATETIME2,
    UNIQUE (applicant_id, agent_id, application_id)
);
GO

-- ------------------------------------------------------------
-- Table: Payment
-- ------------------------------------------------------------
CREATE TABLE Payment (
    payment_id      INT IDENTITY(1,1) PRIMARY KEY,
    application_id  INT            NOT NULL REFERENCES Visa_Application(application_id) ON DELETE CASCADE,
    amount          DECIMAL(10,2)  NOT NULL,
    payment_date    DATE           NOT NULL DEFAULT GETDATE(),
    card_number     VARCHAR(19)    NOT NULL,
    expiry_date     VARCHAR(5)     NOT NULL, -- MM/YY
    cvv             VARCHAR(3)     NOT NULL,
    payment_status  VARCHAR(20)    NOT NULL DEFAULT 'Pending'
                                   CHECK (payment_status IN ('Pending','Paid','Failed'))
);
GO

-- ============================================================
--  SECTION 4: NOTIFICATION & COMPLAINT TABLES
-- ============================================================

-- ------------------------------------------------------------
-- Table: Notifications
-- ------------------------------------------------------------
CREATE TABLE Notifications (
    notification_id   INT IDENTITY(1,1) PRIMARY KEY,
    receiver_id       INT          NOT NULL REFERENCES Users(user_id),
    sender_id         INT          REFERENCES Users(user_id),
    notification_type VARCHAR(50)  NOT NULL
        CHECK (notification_type IN (
            'UPDATE_REQUEST',
            'UPDATE_ALLOWED',
            'WORK_REQUEST',
            'WORK_APPROVED',
            'COMPLAINT',
            'BLOCK_REQUEST',
            'UNBLOCK',
            'APPLICATION_RESULT',
            'PAYMENT_DUE',
            'APPOINTMENT_REMINDER'
        )),
    title             VARCHAR(100) NOT NULL,
    message           VARCHAR(500) NOT NULL,
    reference_id      INT,
    is_read           BIT          NOT NULL DEFAULT 0,
    created_at        DATETIME2    NOT NULL DEFAULT GETDATE()
);
GO

-- ============================================================
--  SECTION 5: HISTORY & BLACKLIST TABLES
-- ============================================================

-- ------------------------------------------------------------
-- Table: Applicants_History
-- ------------------------------------------------------------
CREATE TABLE Applicants_History (
    history_id            INT IDENTITY(1,1) PRIMARY KEY,
    application_id        INT          NOT NULL REFERENCES Visa_Application(application_id) ON DELETE CASCADE,
    applicant_id          INT          NOT NULL REFERENCES Applicant(applicant_id),
    agent_id              INT          REFERENCES Travel_Agent(agent_id),
    visa_type_id          INT          NOT NULL REFERENCES Visa_Type(visa_type_id),
    country_id            INT          NOT NULL REFERENCES Country(country_id),
    application_date      DATETIME2    NOT NULL,
    intended_travel_date  DATE         NOT NULL,
    final_status          VARCHAR(30)  NOT NULL CHECK (final_status IN ('APPROVED','REJECTED','WITHDRAWN')),
    remarks               VARCHAR(MAX),
    payment_amount        DECIMAL(10,2),
    payment_method        VARCHAR(30),
    decision_date         DATETIME2,
    recorded_at           DATETIME2    NOT NULL DEFAULT GETDATE()
);
GO

-- ------------------------------------------------------------
-- Table: Blacklisted_Applicants  (covers agents + applicants)
-- ------------------------------------------------------------

CREATE TABLE Blacklisted_Applicants (
    blacklist_id INT IDENTITY(1,1) PRIMARY KEY,
    applicant_id INT NOT NULL,
    agent_id INT,       
    admin_id INT NOT NULL, 
    reason VARCHAR(500),
    created_at DATETIME DEFAULT GETDATE(),

    CONSTRAINT FK_MinBlacklist_App FOREIGN KEY (applicant_id) REFERENCES Applicant(applicant_id)
);
GO

-- ------------------------------------------------------------
-- Table: Pending_Registrations (For Admin Approval Workflow)
-- ------------------------------------------------------------
CREATE TABLE Pending_Registrations (
    reg_id          INT IDENTITY(1,1) PRIMARY KEY,
    role            VARCHAR(20)  NOT NULL CHECK (role IN ('applicant','agent')),
    username        VARCHAR(50)  NOT NULL UNIQUE,
    email           VARCHAR(100) NOT NULL UNIQUE,
    password_hash   VARCHAR(255) NOT NULL,
    first_name      VARCHAR(50)  NOT NULL,
    last_name       VARCHAR(50)  NOT NULL,
    
    -- Applicant/Agent Specific Info
    cnic            VARCHAR(15),
    passport_no     VARCHAR(20),
    date_of_birth   DATE,
    gender          VARCHAR(10),
    phone           VARCHAR(20),
    address         VARCHAR(255),
    
    status          VARCHAR(20)  DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'REJECTED')),
    rejection_note  VARCHAR(500),
    created_at      DATETIME2    DEFAULT GETDATE()
);
GO

--=======================================================================
--                               TRIGGERS
--=======================================================================

-- TRIGGER 1: Handles Login status
-- Fired when the backend updates 'last_login'
CREATE TRIGGER trg_SetOnline
ON Users
AFTER UPDATE
AS
BEGIN
    -- Check if last_login was updated
    IF UPDATE(last_login)
    BEGIN
        UPDATE Users
        SET is_active = 1
        FROM Users
        INNER JOIN inserted i ON Users.user_id = i.user_id;
    END
END;
GO

-- TRIGGER 2: Handles Logout status
-- Fired when the backend sets is_active to 0
CREATE TRIGGER trg_SetOffline
ON Users
AFTER UPDATE
AS
BEGIN
    -- This trigger can now be used for logging or side-effects 
    -- since the column is updated directly by the backend now
    IF UPDATE(is_active)
    BEGIN
        PRINT 'User status changed.';
    END
END;
GO

-- TRIGGER 3: Notify Applicant when an application is deleted
CREATE TRIGGER trg_NotifyApplicantOnDelete
ON Visa_Application
AFTER DELETE
AS
BEGIN
    BEGIN TRANSACTION;
    SET NOCOUNT ON;
    INSERT INTO Notifications (receiver_id, sender_id, notification_type, title, message, reference_id)
    SELECT 
        u.user_id, 
        (SELECT user_id FROM Travel_Agent WHERE agent_id = d.agent_id),
        'APPLICATION_RESULT',
        'Application Removed',
        'Your application for ' + vt.visa_name + ' has been removed by the agent.',
        NULL
    FROM deleted d
    JOIN Applicant a ON d.applicant_id = a.applicant_id
    JOIN Users u ON a.user_id = u.user_id
    JOIN Visa_Type vt ON d.visa_type_id = vt.visa_type_id
    WHERE d.agent_id IS NOT NULL;
    COMMIT TRANSACTION;
END;
GO

-- TRIGGER 4: Notify Agent when an applicant deletes/withdraws
CREATE TRIGGER trg_NotifyAgentOnDelete
ON Visa_Application
AFTER DELETE
AS
BEGIN
    BEGIN TRANSACTION;
    SET NOCOUNT ON;
    INSERT INTO Notifications (receiver_id, sender_id, notification_type, title, message, reference_id)
    SELECT 
        u.user_id, 
        (SELECT user_id FROM Applicant WHERE applicant_id = d.applicant_id),
        'WORK_REQUEST',
        'Application Withdrawn',
        'The applicant has withdrawn their request for ' + vt.visa_name + '.',
        NULL
    FROM deleted d
    JOIN Travel_Agent ta ON d.agent_id = ta.agent_id
    JOIN Users u ON ta.user_id = u.user_id
    JOIN Visa_Type vt ON d.visa_type_id = vt.visa_type_id
    WHERE d.agent_id IS NOT NULL;
    COMMIT TRANSACTION;
END;
GO

-- TRIGGER 5: Force Logout when a user is blocked
CREATE TRIGGER trg_ForceLogoutOnBlock
ON Users
AFTER UPDATE
AS
BEGIN
    IF UPDATE(is_blocked)
    BEGIN
        UPDATE Users
        SET is_active = 0
        FROM Users u
        INNER JOIN inserted i ON u.user_id = i.user_id
        WHERE i.is_blocked = 1;
    END
END;
GO

-- TRIGGER 6: Automatically delete all visa applications and notify agents when a user is blacklisted
CREATE TRIGGER trg_CleanupApplicationsOnBlock
ON Blacklisted_Applicants
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRANSACTION;

    -- 1. Notify Agents associated with this applicant
    -- We join inserted -> Visa_Application -> Travel_Agent -> Users
    INSERT INTO Notifications (receiver_id, sender_id, notification_type, title, message)
    SELECT DISTINCT
        ta.user_id,
        (SELECT TOP 1 admin_id FROM inserted), -- The Admin who performed the block
        'BLOCK_REQUEST', -- Reuse icon for security alerts
        'Security Alert: Applicant Blacklisted',
        'Applicant ' + a.first_name + ' ' + a.last_name + ' has been blacklisted by the Admin and removed from your dashboard.'
    FROM inserted i
    JOIN Visa_Application va ON i.applicant_id = va.applicant_id
    JOIN Travel_Agent ta ON va.agent_id = ta.agent_id
    JOIN Applicant a ON i.applicant_id = a.applicant_id;
    
    -- 2. Delete all visa applications belonging to the blacklisted applicant
    -- This will cascade to Agent_Applicant_Connection, Payments, etc.
    DELETE FROM Visa_Application 
    WHERE applicant_id IN (SELECT applicant_id FROM inserted);

    PRINT 'Agents notified and active applications for blacklisted user have been purged.';
    COMMIT TRANSACTION;
END;
GO

-- TRIGGER 7: Automatically notify new Agents to update their profile
CREATE TRIGGER trg_OnboardingNotification
ON Travel_Agent
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- 1. Initialize the profile record for the new agent
    -- (This avoids 'NULL' profile issues in the dashboard)
    INSERT INTO Agent_Profile (agent_id, rating, total_ratings, hourly_fee, experience_years, bio)
    SELECT agent_id, 0.00, 0, 0.00, 0, NULL FROM inserted;

    -- 2. Send the "UPDATE PROFILE" notification
    INSERT INTO Notifications (receiver_id, sender_id, notification_type, title, message)
    SELECT 
        user_id,
        1, -- System/Admin sender
        'UPDATE_REQUEST',
        'Profile Setup Required',
        '{"applicant": "SYSTEM ADMINISTRATION", "reason": "Please finalize your professional portfolio. A complete profile is required to authorize the receipt and processing of visa applications."}'
    FROM inserted;
END;
GO

-- ============================================================
--  SECTION 7: SAMPLE DATA
-- ============================================================

-- ─── Countries ───────────────────────────────────────────────
INSERT INTO Country (country_name, country_code) VALUES
('Saudi Arabia',         'SA'),
('United Arab Emirates', 'AE'),
('United Kingdom',       'GB'),
('United States',        'US'),
('China',                'CN'),
('Turkey',               'TR'),
('Canada',               'CA'),
('Australia',            'AU'),
('Germany',              'DE'),
('Malaysia',             'MY');
GO

INSERT INTO Visa_Type (visa_name, category, duration_days, base_fee, description) VALUES
('Work Visa',         'Work',      365,  250.00, 'Employment and work permit visa'),
('Short Work Visa',   'Work',       90,  150.00, 'Short-term contract work visa'),
('Tourist Visa',      'Travel',     30,   60.00, 'Standard tourist and leisure visa'),
('Visit Visa',        'Travel',     90,   80.00, 'Extended visit visa for family or friends'),
('Student Visa',      'Study',     365,  200.00, 'Full-time study and university visa'),
('Short Course Visa', 'Study',      90,  120.00, 'Short course or language school visa'),
('Transit Visa',      'Transit',     3,   30.00, 'Airport or land border transit visa'),
('Family Visa',       'Family',    365,  180.00, 'Family reunification or dependent visa'),
('Medical Visa',      'Medical',    30,  100.00, 'Visa for medical treatment abroad'),
('Business Visa',     'Business',   30,   90.00, 'Short-term business meetings and conferences'),
('PR / Long Stay',    'Work',     1825,  600.00, 'Permanent residence or long-stay permit');
GO

CREATE OR ALTER PROCEDURE sp_DeleteApplication
    @ApplicationID INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ApplicantID INT;
    DECLARE @AgentID INT;

    BEGIN TRANSACTION;
    BEGIN TRY
        -- 1. Security Check: Block deletion if already paid
        IF EXISTS (SELECT 1 FROM Payment WHERE application_id = @ApplicationID AND payment_status = 'Paid')
        BEGIN
            RAISERROR('SECURITY VIOLATION: Cannot delete application with a verified payment.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- 2. Grab IDs for connection cleanup
        SELECT @ApplicantID = applicant_id, @AgentID = agent_id 
        FROM Visa_Application 
        WHERE application_id = @ApplicationID;

        -- 3. Cleanup related notifications
        DELETE FROM Notifications WHERE reference_id = @ApplicationID;

        -- 4. Delete the Application (Cascade will handle Payment, History, etc.)
        DELETE FROM Visa_Application WHERE application_id = @ApplicationID;

        -- 5. Cleanup Agent/Applicant connection if no other apps exist
        IF @ApplicantID IS NOT NULL AND @AgentID IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM Visa_Application WHERE applicant_id = @ApplicantID AND agent_id = @AgentID)
            BEGIN
                DELETE FROM Agent_Applicant_Connection 
                WHERE applicant_id = @ApplicantID AND agent_id = @AgentID;
            END
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- ============================================================
--  SECTION 8: INITIAL SEED DATA (Test Accounts)
-- ============================================================
-- 1. Insert Initial Users
-- NOTE: Use your specific bcrypt hashes here
INSERT INTO Users (username, email, password_hash, role, is_active) VALUES
('Shery', 'sheryadmin@gmail.com', '$2b$10$0UwYMmbrJ.DW5SldI/T9ZuhviGMq0oI8nLeDruPFL6fDA6gWmxWLu', 'admin', 1),
('Aqsa', 'aqsa@gmail.com','$2b$10$2T9ukPws7mfHxDdncfL.3OojNLd4vnoOdSeEU8n0InkTr2NfKwWWK', 'applicant', 0),
('Sharjeel',  'sharjeel@gmail.com','$2b$10$IBhtyvfP2wYNV2gztgdhwOF0CjaxrZrzHw3HsvQc.NzCc4Q3p/1kO',  'agent', 0),
('Awais', 'awais@gmail.com','$2b$10$HQ2ghKyR4uSHA.97Nt6o7Opz9QL6QeNCI5Gq2..p0fm1GqKQ7AJEq', 'applicant', 0);
GO

INSERT INTO Admin (user_id, first_name, last_name, email) VALUES
(1, 'Shery', 'Admin', 'sheryadmin@gmail.com');
GO

INSERT INTO Applicant (user_id, first_name, last_name, cnic, passport_no, date_of_birth, gender, phone, email, address)
VALUES
(2, 'Aqsa', 'Khan', '3520012345678', 'AK1234567', '2005-02-02', 'Female', '03244567893', 'aqsa@gmail.com', 'Lahore'),
(4, 'Awais', 'Waheed', '3520023456789', 'AW1234567', '2003-02-02', 'Male', '03245672345', 'awais@gmail.com', 'Lahore');
GO

INSERT INTO Travel_Agent (user_id, first_name, last_name, email, assigned_country) VALUES
(3, 'Sharjeel', 'Shahid', 'sharjeel@gmail.com', 1); -- Saudi Arabia
GO

EXEC sp_msforeachtable 'ENABLE TRIGGER ALL ON ?'
GO

-- ============================================================
--  VERIFICATION QUERIES
-- ============================================================
PRINT '=========================================';
PRINT ' VMS Database Setup Complete — Bismillah';
PRINT '=========================================';

SELECT 'Users'                      AS TableName, COUNT(*) AS Rows FROM Users                      UNION ALL
SELECT 'Applicant',                               COUNT(*)         FROM Applicant                  UNION ALL
SELECT 'Travel_Agent',                            COUNT(*)         FROM Travel_Agent               UNION ALL
SELECT 'Agent_Profile',                           COUNT(*)         FROM Agent_Profile              UNION ALL
SELECT 'Admin',                                   COUNT(*)         FROM Admin                      UNION ALL
SELECT 'Country',                                 COUNT(*)         FROM Country                    UNION ALL
SELECT 'Visa_Type',                               COUNT(*)         FROM Visa_Type                  UNION ALL
SELECT 'Visa_Application',                        COUNT(*)         FROM Visa_Application           UNION ALL
SELECT 'Agent_Applicant_Connection',              COUNT(*)         FROM Agent_Applicant_Connection UNION ALL
SELECT 'Payment',                                 COUNT(*)         FROM Payment                    UNION ALL
SELECT 'Notifications',                           COUNT(*)         FROM Notifications              UNION ALL
SELECT 'Applicants_History',                      COUNT(*)         FROM Applicants_History         UNION ALL
SELECT 'Blacklisted_Applicants',                  COUNT(*)         FROM Blacklisted_Applicants;
GO