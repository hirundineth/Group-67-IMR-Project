DROP PROCEDURE IF EXISTS dbo.usp_SearchMatchingFreelancersForProject;
DROP PROCEDURE IF EXISTS dbo.usp_CompleteAssignment;
DROP PROCEDURE IF EXISTS dbo.usp_RecordPayment;
DROP PROCEDURE IF EXISTS dbo.usp_AcceptProposalAndCreateAssignment;
DROP PROCEDURE IF EXISTS dbo.usp_SubmitProposal;
DROP VIEW IF EXISTS dbo.vw_FreelancerSkillAndRatingOverview;
DROP VIEW IF EXISTS dbo.vw_AIServiceProjectReport;
DROP VIEW IF EXISTS dbo.vw_ProjectPaymentSummary;
DROP VIEW IF EXISTS dbo.vw_ClientProjectSummary;
DROP VIEW IF EXISTS dbo.vw_FreelancerProjectSummary;
DROP FUNCTION IF EXISTS dbo.fn_EstimateHoursFromAmount;
DROP FUNCTION IF EXISTS dbo.fn_GetProjectRemainingBalance;
DROP FUNCTION IF EXISTS dbo.fn_GetFreelancerAvgRating;
DROP FUNCTION IF EXISTS dbo.fn_CalculateFreelancerNetPayout;
DROP FUNCTION IF EXISTS dbo.fn_CalculateServiceFee;
DROP TABLE IF EXISTS Review;
DROP TABLE IF EXISTS Payment;
DROP TABLE IF EXISTS Assignment;
DROP TABLE IF EXISTS Proposal;
DROP TABLE IF EXISTS Freelancer_Service;
DROP TABLE IF EXISTS Freelancer_Skill;
DROP TABLE IF EXISTS Project_Skill;
DROP TABLE IF EXISTS Project_Requirement;
DROP TABLE IF EXISTS Project;
DROP TABLE IF EXISTS Client;
DROP TABLE IF EXISTS Freelancer;
DROP TABLE IF EXISTS AI_Service;
DROP TABLE IF EXISTS AI_Skill;
GO

CREATE TABLE Freelancer (
    FreelancerID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(255) NOT NULL UNIQUE,
    Bio NVARCHAR(1000),
    Phone NVARCHAR(30),
    HourlyRate DECIMAL(12,2) CHECK (HourlyRate > 0),
    ProfileStatus VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (ProfileStatus IN ('Active','Inactive'))
);

CREATE TABLE Client (
    ClientID INT IDENTITY(1,1) PRIMARY KEY,
    FullName NVARCHAR(100) NOT NULL,
    Email NVARCHAR(255) NOT NULL UNIQUE,
    OrganizationName NVARCHAR(150),
    Phone NVARCHAR(30),
    ClientType VARCHAR(20) NOT NULL
        CHECK (ClientType IN ('Individual','Organization'))
);

CREATE TABLE AI_Skill (
    SkillID INT IDENTITY(1,1) PRIMARY KEY,
    SkillName NVARCHAR(100) NOT NULL UNIQUE,
    Description NVARCHAR(500)
);

CREATE TABLE AI_Service (
    ServiceID INT IDENTITY(1,1) PRIMARY KEY,
    ServiceName NVARCHAR(100) NOT NULL UNIQUE,
    Description NVARCHAR(500)
);

CREATE TABLE Project (
    ProjectID INT IDENTITY(1,1) PRIMARY KEY,
    ClientID INT NOT NULL REFERENCES Client(ClientID),
    ServiceID INT NOT NULL REFERENCES AI_Service(ServiceID),
    Title NVARCHAR(150) NOT NULL,
    Description NVARCHAR(MAX) NOT NULL,
    Budget DECIMAL(12,2) NOT NULL CHECK (Budget > 0),
    PostedDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Deadline DATE NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Open'
        CHECK (Status IN ('Open','In Progress','Completed','Cancelled'))
);

