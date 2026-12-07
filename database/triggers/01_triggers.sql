-- ============================================================================
-- Group 67 - PUSL2019 Information Management & Retrieval
-- Member 5: Advanced Database Features - Triggers (5)
-- Target DBMS: Azure SQL Database / Microsoft SQL Server (AIFreelancingDB)
-- Note: Do NOT include USE AIFreelancingDB; when executing on Azure SQL.
-- ============================================================================

-- 1. Validate new proposals: Freelancer must be Active and Project must be Open
CREATE OR ALTER TRIGGER dbo.trg_Proposal_ValidateSubmission
ON dbo.Proposal
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Freelancer f ON i.FreelancerID = f.FreelancerID
        INNER JOIN dbo.Project p ON i.ProjectID = p.ProjectID
        WHERE f.ProfileStatus <> 'Active'
           OR p.Status <> 'Open'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Proposal rejected: Freelancer must be Active and Project must have status Open.', 1;
    END
END;
GO

-- 2. Validate Assignment creation & sync Project.Status with Assignment.Status
CREATE OR ALTER TRIGGER dbo.trg_Assignment_SyncProjectStatus
ON dbo.Assignment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- On INSERT, ensure the linked Proposal is Accepted
    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON i.AssignmentID = d.AssignmentID
        INNER JOIN dbo.Proposal prop ON i.ProposalID = prop.ProposalID
        WHERE d.AssignmentID IS NULL
          AND prop.Status <> 'Accepted'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50002, 'Assignment rejected: Linked Proposal must have status Accepted.', 1;
    END

    -- Auto-fill EndDate when an Assignment is marked Completed without an EndDate
    UPDATE a
    SET a.EndDate = CASE
                        WHEN CAST(SYSDATETIME() AS DATE) >= a.StartDate THEN CAST(SYSDATETIME() AS DATE)
                        ELSE a.StartDate
                    END
    FROM dbo.Assignment a
    INNER JOIN inserted i ON a.AssignmentID = i.AssignmentID
    WHERE i.Status = 'Completed'
      AND a.EndDate IS NULL;

    -- Sync Project status to 'In Progress' when Assignment is Active
    UPDATE pr
    SET pr.Status = 'In Progress'
    FROM dbo.Project pr
    INNER JOIN dbo.Proposal prop ON pr.ProjectID = prop.ProjectID
    INNER JOIN inserted i ON prop.ProposalID = i.ProposalID
    WHERE i.Status = 'Active'
      AND pr.Status IN ('Open', 'In Progress');

    -- Sync Project status to 'Completed' when Assignment is Completed
    UPDATE pr
    SET pr.Status = 'Completed'
    FROM dbo.Project pr
    INNER JOIN dbo.Proposal prop ON pr.ProjectID = prop.ProjectID
    INNER JOIN inserted i ON prop.ProposalID = i.ProposalID
    WHERE i.Status = 'Completed'
      AND pr.Status <> 'Completed';
END;
GO

-- 3. Prevent overpayments and auto-fill PaymentDate for Successful payments
CREATE OR ALTER TRIGGER dbo.trg_Payment_ValidateAndAutoTimestamp
ON dbo.Payment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Block payments for Cancelled assignments
    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Assignment a ON i.AssignmentID = a.AssignmentID
        WHERE a.Status = 'Cancelled'
          AND i.Status IN ('Pending', 'Successful')
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50003, 'Payment rejected: Cannot record Pending or Successful payment for a Cancelled assignment.', 1;
    END

    -- Prevent total Successful payments from exceeding Assignment.AgreedAmount
    IF EXISTS (
        SELECT 1
        FROM (
            SELECT DISTINCT AssignmentID
            FROM inserted
            WHERE Status = 'Successful'
        ) affected
        INNER JOIN dbo.Assignment a ON affected.AssignmentID = a.AssignmentID
        CROSS APPLY (
            SELECT COALESCE(SUM(pay.Amount), 0.00) AS TotalPaid
            FROM dbo.Payment pay
            WHERE pay.AssignmentID = a.AssignmentID
              AND pay.Status = 'Successful'
        ) totals
        WHERE totals.TotalPaid > a.AgreedAmount
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50004, 'Payment rejected: Total Successful payments cannot exceed the Assignment AgreedAmount.', 1;
    END

    -- Auto-set PaymentDate when marked Successful without a date
    UPDATE pay
    SET pay.PaymentDate = SYSDATETIME()
    FROM dbo.Payment pay
    INNER JOIN inserted i ON pay.PaymentID = i.PaymentID
    WHERE i.Status = 'Successful'
      AND pay.PaymentDate IS NULL;
END;
GO

-- 4. Allow Reviews only for Completed Assignments
CREATE OR ALTER TRIGGER dbo.trg_Review_RequireCompletedAssignment
ON dbo.Review
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Assignment a ON i.AssignmentID = a.AssignmentID
        WHERE a.Status <> 'Completed'
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50005, 'Review rejected: Reviews can only be submitted for Completed assignments.', 1;
    END
END;
GO

-- 5. Protect Projects that already have Assignments from accidental deletion
CREATE OR ALTER TRIGGER dbo.trg_Project_PreventDeleteWithAssignments
ON dbo.Project
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN dbo.Proposal prop ON d.ProjectID = prop.ProjectID
        INNER JOIN dbo.Assignment a ON prop.ProposalID = a.ProposalID
    )
    BEGIN
        DECLARE @ErrMsg NVARCHAR(200) = N'Delete blocked: Cannot delete a Project that already has an Assignment.';
        THROW 50006, @ErrMsg, 1;
    END

    DELETE pr
    FROM dbo.Project_Requirement pr
    INNER JOIN deleted d ON pr.ProjectID = d.ProjectID;

    DELETE ps
    FROM dbo.Project_Skill ps
    INNER JOIN deleted d ON ps.ProjectID = d.ProjectID;

    DELETE prop
    FROM dbo.Proposal prop
    INNER JOIN deleted d ON prop.ProjectID = d.ProjectID;

    DELETE p
    FROM dbo.Project p
    INNER JOIN deleted d ON p.ProjectID = d.ProjectID;
END;
GO
