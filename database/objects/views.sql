CREATE OR ALTER VIEW dbo.vw_FreelancerProjectSummary
AS
SELECT
    f.FreelancerID,
    f.FullName AS FreelancerName,
    f.ProfileStatus,
    f.HourlyRate,
    COUNT(DISTINCT a.AssignmentID) AS TotalAssignments,
    SUM(CASE WHEN a.Status = 'Active' THEN 1 ELSE 0 END) AS ActiveAssignments,
    SUM(CASE WHEN a.Status = 'Completed' THEN 1 ELSE 0 END) AS CompletedAssignments,
    COALESCE(SUM(a.AgreedAmount), 0.00) AS TotalAgreedValue,
    COALESCE(SUM(dbo.fn_CalculateFreelancerNetPayout(a.AgreedAmount, 0.1000)), 0.00) AS EstimatedNetPayout,
    dbo.fn_GetFreelancerAvgRating(f.FreelancerID) AS AvgClientRating
FROM Freelancer f
LEFT JOIN Proposal p ON f.FreelancerID = p.FreelancerID
LEFT JOIN Assignment a ON p.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
GROUP BY
    f.FreelancerID,
    f.FullName,
    f.ProfileStatus,
    f.HourlyRate;
GO

CREATE OR ALTER VIEW dbo.vw_ClientProjectSummary
AS
SELECT
    c.ClientID,
    c.FullName AS ClientName,
    c.OrganizationName,
    c.ClientType,
    COUNT(pr.ProjectID) AS TotalProjects,
    SUM(CASE WHEN pr.Status = 'Open' THEN 1 ELSE 0 END) AS OpenProjects,
    SUM(CASE WHEN pr.Status = 'In Progress' THEN 1 ELSE 0 END) AS InProgressProjects,
    SUM(CASE WHEN pr.Status = 'Completed' THEN 1 ELSE 0 END) AS CompletedProjects,
    COALESCE(SUM(pr.Budget), 0.00) AS TotalBudget,
    COALESCE(SUM(pp.PaidAmount), 0.00) AS TotalSuccessfulPayments
FROM Client c
LEFT JOIN Project pr ON c.ClientID = pr.ClientID
LEFT JOIN (
    SELECT
        prop.ProjectID,
        SUM(pay.Amount) AS PaidAmount
    FROM Proposal prop
    INNER JOIN Assignment a ON prop.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
    INNER JOIN Payment pay ON a.AssignmentID = pay.AssignmentID AND pay.Status = 'Successful'
    GROUP BY prop.ProjectID
) pp ON pr.ProjectID = pp.ProjectID
GROUP BY
    c.ClientID,
    c.FullName,
    c.OrganizationName,
    c.ClientType;
GO

CREATE OR ALTER VIEW dbo.vw_ProjectPaymentSummary
AS
SELECT
    pr.ProjectID,
    pr.Title AS ProjectTitle,
    pr.Status AS ProjectStatus,
    c.FullName AS ClientName,
    f.FullName AS FreelancerName,
    pr.Budget AS ProjectBudget,
    a.AssignmentID,
    a.Status AS AssignmentStatus,
    COALESCE(a.AgreedAmount, 0.00) AS AgreedAmount,
    dbo.fn_CalculateServiceFee(COALESCE(a.AgreedAmount, 0.00), 0.1000) AS ServiceFee,
    dbo.fn_CalculateFreelancerNetPayout(COALESCE(a.AgreedAmount, 0.00), 0.1000) AS FreelancerNetPayout,
    COALESCE(SUM(CASE WHEN pay.Status = 'Successful' THEN pay.Amount ELSE 0.00 END), 0.00) AS PaidAmount,
    COALESCE(SUM(CASE WHEN pay.Status = 'Pending' THEN pay.Amount ELSE 0.00 END), 0.00) AS PendingAmount,
    dbo.fn_GetProjectRemainingBalance(pr.ProjectID) AS RemainingBalance