CREATE TABLE Project_Requirement (
    RequirementID INT IDENTITY(1,1) PRIMARY KEY,
    ProjectID INT NOT NULL REFERENCES Project(ProjectID),
    RequirementText NVARCHAR(1000) NOT NULL,
    Priority VARCHAR(10) NOT NULL
        CHECK (Priority IN ('Low','Medium','High'))
);

CREATE TABLE Project_Skill (
    ProjectID INT NOT NULL REFERENCES Project(ProjectID),
    SkillID INT NOT NULL REFERENCES AI_Skill(SkillID),
    PRIMARY KEY (ProjectID, SkillID)
);

CREATE TABLE Freelancer_Skill (
    FreelancerID INT NOT NULL REFERENCES Freelancer(FreelancerID),
    SkillID INT NOT NULL REFERENCES AI_Skill(SkillID),
    ProficiencyLevel VARCHAR(20) NOT NULL
        CHECK (ProficiencyLevel IN ('Beginner','Intermediate','Advanced','Expert')),
    PRIMARY KEY (FreelancerID, SkillID)
);

CREATE TABLE Freelancer_Service (
    FreelancerID INT NOT NULL REFERENCES Freelancer(FreelancerID),
    ServiceID INT NOT NULL REFERENCES AI_Service(ServiceID),
    PRIMARY KEY (FreelancerID, ServiceID)
);

CREATE TABLE Proposal (
    ProposalID INT IDENTITY(1,1) PRIMARY KEY,
    FreelancerID INT NOT NULL REFERENCES Freelancer(FreelancerID),
    ProjectID INT NOT NULL REFERENCES Project(ProjectID),
    BidAmount DECIMAL(12,2) NOT NULL CHECK (BidAmount > 0),
    ProposalText NVARCHAR(MAX) NOT NULL,
    SubmittedDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (Status IN ('Pending','Accepted','Rejected','Withdrawn')),
    UNIQUE (FreelancerID, ProjectID)
);

CREATE TABLE Assignment (
    AssignmentID INT IDENTITY(1,1) PRIMARY KEY,
    ProposalID INT NOT NULL UNIQUE REFERENCES Proposal(ProposalID),
    AgreedAmount DECIMAL(12,2) NOT NULL CHECK (AgreedAmount > 0),
    StartDate DATE NOT NULL,
    EndDate DATE,
    Status VARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (Status IN ('Active','Completed','Cancelled')),
    CHECK (EndDate IS NULL OR EndDate >= StartDate)
);

CREATE TABLE Payment (
    PaymentID INT IDENTITY(1,1) PRIMARY KEY,
    AssignmentID INT NOT NULL REFERENCES Assignment(AssignmentID),
    Amount DECIMAL(12,2) NOT NULL CHECK (Amount > 0),
    PaymentDate DATETIME2,
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (Status IN ('Pending','Successful','Failed','Refunded')),
    PaymentMethod VARCHAR(30) NOT NULL,
    TransactionRef NVARCHAR(100)
);

CREATE TABLE Review (
    ReviewID INT IDENTITY(1,1) PRIMARY KEY,
    AssignmentID INT NOT NULL REFERENCES Assignment(AssignmentID),
    ReviewerRole VARCHAR(25) NOT NULL
        CHECK (ReviewerRole IN ('Client','Freelancer')),
    Rating INT NOT NULL CHECK (Rating BETWEEN 1 AND 5),
    Comment NVARCHAR(1000),
    ReviewDate DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    UNIQUE (AssignmentID, ReviewerRole)
);
GO

