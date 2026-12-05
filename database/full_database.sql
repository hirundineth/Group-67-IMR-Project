USE master;
GO
IF DB_ID('AIFreelancingDB') IS NOT NULL
BEGIN
    ALTER DATABASE AIFreelancingDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AIFreelancingDB;
END
GO
CREATE DATABASE AIFreelancingDB;
GO

USE AIFreelancingDB;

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

USE AIFreelancingDB;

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
