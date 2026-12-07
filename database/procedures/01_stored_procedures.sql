-- ============================================================================
-- Group 67 - PUSL2019 Information Management & Retrieval
-- Member 5: Advanced Database Features - Stored Procedures (5)
-- Target DBMS: Azure SQL Database / Microsoft SQL Server (AIFreelancingDB)
-- Note: Do NOT include USE AIFreelancingDB; when executing on Azure SQL.
-- ============================================================================

-- 1. Submit a new Proposal with validation
CREATE OR ALTER PROCEDURE dbo.usp_SubmitProposal
    @FreelancerID INT,
    @ProjectID INT,
    @BidAmount DECIMAL(12,2),
    @ProposalText NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    IF @BidAmount IS NULL OR @BidAmount <= 0
        THROW 50101, 'BidAmount must be greater than zero.', 1;

    IF @ProposalText IS NULL OR LTRIM(RTRIM(@ProposalText)) = N''
        THROW 50102, 'ProposalText cannot be empty.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Freelancer WHERE FreelancerID = @FreelancerID)
        THROW 50103, 'Freelancer not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Freelancer WHERE FreelancerID = @FreelancerID AND ProfileStatus = 'Active')
        THROW 50104, 'Only Active freelancers can submit proposals.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Project WHERE ProjectID = @ProjectID)
        THROW 50105, 'Project not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Project WHERE ProjectID = @ProjectID AND Status = 'Open')
        THROW 50106, 'Proposals can only be submitted for Open projects.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Proposal WHERE FreelancerID = @FreelancerID AND ProjectID = @ProjectID)
        THROW 50107, 'This freelancer has already submitted a proposal for this project.', 1;

    INSERT INTO dbo.Proposal (FreelancerID, ProjectID, BidAmount, ProposalText, Status)
    VALUES (@FreelancerID, @ProjectID, @BidAmount, @ProposalText, 'Pending');

    DECLARE @NewProposalID INT = SCOPE_IDENTITY();

    SELECT
        p.ProposalID,
        p.FreelancerID,
        f.FullName AS FreelancerName,
        p.ProjectID,
        pr.Title AS ProjectTitle,
        p.BidAmount,
        p.Status,
        p.SubmittedDate
    FROM dbo.Proposal p
    INNER JOIN dbo.Freelancer f ON p.FreelancerID = f.FreelancerID
    INNER JOIN dbo.Project pr ON p.ProjectID = pr.ProjectID
    WHERE p.ProposalID = @NewProposalID;
END;
GO

-- 2. Accept a Proposal, reject competing Pending proposals, and create Assignment
CREATE OR ALTER PROCEDURE dbo.usp_AcceptProposalAndCreateAssignment
    @ProposalID INT,
    @StartDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ProjectID INT;
    DECLARE @BidAmount DECIMAL(12,2);
    DECLARE @ProposalStatus VARCHAR(20);
    DECLARE @ProjectStatus VARCHAR(20);
    DECLARE @EffectiveStartDate DATE = COALESCE(@StartDate, CAST(SYSDATETIME() AS DATE));

    SELECT
        @ProjectID = prop.ProjectID,
        @BidAmount = prop.BidAmount,
        @ProposalStatus = prop.Status,
        @ProjectStatus = pr.Status
    FROM dbo.Proposal prop
    INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
    WHERE prop.ProposalID = @ProposalID;

    IF @ProjectID IS NULL
        THROW 50201, 'Proposal not found.', 1;

    IF @ProposalStatus <> 'Pending'
        THROW 50202, 'Only Pending proposals can be accepted.', 1;

    IF @ProjectStatus <> 'Open'
        THROW 50203, 'The target Project is not Open.', 1;

    IF EXISTS (
        SELECT 1
        FROM dbo.Assignment a
        INNER JOIN dbo.Proposal p ON a.ProposalID = p.ProposalID
        WHERE p.ProjectID = @ProjectID
          AND a.Status <> 'Cancelled'
    )
        THROW 50204, 'This Project already has an active or completed Assignment.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Accept the chosen proposal
        UPDATE dbo.Proposal
        SET Status = 'Accepted'
        WHERE ProposalID = @ProposalID;

        -- Reject other pending proposals on the same project
        UPDATE dbo.Proposal
        SET Status = 'Rejected'
        WHERE ProjectID = @ProjectID
          AND ProposalID <> @ProposalID
          AND Status = 'Pending';

        -- Create the Assignment (trg_Assignment_SyncProjectStatus updates Project.Status to 'In Progress')
        INSERT INTO dbo.Assignment (ProposalID, AgreedAmount, StartDate, Status)
        VALUES (@ProposalID, @BidAmount, @EffectiveStartDate, 'Active');

        DECLARE @NewAssignmentID INT = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT
            a.AssignmentID,
            a.ProposalID,
            pr.ProjectID,
            pr.Title AS ProjectTitle,
            pr.Status AS ProjectStatus,
            prop.FreelancerID,
            f.FullName AS FreelancerName,
            a.AgreedAmount,
            dbo.fn_CalculateServiceFee(a.AgreedAmount, 0.1000) AS EstimatedServiceFee,
            dbo.fn_CalculateFreelancerNetPayout(a.AgreedAmount, 0.1000) AS EstimatedNetPayout,
            a.StartDate,
            a.Status AS AssignmentStatus
        FROM dbo.Assignment a
        INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
        INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
        INNER JOIN dbo.Freelancer f ON prop.FreelancerID = f.FreelancerID
        WHERE a.AssignmentID = @NewAssignmentID;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- 3. Record a Payment and return updated remaining balance
CREATE OR ALTER PROCEDURE dbo.usp_RecordPayment
    @AssignmentID INT,
    @Amount DECIMAL(12,2),
    @PaymentMethod VARCHAR(30),
    @Status VARCHAR(20) = 'Successful',
    @TransactionRef NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AgreedAmount DECIMAL(12,2);
    DECLARE @AssignmentStatus VARCHAR(20);
    DECLARE @ProjectID INT;
    DECLARE @PaidSoFar DECIMAL(12,2);

    SELECT
        @AgreedAmount = a.AgreedAmount,
        @AssignmentStatus = a.Status,
        @ProjectID = prop.ProjectID
    FROM dbo.Assignment a
    INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
    WHERE a.AssignmentID = @AssignmentID;

    IF @AgreedAmount IS NULL
        THROW 50301, 'Assignment not found.', 1;

    IF @AssignmentStatus = 'Cancelled'
        THROW 50302, 'Cannot record payment for a Cancelled assignment.', 1;

    IF @Amount IS NULL OR @Amount <= 0
        THROW 50303, 'Payment Amount must be greater than zero.', 1;

    IF @Status NOT IN ('Pending', 'Successful', 'Failed', 'Refunded')
        THROW 50304, 'Invalid Payment Status.', 1;

    IF @Status = 'Successful'
    BEGIN
        SELECT @PaidSoFar = COALESCE(SUM(Amount), 0.00)
        FROM dbo.Payment
        WHERE AssignmentID = @AssignmentID
          AND Status = 'Successful';

        IF (@PaidSoFar + @Amount) > @AgreedAmount
            THROW 50305, 'Payment rejected: Amount exceeds remaining balance on Assignment.', 1;
    END

    DECLARE @PaymentDate DATETIME2 = CASE WHEN @Status = 'Successful' THEN SYSDATETIME() ELSE NULL END;

    INSERT INTO dbo.Payment (AssignmentID, Amount, PaymentDate, Status, PaymentMethod, TransactionRef)
    VALUES (@AssignmentID, @Amount, @PaymentDate, @Status, @PaymentMethod, @TransactionRef);

    DECLARE @NewPaymentID INT = SCOPE_IDENTITY();

    SELECT
        pay.PaymentID,
        pay.AssignmentID,
        @ProjectID AS ProjectID,
        pay.Amount,
        pay.Status,
        pay.PaymentMethod,
        pay.TransactionRef,
        pay.PaymentDate,
        dbo.fn_GetProjectRemainingBalance(@ProjectID) AS RemainingProjectBalance
    FROM dbo.Payment pay
    WHERE pay.PaymentID = @NewPaymentID;
END;
GO

-- 4. Complete an Active Assignment (and sync parent Project to Completed)
CREATE OR ALTER PROCEDURE dbo.usp_CompleteAssignment
    @AssignmentID INT,
    @EndDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @StartDate DATE;
    DECLARE @CurrentStatus VARCHAR(20);
    DECLARE @ProjectID INT;
    DECLARE @EffectiveEndDate DATE = COALESCE(@EndDate, CAST(SYSDATETIME() AS DATE));

    SELECT
        @StartDate = a.StartDate,
        @CurrentStatus = a.Status,
        @ProjectID = prop.ProjectID
    FROM dbo.Assignment a
    INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
    WHERE a.AssignmentID = @AssignmentID;

    IF @CurrentStatus IS NULL
        THROW 50401, 'Assignment not found.', 1;

    IF @CurrentStatus <> 'Active'
        THROW 50402, 'Only Active assignments can be completed.', 1;

    IF @EffectiveEndDate < @StartDate
        THROW 50403, 'EndDate cannot be earlier than StartDate.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- trg_Assignment_SyncProjectStatus also syncs Project.Status = 'Completed'
        UPDATE dbo.Assignment
        SET Status = 'Completed',
            EndDate = @EffectiveEndDate
        WHERE AssignmentID = @AssignmentID;

        COMMIT TRANSACTION;

        SELECT
            a.AssignmentID,
            pr.ProjectID,
            pr.Title AS ProjectTitle,
            pr.Status AS ProjectStatus,
            a.Status AS AssignmentStatus,
            a.StartDate,
            a.EndDate,
            a.AgreedAmount,
            dbo.fn_CalculateServiceFee(a.AgreedAmount, 0.1000) AS ServiceFee,
            dbo.fn_CalculateFreelancerNetPayout(a.AgreedAmount, 0.1000) AS FreelancerNetPayout,
            dbo.fn_GetProjectRemainingBalance(pr.ProjectID) AS RemainingBalance
        FROM dbo.Assignment a
        INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
        INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
        WHERE a.AssignmentID = @AssignmentID;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- 5. Search & Rank Matching Active Freelancers for a given Project
CREATE OR ALTER PROCEDURE dbo.usp_SearchMatchingFreelancersForProject
    @ProjectID INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ServiceID INT;
    DECLARE @RequiredSkillCount INT;

    SELECT @ServiceID = ServiceID
    FROM dbo.Project
    WHERE ProjectID = @ProjectID;

    IF @ServiceID IS NULL
        THROW 50501, 'Project not found.', 1;

    SELECT @RequiredSkillCount = COUNT(*)
    FROM dbo.Project_Skill
    WHERE ProjectID = @ProjectID;

    SELECT
        f.FreelancerID,
        f.FullName AS FreelancerName,
        f.Email,
        f.HourlyRate,
        CASE WHEN fsrv.ServiceID IS NOT NULL THEN 'Yes' ELSE 'No' END AS OffersProjectService,
        COUNT(DISTINCT ps.SkillID) AS MatchedSkillCount,
        @RequiredSkillCount AS TotalRequiredSkills,
        COALESCE(
            STRING_AGG(CASE WHEN sk.SkillName IS NOT NULL
                            THEN CONCAT(sk.SkillName, ' (', fsk.ProficiencyLevel, ')') END, ', ')
            WITHIN GROUP (ORDER BY sk.SkillName),
            'None'
        ) AS MatchedSkills,
        dbo.fn_GetFreelancerAvgRating(f.FreelancerID) AS AvgClientRating
    FROM dbo.Freelancer f
    LEFT JOIN dbo.Freelancer_Service fsrv
        ON f.FreelancerID = fsrv.FreelancerID
       AND fsrv.ServiceID = @ServiceID
    LEFT JOIN dbo.Freelancer_Skill fsk
        ON f.FreelancerID = fsk.FreelancerID
    LEFT JOIN dbo.Project_Skill ps
        ON ps.ProjectID = @ProjectID
       AND fsk.SkillID = ps.SkillID
    LEFT JOIN dbo.AI_Skill sk
        ON ps.SkillID = sk.SkillID
    WHERE f.ProfileStatus = 'Active'
      AND (fsrv.ServiceID IS NOT NULL OR ps.SkillID IS NOT NULL)
    GROUP BY
        f.FreelancerID,
        f.FullName,
        f.Email,
        f.HourlyRate,
        fsrv.ServiceID
    ORDER BY
        COUNT(DISTINCT ps.SkillID) DESC,
        CASE WHEN fsrv.ServiceID IS NOT NULL THEN 1 ELSE 0 END DESC,
        COALESCE(dbo.fn_GetFreelancerAvgRating(f.FreelancerID), 0) DESC,
        f.HourlyRate ASC;
END;
GO