INSERT INTO Freelancer (FullName, Email, Bio, Phone, HourlyRate, ProfileStatus) VALUES
(N'Nuwan Perera', N'nuwan.perera@mail.lk', N'NLP engineer with 5 years experience.', N'+94771234501', 4500, 'Active'),
(N'Ishara Fernando', N'ishara.f@mail.lk', N'Computer vision specialist.', N'+94771234502', 5500, 'Active'),
(N'Kavindu Silva', N'kavindu.silva@mail.lk', N'Generative AI consultant.', N'+94771234503', 6000, 'Active'),
(N'Dilini Jayasinghe', N'dilini.j@mail.lk', N'Data analyst and BI developer.', N'+94771234504', 3500, 'Active'),
(N'Tharindu Wijesinghe', N'tharindu.w@mail.lk', N'Machine learning engineer.', N'+94771234505', 5000, 'Active'),
(N'Sanduni Rathnayake', N'sanduni.r@mail.lk', N'Chatbot developer.', N'+94771234506', 4000, 'Active'),
(N'Chamara Gunasekara', N'chamara.g@mail.lk', N'Deep learning researcher.', N'+94771234507', 7000, 'Active'),
(N'Hasini Abeysekara', N'hasini.a@mail.lk', N'MLOps engineer.', N'+94771234508', 6500, 'Active'),
(N'Pasindu Herath', N'pasindu.h@mail.lk', N'Time series forecasting expert.', N'+94771234509', 4800, 'Active'),
(N'Madhavi Senanayake', N'madhavi.s@mail.lk', N'AI strategy consultant.', N'+94771234510', 8000, 'Inactive');

INSERT INTO Client (FullName, Email, OrganizationName, Phone, ClientType) VALUES
(N'Ruwan Amarasinghe', N'ruwan@lankatelco.lk', N'Lanka Telco PLC', N'+94112345601', 'Organization'),
(N'Nadeesha Karunaratne', N'nadeesha@steelworks.lk', N'Ceylon Steel Works', N'+94112345602', 'Organization'),
(N'Aruni Dissanayake', N'aruni@brandwave.lk', N'BrandWave Marketing', N'+94112345603', 'Organization'),
(N'Lasantha Bandara', N'lasantha.b@gmail.com', NULL, N'+94771234611', 'Individual'),
(N'Sachini Weerasinghe', N'sachini@trustbank.lk', N'Trust Finance Ltd', N'+94112345605', 'Organization'),
(N'Priyantha Ekanayake', N'priyantha@uoc.lk', N'University of Colombo', N'+94112345606', 'Organization'),
(N'Menaka Rodrigo', N'menaka@medilab.lk', N'MediLab Diagnostics', N'+94112345607', 'Organization'),
(N'Janaka Liyanage', N'janaka@shopsmart.lk', N'ShopSmart Retail', N'+94112345608', 'Organization'),
(N'Tharushi Peiris', N'tharushi.p@gmail.com', NULL, N'+94771234619', 'Individual'),
(N'Gayan Mendis', N'gayan@agrotech.lk', N'AgroTech Solutions', N'+94112345610', 'Organization');

INSERT INTO AI_Skill (SkillName, Description) VALUES
(N'Python', N'General programming for data science and AI.'),
(N'TensorFlow', N'Deep learning framework by Google.'),
(N'PyTorch', N'Deep learning framework by Meta.'),
(N'Scikit-learn', N'Classical machine learning library.'),
(N'Natural Language Processing', N'Text processing and understanding.'),
(N'Computer Vision', N'Image and video analysis.'),
(N'Large Language Models', N'Fine-tuning and applying LLMs.'),
(N'Data Visualization', N'Dashboards and visual analytics.'),
(N'SQL', N'Relational database querying.'),
(N'MLOps', N'Deploying and monitoring ML models.'),
(N'Prompt Engineering', N'Designing prompts for generative AI.'),
(N'Time Series Forecasting', N'Forecasting methods for time data.');

INSERT INTO AI_Service (ServiceName, Description) VALUES
(N'Machine Learning Development', N'Design and training of ML models.'),
(N'Deep Learning Solutions', N'Neural network based solutions.'),
(N'NLP Solutions', N'Text analytics and summarisation.'),
(N'Computer Vision Solutions', N'Image and video recognition.'),
(N'Generative AI Development', N'Content generation using AI models.'),
(N'Data Analytics and BI', N'Analytics, reports and dashboards.'),
(N'AI Model Deployment', N'Production deployment and monitoring.'),
(N'Chatbot Development', N'Conversational assistants.'),
(N'Predictive Modelling', N'Forecasting and risk scoring.'),
(N'AI Consulting and Strategy', N'Roadmaps and adoption advice.');

