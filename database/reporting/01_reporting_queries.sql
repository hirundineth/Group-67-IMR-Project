-- ============================================================================
-- Group 67 - PUSL2019 Information Management & Retrieval
-- Member 5: Advanced Database Features - Reporting Queries (6)
-- Target DBMS: Azure SQL Database / Microsoft SQL Server (AIFreelancingDB)
-- Note: Do NOT include USE AIFreelancingDB; when executing on Azure SQL.
-- ============================================================================

-- Report 1: Top Freelancers Leaderboard (Earnings, Net Payout, Rating, Rank)
SELECT
    DENSE_RANK() OVER (
        ORDER BY v.TotalAgreedValue DESC, COALESCE(v.AvgClientRating, 0) DESC
    ) AS EarningsRank,
    v.FreelancerID,
    v.FreelancerName,
    v.ProfileStatus,
    v.HourlyRate,
    v.TotalAssignments,
    v.ActiveAssignments,
    v.CompletedAssignments,
    v.TotalAgreedValue,
    v.EstimatedNetPayout,
    dbo.fn_EstimateHoursFromAmount(v.TotalAgreedValue, v.HourlyRate) AS EstimatedBillableHours,
    v.AvgClientRating
FROM dbo.vw_FreelancerProjectSummary v
ORDER BY EarningsRank, v.FreelancerName;
GO

-- Report 2: Client Budget Utilization, Payments & Remaining Balances
SELECT
    c.ClientID,
    c.FullName AS ClientName,
    COALESCE(c.OrganizationName, 'Individual Client') AS Organization,
    c.ClientType,
    COUNT(DISTINCT pr.ProjectID) AS TotalProjects,
    COALESCE(SUM(pr.Budget), 0.00) AS TotalPostedBudget,
    COALESCE(SUM(a.AgreedAmount), 0.00) AS TotalContractedAmount,
    COALESCE(SUM(payAgg.PaidAmount), 0.00) AS TotalPaidAmount,
    COALESCE(SUM(a.AgreedAmount), 0.00) - COALESCE(SUM(payAgg.PaidAmount), 0.00) AS TotalRemainingBalance
FROM dbo.Client c
LEFT JOIN dbo.Project pr ON c.ClientID = pr.ClientID
LEFT JOIN dbo.Proposal prop ON pr.ProjectID = prop.ProjectID AND prop.Status = 'Accepted'
LEFT JOIN dbo.Assignment a ON prop.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
LEFT JOIN (
    SELECT AssignmentID, SUM(Amount) AS PaidAmount
    FROM dbo.Payment
    WHERE Status = 'Successful'
    GROUP BY AssignmentID
) payAgg ON a.AssignmentID = payAgg.AssignmentID
GROUP BY c.ClientID, c.FullName, c.OrganizationName, c.ClientType
ORDER BY TotalPaidAmount DESC, TotalPostedBudget DESC;
GO

-- Report 3: AI Service Demand, Revenue & Average Client Rating
SELECT
    ServiceID,
    ServiceName,
    TotalProjects,
    CompletedProjects,
    TotalProjectBudget,
    TotalAgreedAmount,
    TotalServiceFees AS PlatformFeeRevenue,
    AvgServiceRating
FROM dbo.vw_AIServiceProjectReport
ORDER BY TotalAgreedAmount DESC, TotalProjects DESC;
GO

-- Report 4: AI Skill Demand vs. Active Freelancer Supply Gap
SELECT
    sk.SkillID,
    sk.SkillName,
    COUNT(DISTINCT ps.ProjectID) AS ProjectsRequiringSkill,
    COUNT(DISTINCT CASE WHEN f.ProfileStatus = 'Active' THEN fsk.FreelancerID END) AS ActiveFreelancersWithSkill,
    COUNT(DISTINCT CASE WHEN f.ProfileStatus = 'Active' AND fsk.ProficiencyLevel = 'Expert' THEN fsk.FreelancerID END) AS ExpertFreelancers,
    COUNT(DISTINCT ps.ProjectID) - COUNT(DISTINCT CASE WHEN f.ProfileStatus = 'Active' THEN fsk.FreelancerID END) AS DemandSupplyGap
FROM dbo.AI_Skill sk
LEFT JOIN dbo.Project_Skill ps ON sk.SkillID = ps.SkillID
LEFT JOIN dbo.Freelancer_Skill fsk ON sk.SkillID = fsk.SkillID
LEFT JOIN dbo.Freelancer f ON fsk.FreelancerID = f.FreelancerID
GROUP BY sk.SkillID, sk.SkillName
ORDER BY ProjectsRequiringSkill DESC, DemandSupplyGap DESC, sk.SkillName;
GO

-- Report 5: Payment Method & Transaction Status Breakdown
SELECT
    PaymentMethod,
    Status AS PaymentStatus,
    COUNT(*) AS TransactionCount,
    SUM(Amount) AS TotalAmount,
    CAST(
        100.0 * SUM(Amount) / SUM(SUM(Amount)) OVER ()
        AS DECIMAL(5,2)
    ) AS ShareOfAllPaymentVolumePct
FROM dbo.Payment
GROUP BY PaymentMethod, Status
ORDER BY PaymentMethod, TotalAmount DESC;
GO

-- Report 6: Project Proposal Competitiveness & Budget Variance
SELECT
    pr.ProjectID,
    pr.Title AS ProjectTitle,
    s.ServiceName,
    pr.Status AS ProjectStatus,
    pr.Budget AS ClientBudget,
    COUNT(prop.ProposalID) AS TotalProposals,
    MIN(prop.BidAmount) AS LowestBid,
    CAST(AVG(prop.BidAmount) AS DECIMAL(12,2)) AS AverageBid,
    MAX(prop.BidAmount) AS HighestBid,
    MAX(a.AgreedAmount) AS AgreedAmount,
    pr.Budget - MAX(a.AgreedAmount) AS BudgetSavings
FROM dbo.Project pr
INNER JOIN dbo.AI_Service s ON pr.ServiceID = s.ServiceID
LEFT JOIN dbo.Proposal prop ON pr.ProjectID = prop.ProjectID
LEFT JOIN dbo.Assignment a ON prop.ProposalID = a.ProposalID AND prop.Status = 'Accepted'
GROUP BY
    pr.ProjectID,
    pr.Title,
    s.ServiceName,
    pr.Status,
    pr.Budget
ORDER BY pr.ProjectID;
GO
