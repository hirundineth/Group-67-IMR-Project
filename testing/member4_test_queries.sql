SELECT dbo.fn_CalculateServiceFee(200000, 0.1000) AS ServiceFee;
GO
SELECT dbo.fn_CalculateFreelancerNetPayout(200000, 0.1000) AS NetPayout;
GO
SELECT dbo.fn_GetFreelancerAvgRating(1) AS AvgRating;
GO
SELECT dbo.fn_GetProjectRemainingBalance(7) AS RemainingBalance;
GO
SELECT dbo.fn_EstimateHoursFromAmount(180000, 4500) AS EstimatedHours;
GO
SELECT dbo.fn_CalculateServiceFee(-100, 0.1000) AS NegativeAmount,
       dbo.fn_EstimateHoursFromAmount(1000, 0) AS ZeroRate,
       dbo.fn_GetFreelancerAvgRating(10) AS NoReviews;
GO
SELECT * FROM dbo.vw_FreelancerProjectSummary ORDER BY FreelancerID;
GO
SELECT * FROM dbo.vw_ClientProjectSummary ORDER BY ClientID;
GO
SELECT * FROM dbo.vw_ProjectPaymentSummary ORDER BY ProjectID;
GO
SELECT * FROM dbo.vw_AIServiceProjectReport ORDER BY ServiceID;
GO
SELECT * FROM dbo.vw_FreelancerSkillAndRatingOverview ORDER BY FreelancerID;
GO