INSERT INTO Project (ClientID, ServiceID, Title, Description, Budget, PostedDate, Deadline, Status) VALUES
(1, 3, N'Customer Support Sentiment Analysis', N'Classify support tickets by sentiment.', 150000, '2026-03-01', '2026-05-01', 'Completed'),
(2, 4, N'Steel Surface Defect Detection', N'Detect defects from production line images.', 400000, '2026-03-05', '2026-06-15', 'Completed'),
(3, 5, N'Generative AI Marketing Tool', N'Generate campaign copy variants.', 250000, '2026-03-20', '2026-05-30', 'Completed'),
(8, 6, N'Retail Sales Dashboard', N'Interactive sales and stock dashboard.', 120000, '2026-03-25', '2026-05-10', 'Completed'),
(5, 9, N'Loan Default Prediction Model', N'Predict loan default probability.', 300000, '2026-04-10', '2026-07-15', 'Completed'),
(6, 8, N'University Admissions Chatbot', N'Chatbot for admissions queries.', 180000, '2026-04-15', '2026-06-20', 'Completed'),
(7, 2, N'Medical Image Classification', N'Classify X-ray images with deep learning.', 500000, '2026-08-01', '2026-12-30', 'In Progress'),
(8, 7, N'Deploy Recommender to Cloud', N'Containerise and deploy a recommender.', 220000, '2026-08-20', '2026-12-20', 'In Progress'),
(9, 1, N'Demand Forecasting for Spare Parts', N'Forecast monthly demand for 500 SKUs.', 280000, '2026-09-10', '2027-01-15', 'In Progress'),
(10, 10, N'AI Adoption Roadmap', N'Three year AI roadmap for agri-tech.', 100000, '2026-10-15', '2027-01-31', 'In Progress'),
(1, 3, N'Document Summarisation with LLMs', N'Summarise long legal documents.', 350000, '2026-11-01', '2027-02-28', 'Open'),
(3, 4, N'Face Recognition Attendance System', N'Camera based staff attendance.', 260000, '2026-11-10', '2027-03-15', 'Open');

INSERT INTO Project_Requirement (ProjectID, RequirementText, Priority) VALUES
(1, N'Accuracy of at least 85 percent.', 'High'),
(1, N'Support English and Sinhala text.', 'Medium'),
(2, N'Inference under 200 ms per image.', 'High'),
(3, N'Brand tone configurable per campaign.', 'Medium'),
(4, N'Dashboard refreshes daily from SQL Server.', 'High'),
(5, N'Provide model explainability report.', 'High'),
(6, N'Integrate with university website.', 'Medium'),
(7, N'Provide confusion matrix and ROC analysis.', 'High'),
(8, N'Docker based deployment with CI/CD.', 'High'),
(9, N'Forecast horizon of 12 months.', 'Medium'),
(10, N'Deliver roadmap document and workshop.', 'Low'),
(11, N'Summaries limited to 300 words.', 'Medium'),
(12, N'Must work in low light.', 'High'),
(12, N'Privacy safeguards for stored faces.', 'Medium');

INSERT INTO Project_Skill (ProjectID, SkillID) VALUES
(1,5),(1,1),(2,6),(2,3),(3,7),(3,11),(4,8),(4,9),(5,4),(5,1),(6,5),
(6,7),(7,2),(7,6),(8,10),(8,1),(9,12),(9,4),(10,7),(11,7),(11,5),(12,6);

INSERT INTO Freelancer_Skill (FreelancerID, SkillID, ProficiencyLevel) VALUES
(1,1,'Expert'),(1,5,'Advanced'),(1,7,'Advanced'),
(2,1,'Expert'),(2,6,'Expert'),(2,3,'Advanced'),
(3,7,'Expert'),(3,11,'Expert'),(3,1,'Advanced'),
(4,8,'Expert'),(4,9,'Advanced'),(4,1,'Intermediate'),
(5,4,'Expert'),(5,12,'Advanced'),(5,1,'Advanced'),
(6,5,'Advanced'),(6,7,'Intermediate'),
(7,2,'Expert'),(7,6,'Advanced'),
(8,10,'Expert'),(8,9,'Intermediate'),
(9,12,'Expert'),(9,4,'Advanced'),
(10,7,'Advanced'),(10,11,'Intermediate');

INSERT INTO Freelancer_Service (FreelancerID, ServiceID) VALUES
(1,3),(1,8),(2,4),(2,2),(3,5),(3,8),(4,6),(5,9),(5,1),
(6,8),(6,3),(7,2),(7,4),(8,7),(9,1),(9,9),(10,10),(10,5);

INSERT INTO Proposal (FreelancerID, ProjectID, BidAmount, ProposalText, SubmittedDate, Status) VALUES
(1, 1, 140000, N'Fine-tuned transformer with bilingual support.', '2026-03-03', 'Accepted'),
(2, 2, 380000, N'CNN based detector with edge deployment.', '2026-03-08', 'Accepted'),
(3, 3, 240000, N'LLM pipeline with brand voice templates.', '2026-03-22', 'Accepted'),
(4, 4, 115000, N'Power BI dashboard with automated refresh.', '2026-03-27', 'Accepted'),
(5, 5, 290000, N'Gradient boosting with explainability.', '2026-04-12', 'Accepted'),
(6, 6, 170000, N'Bilingual chatbot with web widget.', '2026-04-17', 'Accepted'),
(7, 7, 480000, N'Transfer learning on chest X-ray data.', '2026-08-03', 'Accepted'),
(8, 8, 210000, N'Docker and Kubernetes with monitoring.', '2026-08-22', 'Accepted'),
(9, 9, 270000, N'Hierarchical forecasting approach.', '2026-09-12', 'Accepted'),
(10, 10, 95000, N'Workshop based roadmap with milestones.', '2026-10-17', 'Accepted'),
(2, 1, 155000, N'Classical ML baseline with TF-IDF.', '2026-03-04', 'Rejected'),
(1, 11, 330000, N'Long context LLM summarisation.', '2026-11-03', 'Pending'),
(3, 12, 255000, N'Vision language approach.', '2026-11-12', 'Pending'),
(5, 4, 125000, N'Python and Streamlit dashboard.', '2026-03-28', 'Rejected'),
(7, 12, 250000, N'Face embedding with liveness detection.', '2026-11-13', 'Pending');

INSERT INTO Assignment (ProposalID, AgreedAmount, StartDate, EndDate, Status) VALUES
(1, 140000, '2026-03-10', '2026-04-20', 'Completed'),
(2, 380000, '2026-03-15', '2026-05-30', 'Completed'),
(3, 240000, '2026-04-01', '2026-05-15', 'Completed'),
(4, 115000, '2026-04-05', '2026-05-05', 'Completed'),
(5, 290000, '2026-04-20', '2026-06-30', 'Completed'),
(6, 170000, '2026-05-01', '2026-06-10', 'Completed'),
(7, 480000, '2026-09-01', NULL, 'Active'),
(8, 210000, '2026-09-15', NULL, 'Active'),
(9, 270000, '2026-10-01', NULL, 'Active'),
(10, 95000, '2026-11-01', NULL, 'Active');

INSERT INTO Payment (AssignmentID, Amount, PaymentDate, Status, PaymentMethod, TransactionRef) VALUES
(1, 70000, '2026-03-12', 'Successful', 'Bank Transfer', 'TXN-0001'),
(1, 70000, '2026-04-21', 'Successful', 'Bank Transfer', 'TXN-0002'),
(2, 190000, '2026-03-16', 'Successful', 'Bank Transfer', 'TXN-0003'),
(2, 190000, '2026-05-31', 'Successful', 'Bank Transfer', 'TXN-0004'),
(3, 120000, '2026-04-02', 'Successful', 'Card', 'TXN-0005'),
(3, 120000, '2026-05-16', 'Successful', 'Card', 'TXN-0006'),
(4, 115000, '2026-05-06', 'Successful', 'Online Wallet', 'TXN-0007'),
(5, 145000, '2026-04-21', 'Successful', 'Bank Transfer', 'TXN-0008'),
(5, 145000, '2026-07-01', 'Successful', 'Bank Transfer', 'TXN-0009'),
(6, 85000, '2026-05-02', 'Successful', 'Card', 'TXN-0010'),
(6, 85000, '2026-06-11', 'Successful', 'Card', 'TXN-0011'),
(7, 240000, '2026-09-02', 'Successful', 'Bank Transfer', 'TXN-0012'),
(7, 120000, NULL, 'Pending', 'Bank Transfer', NULL),
(8, 100000, '2026-09-16', 'Successful', 'Card', 'TXN-0013'),
(8, 50000, NULL, 'Failed', 'Card', 'TXN-0014'),
(9, 135000, '2026-10-02', 'Successful', 'Bank Transfer', 'TXN-0015'),
(10, 50000, '2026-11-02', 'Successful', 'Online Wallet', 'TXN-0016');

