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
