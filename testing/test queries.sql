EXEC dbo.usp_SearchMatchingFreelancersForProject @ProjectID = 11;
EXEC dbo.usp_SearchMatchingFreelancersForProject @ProjectID = 12;
GO

BEGIN TRANSACTION;

    EXEC dbo.usp_SubmitProposal
        @FreelancerID = 4,
        @ProjectID = 11,
        @BidAmount = 310000.00,
        @ProposalText = N'Test LLM summarisation pipeline.';

    DECLARE @TestProposalID INT;
    SELECT @TestProposalID = ProposalID
    FROM dbo.Proposal
    WHERE FreelancerID = 4 AND ProjectID = 11;

    EXEC dbo.usp_AcceptProposalAndCreateAssignment
        @ProposalID = @TestProposalID,
        @StartDate = '2026-12-07';

    DECLARE @TestAssignmentID INT;
    SELECT @TestAssignmentID = AssignmentID
    FROM dbo.Assignment
    WHERE ProposalID = @TestProposalID;

    EXEC dbo.usp_RecordPayment
        @AssignmentID = @TestAssignmentID,
        @Amount = 155000.00,
        @PaymentMethod = 'Bank Transfer',
        @Status = 'Successful',
        @TransactionRef = 'TXN-TEST-01';

    EXEC dbo.usp_CompleteAssignment
        @AssignmentID = @TestAssignmentID,
        @EndDate = '2026-12-08';

    INSERT INTO dbo.Review (AssignmentID, ReviewerRole, Rating, Comment)
    VALUES (@TestAssignmentID, 'Client', 5, N'Great test delivery.');

    SELECT AssignmentID, ReviewerRole, Rating, Comment
    FROM dbo.Review
    WHERE AssignmentID = @TestAssignmentID;

ROLLBACK TRANSACTION;
GO

BEGIN TRY
    INSERT INTO dbo.Proposal (FreelancerID, ProjectID, BidAmount, ProposalText)
    VALUES (10, 11, 200000.00, N'Should fail because Freelancer 10 is Inactive.');
END TRY
BEGIN CATCH
    SELECT 'Test C1 (Block Inactive Freelancer Proposal)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

BEGIN TRY
    INSERT INTO dbo.Proposal (FreelancerID, ProjectID, BidAmount, ProposalText)
    VALUES (4, 1, 140000.00, N'Should fail because Project 1 is Completed.');
END TRY
BEGIN CATCH
    SELECT 'Test C2 (Block Closed Project Proposal)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

BEGIN TRY
    INSERT INTO dbo.Payment (AssignmentID, Amount, Status, PaymentMethod, TransactionRef)
    VALUES (7, 300000.00, 'Successful', 'Bank Transfer', 'TXN-OVERPAY');
END TRY
BEGIN CATCH
    SELECT 'Test C3 (Block Overpayment)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

BEGIN TRY
    INSERT INTO dbo.Review (AssignmentID, ReviewerRole, Rating, Comment)
    VALUES (7, 'Client', 5, N'Should fail because Assignment 7 is still Active.');
END TRY
BEGIN CATCH
    SELECT 'Test C4 (Block Review on Active Assignment)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO

BEGIN TRY
    DELETE FROM dbo.Project WHERE ProjectID = 1;
END TRY
BEGIN CATCH
    SELECT 'Test C5 (Block Delete Project With Assignment)' AS TestCase, ERROR_NUMBER() AS ErrorNo, ERROR_MESSAGE() AS ErrorMessage;
END CATCH;
GO