INSERT INTO Review (AssignmentID, ReviewerRole, Rating, Comment, ReviewDate) VALUES
(1, 'Client', 5, N'Excellent accuracy and clear documentation.', '2026-04-22'),
(1, 'Freelancer', 5, N'Clear requirements and prompt payments.', '2026-04-23'),
(2, 'Client', 4, N'Great detector, slight delay in delivery.', '2026-06-01'),
(2, 'Freelancer', 4, N'Good client, requirements changed mid-way.', '2026-06-02'),
(3, 'Client', 5, N'Creative outputs, exceeded expectations.', '2026-05-17'),
(3, 'Freelancer', 5, N'Pleasant collaboration.', '2026-05-18'),
(4, 'Client', 4, N'Dashboard is clean and useful.', '2026-05-07'),
(4, 'Freelancer', 5, N'Quick approvals and fast payment.', '2026-05-08'),
(5, 'Client', 5, N'Strong model with solid explainability.', '2026-07-02'),
(5, 'Freelancer', 4, N'Professional client.', '2026-07-03'),
(6, 'Client', 3, N'Works well but Sinhala coverage needs work.', '2026-06-12'),
(6, 'Freelancer', 4, N'Client was responsive.', '2026-06-13');
GO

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

        UPDATE dbo.Proposal
        SET Status = 'Accepted'
        WHERE ProposalID = @ProposalID;

        UPDATE dbo.Proposal
        SET Status = 'Rejected'
        WHERE ProjectID = @ProjectID
          AND ProposalID <> @ProposalID
          AND Status = 'Pending';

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

CREATE OR ALTER TRIGGER dbo.trg_Assignment_SyncProjectStatus
ON dbo.Assignment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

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

    UPDATE a
    SET a.EndDate = CASE
                        WHEN CAST(SYSDATETIME() AS DATE) >= a.StartDate THEN CAST(SYSDATETIME() AS DATE)
                        ELSE a.StartDate
                    END
    FROM dbo.Assignment a
    INNER JOIN inserted i ON a.AssignmentID = i.AssignmentID
    WHERE i.Status = 'Completed'
      AND a.EndDate IS NULL;

    UPDATE pr
    SET pr.Status = 'In Progress'
    FROM dbo.Project pr
    INNER JOIN dbo.Proposal prop ON pr.ProjectID = prop.ProjectID
    INNER JOIN inserted i ON prop.ProposalID = i.ProposalID
    WHERE i.Status = 'Active'
      AND pr.Status IN ('Open', 'In Progress');

    UPDATE pr
    SET pr.Status = 'Completed'
    FROM dbo.Project pr
    INNER JOIN dbo.Proposal prop ON pr.ProjectID = prop.ProjectID
    INNER JOIN inserted i ON prop.ProposalID = i.ProposalID
    WHERE i.Status = 'Completed'
      AND pr.Status <> 'Completed';
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_Payment_ValidateAndAutoTimestamp
ON dbo.Payment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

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

    UPDATE pay
    SET pay.PaymentDate = SYSDATETIME()
    FROM dbo.Payment pay
    INNER JOIN inserted i ON pay.PaymentID = i.PaymentID
    WHERE i.Status = 'Successful'
      AND pay.PaymentDate IS NULL;
END;
GO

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
