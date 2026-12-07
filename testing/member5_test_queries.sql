-- ============================================================================
-- Group 67 - PUSL2019 Information Management & Retrieval
-- Member 5: Safe Verification & Test Queries for Triggers, Procedures, Reports
-- Note: Valid write tests use BEGIN TRAN ... ROLLBACK so shared Azure data
--       stays clean. Invalid tests verify trigger/procedure error blocking.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- PART A: Test Stored Procedure 5 (Read-Only) - Matching Freelancers
-- ----------------------------------------------------------------------------
EXEC dbo.usp_SearchMatchingFreelancersForProject @ProjectID = 11;
EXEC dbo.usp_SearchMatchingFreelancersForProject @ProjectID = 12;
GO

-- ----------------------------------------------------------------------------
-- PART B: Valid Workflow Test (Rolled Back cleanly so live data is unchanged)
-- Tests: usp_SubmitProposal -> usp_AcceptProposalAndCreateAssignment
--        -> usp_RecordPayment -> usp_CompleteAssignment
--        + Triggers: trg_Proposal_ValidateSubmission, trg_Assignment_SyncProjectStatus,
--                    trg_Payment_ValidateAndAutoTimestamp
-- ----------------------------------------------------------------------------
BEGIN TRANSACTION;

    -- 1. Freelancer 4 (Active) submits a proposal on Open Project 11
    EXEC dbo.usp_SubmitProposal
        @FreelancerID = 4,
        @ProjectID = 11,
        @BidAmount = 310000.00,
        @ProposalText = N'Test LLM summarisation pipeline.';

    DECLARE @TestProposalID INT;
    SELECT @TestProposalID = ProposalID
    FROM dbo.Proposal
    WHERE FreelancerID = 4 AND ProjectID = 11;

    -- 2. Accept that proposal and create an Assignment (syncs Project 11 -> In Progress)
    EXEC dbo.usp_AcceptProposalAndCreateAssignment
        @ProposalID = @TestProposalID,
        @StartDate = '2026-12-07';

    DECLARE @TestAssignmentID INT;
    SELECT @TestAssignmentID = AssignmentID
    FROM dbo.Assignment
    WHERE ProposalID = @TestProposalID;

    -- 3. Record a milestone payment
    EXEC dbo.usp_RecordPayment
        @AssignmentID = @TestAssignmentID,
        @Amount = 155000.00,
        @PaymentMethod = 'Bank Transfer',
        @Status = 'Successful',
        @TransactionRef = 'TXN-TEST-01';

    -- 4. Complete the assignment (syncs Project 11 -> Completed)
    EXEC dbo.usp_CompleteAssignment
        @AssignmentID = @TestAssignmentID,
        @EndDate = '2026-12-08';

    -- 5. Submit a Review on the newly Completed assignment (allowed by trigger)
    INSERT INTO dbo.Review (AssignmentID, ReviewerRole, Rating, Comment)
    VALUES (@TestAssignmentID, 'Client', 5, N'Great test delivery.');

    SELECT AssignmentID, ReviewerRole, Rating, Comment
    FROM dbo.Review
    WHERE AssignmentID = @TestAssignmentID;

ROLLBACK TRANSACTION;
GO

-- ----------------------------------------------------------------------------
-- PART C: Negative / Validation Tests (Each MUST fail with custom error)
-- Run one by one or all together; TRY/CATCH catches & prints expected errors.
-- ----------------------------------------------------------------------------

-- Test C1: Inactive Freelancer (10) submitting a proposal (blocked by SP / trigger)
BEGIN TRY
    INSERT INTO dbo.Proposal (FreelancerID, ProjectID, BidAmount, ProposalText)
    VALUES (10, 11, 200000.00, N'Should fail because Freelancer 10 is Inactive.');
END TRY
BEGIN CATCH
    SELECT 'Test C1 (Block Inactive Freelancer Proposal)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

-- Test C2: Proposal for a Completed Project (1) (blocked by trigger)
BEGIN TRY
    INSERT INTO dbo.Proposal (FreelancerID, ProjectID, BidAmount, ProposalText)
    VALUES (4, 1, 140000.00, N'Should fail because Project 1 is Completed.');
END TRY
BEGIN CATCH
    SELECT 'Test C2 (Block Closed Project Proposal)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

-- Test C3: Overpayment on Active Assignment 7 (AgreedAmount=480000, Paid=240000; paying 300000 exceeds)
BEGIN TRY
    INSERT INTO dbo.Payment (AssignmentID, Amount, Status, PaymentMethod, TransactionRef)
    VALUES (7, 300000.00, 'Successful', 'Bank Transfer', 'TXN-OVERPAY');
END TRY
BEGIN CATCH
    SELECT 'Test C3 (Block Overpayment)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

-- Test C4: Review on Active Assignment 7 (blocked because Assignment 7 is not Completed)
BEGIN TRY
    INSERT INTO dbo.Review (AssignmentID, ReviewerRole, Rating, Comment)
    VALUES (7, 'Client', 5, N'Should fail because Assignment 7 is still Active.');
END TRY
BEGIN CATCH
    SELECT 'Test C4 (Block Review on Active Assignment)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

-- Test C5: Delete Project 1 that has an Assignment (blocked by INSTEAD OF DELETE trigger)
BEGIN TRY
    DELETE FROM dbo.Project WHERE ProjectID = 1;
END TRY
BEGIN CATCH
    SELECT 'Test C5 (Block Delete Project With Assignment)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO
