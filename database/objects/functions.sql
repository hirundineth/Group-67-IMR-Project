CREATE OR ALTER FUNCTION dbo.fn_CalculateServiceFee
(
    @Amount DECIMAL(12,2),
    @FeeRate DECIMAL(5,4) = 0.1000
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    IF @Amount IS NULL OR @Amount < 0 OR @FeeRate IS NULL OR @FeeRate < 0
        RETURN 0.00;

    RETURN CAST(ROUND(@Amount * @FeeRate, 2) AS DECIMAL(12,2));
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_CalculateFreelancerNetPayout
(
    @AgreedAmount DECIMAL(12,2),
    @FeeRate DECIMAL(5,4) = 0.1000
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    IF @AgreedAmount IS NULL OR @AgreedAmount < 0
        RETURN 0.00;

    DECLARE @Fee DECIMAL(12,2) = dbo.fn_CalculateServiceFee(@AgreedAmount, @FeeRate);
    DECLARE @Net DECIMAL(12,2) = @AgreedAmount - @Fee;

    RETURN CASE WHEN @Net < 0 THEN 0.00 ELSE CAST(ROUND(@Net, 2) AS DECIMAL(12,2)) END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_GetFreelancerAvgRating
(
    @FreelancerID INT
)
RETURNS DECIMAL(4,2)
AS
BEGIN
    DECLARE @AvgRating DECIMAL(4,2);

    SELECT @AvgRating = CAST(ROUND(AVG(CAST(r.Rating AS FLOAT)), 2) AS DECIMAL(4,2))
    FROM Review r
    INNER JOIN Assignment a ON r.AssignmentID = a.AssignmentID
    INNER JOIN Proposal p ON a.ProposalID = p.ProposalID
    WHERE p.FreelancerID = @FreelancerID
      AND r.ReviewerRole = 'Client';

    RETURN @AvgRating;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_GetProjectRemainingBalance
(
    @ProjectID INT
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @AgreedAmount DECIMAL(12,2) = 0.00;
    DECLARE @PaidAmount DECIMAL(12,2) = 0.00;

    SELECT TOP (1) @AgreedAmount = a.AgreedAmount
    FROM Assignment a
    INNER JOIN Proposal p ON a.ProposalID = p.ProposalID
    WHERE p.ProjectID = @ProjectID
      AND a.Status <> 'Cancelled';

    IF @AgreedAmount = 0.00
        RETURN 0.00;

    SELECT @PaidAmount = COALESCE(SUM(pay.Amount), 0.00)
    FROM Payment pay
    INNER JOIN Assignment a ON pay.AssignmentID = a.AssignmentID
    INNER JOIN Proposal p ON a.ProposalID = p.ProposalID
    WHERE p.ProjectID = @ProjectID
      AND a.Status <> 'Cancelled'
      AND pay.Status = 'Successful';

    DECLARE @Remaining DECIMAL(12,2) = @AgreedAmount - @PaidAmount;
    RETURN CASE WHEN @Remaining < 0 THEN 0.00 ELSE CAST(@Remaining AS DECIMAL(12,2)) END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_EstimateHoursFromAmount
(
    @Amount DECIMAL(12,2),
    @HourlyRate DECIMAL(12,2)
)
RETURNS DECIMAL(10,2)
AS
BEGIN
    IF @Amount IS NULL OR @Amount < 0 OR @HourlyRate IS NULL OR @HourlyRate <= 0
        RETURN 0.00;

    RETURN CAST(ROUND(@Amount / @HourlyRate, 2) AS DECIMAL(10,2));
END;
GO