FROM Project pr
INNER JOIN Client c ON pr.ClientID = c.ClientID
LEFT JOIN Proposal prop ON pr.ProjectID = prop.ProjectID AND prop.Status = 'Accepted'
LEFT JOIN Freelancer f ON prop.FreelancerID = f.FreelancerID
LEFT JOIN Assignment a ON prop.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
LEFT JOIN Payment pay ON a.AssignmentID = pay.AssignmentID
GROUP BY
    pr.ProjectID,
    pr.Title,
    pr.Status,
    c.FullName,
    f.FullName,
    pr.Budget,
    a.AssignmentID,
    a.Status,
    a.AgreedAmount;
GO

CREATE OR ALTER VIEW dbo.vw_AIServiceProjectReport
AS
SELECT
    s.ServiceID,
    s.ServiceName,
    COALESCE(pj.TotalProjects, 0) AS TotalProjects,
    COALESCE(pj.CompletedProjects, 0) AS CompletedProjects,
    COALESCE(pj.TotalProjectBudget, 0.00) AS TotalProjectBudget,
    COALESCE(ag.TotalAgreedAmount, 0.00) AS TotalAgreedAmount,
    dbo.fn_CalculateServiceFee(COALESCE(ag.TotalAgreedAmount, 0.00), 0.1000) AS TotalServiceFees,
    CAST(ROUND(rt.AvgRating, 2) AS DECIMAL(4,2)) AS AvgServiceRating
FROM AI_Service s
LEFT JOIN (
    SELECT
        ServiceID,
        COUNT(ProjectID) AS TotalProjects,
        SUM(CASE WHEN Status = 'Completed' THEN 1 ELSE 0 END) AS CompletedProjects,
        SUM(Budget) AS TotalProjectBudget
    FROM Project
    GROUP BY ServiceID
) pj ON s.ServiceID = pj.ServiceID
LEFT JOIN (
    SELECT
        pr.ServiceID,
        SUM(a.AgreedAmount) AS TotalAgreedAmount
    FROM Project pr
    INNER JOIN Proposal prop ON pr.ProjectID = prop.ProjectID AND prop.Status = 'Accepted'
    INNER JOIN Assignment a ON prop.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
    GROUP BY pr.ServiceID
) ag ON s.ServiceID = ag.ServiceID
LEFT JOIN (
    SELECT
        pr.ServiceID,
        AVG(CAST(r.Rating AS FLOAT)) AS AvgRating
    FROM Project pr
    INNER JOIN Proposal prop ON pr.ProjectID = prop.ProjectID AND prop.Status = 'Accepted'
    INNER JOIN Assignment a ON prop.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
    INNER JOIN Review r ON a.AssignmentID = r.AssignmentID AND r.ReviewerRole = 'Client'
    GROUP BY pr.ServiceID
) rt ON s.ServiceID = rt.ServiceID;
GO

CREATE OR ALTER VIEW dbo.vw_FreelancerSkillAndRatingOverview
AS
SELECT
    f.FreelancerID,
    f.FullName AS FreelancerName,
    f.ProfileStatus,
    f.HourlyRate,
    sk.SkillsAndLevels,
    dbo.fn_GetFreelancerAvgRating(f.FreelancerID) AS AvgClientRating,
    dbo.fn_EstimateHoursFromAmount(COALESCE(ag.TotalAgreedAmount, 0.00), f.HourlyRate) AS EstimatedTotalHours
FROM Freelancer f
LEFT JOIN (
    SELECT
        fs.FreelancerID,
        STRING_AGG(CONCAT(s.SkillName, ' (', fs.ProficiencyLevel, ')'), ', ')
            WITHIN GROUP (ORDER BY s.SkillName) AS SkillsAndLevels
    FROM Freelancer_Skill fs
    INNER JOIN AI_Skill s ON fs.SkillID = s.SkillID
    GROUP BY fs.FreelancerID
) sk ON f.FreelancerID = sk.FreelancerID
LEFT JOIN (
    SELECT
        p.FreelancerID,
        SUM(a.AgreedAmount) AS TotalAgreedAmount
    FROM Proposal p
    INNER JOIN Assignment a ON p.ProposalID = a.ProposalID AND a.Status <> 'Cancelled'
    WHERE p.Status = 'Accepted'
    GROUP BY p.FreelancerID
) ag ON f.FreelancerID = ag.FreelancerID;
GO
