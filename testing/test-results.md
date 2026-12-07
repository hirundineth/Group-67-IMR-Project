# Member 5 Test Results — Advanced Database Features (`AIFreelancingDB`)

Executed on **Azure SQL Database** (`AIFreelancingDB`) via SQL Server Management Studio. All evidence screenshots are located in `documentation/screenshots/advanced features/`.

| Test ID | Object / Script | Observed Output | Status | Screenshot Evidence |
|---|---|---|---|---|
| **TC-M5-01** | `usp_SearchMatchingFreelancersForProject` | Project 11 returned 3 ranked active freelancers (`Nuwan Perera`, `Sanduni Rathnayake`, `Kavindu Silva`); Project 12 returned 2 (`Ishara Fernando`, `Chamara Gunasekara`) with exact matched skills. | **PASS** | `18 test A matching freelancers.png` |
| **TC-M5-02** | `usp_SubmitProposal` | Created `ProposalID = 16` (`Pending`, `310000.00`) for `Dilini Jayasinghe` on Project 11 (rolled back cleanly after workflow test). | **PASS** | `19 test B full workflow rollback.png` |
| **TC-M5-03** | `usp_AcceptProposalAndCreateAssignment` | Created `AssignmentID = 11`, synced Project 11 status to `'In Progress'`, computed `EstimatedServiceFee = 31000.00` and `EstimatedNetPayout = 279000.00`. | **PASS** | `19 test B full workflow rollback.png` |
| **TC-M5-04** | `usp_RecordPayment` | Recorded `PaymentID = 18` (`155000.00`, `'Successful'`, `'Bank Transfer'`) and reported `RemainingProjectBalance = 155000.00`. | **PASS** | `19 test B full workflow rollback.png` |
| **TC-M5-05** | `usp_CompleteAssignment` | Updated `AssignmentID = 11` and `ProjectID = 11` to `'Completed'` with `EndDate = 2026-12-08`. | **PASS** | `19 test B full workflow rollback.png` |
| **TC-M5-06** | `trg_Review_RequireCompletedAssignment` (Valid) | Inserted 5-star Client review (`'Great test delivery.'`) on completed `AssignmentID = 11`; transaction rolled back cleanly so shared sample data remained unchanged. | **PASS** | `19 test B full workflow rollback.png` |
| **TC-M5-07** | `trg_Proposal_ValidateSubmission` (Test C1) | Raised **Error 50001** (`Proposal rejected: Freelancer must be Active and Project must have status Open.`) and rolled back insert. | **PASS** | `20 test C1 block inactive freelancer.png` |
| **TC-M5-08** | `trg_Proposal_ValidateSubmission` (Test C2) | Raised **Error 50001** (`Proposal rejected: Freelancer must be Active and Project must have status Open.`) and rolled back insert. | **PASS** | `21 test C2 block closed project.png` |
| **TC-M5-09** | `trg_Payment_ValidateAndAutoTimestamp` (Test C3) | Raised **Error 50004** (`Payment rejected: Total Successful payments cannot exceed the Assignment AgreedAmount.`) and rolled back insert. | **PASS** | `22 test C3 block overpayment.png` |
| **TC-M5-10** | `trg_Review_RequireCompletedAssignment` (Test C4) | Raised **Error 50005** (`Review rejected: Reviews can only be submitted for Completed assignments.`) and rolled back insert. | **PASS** | `23 test C4 block review active assignment.png` |
| **TC-M5-11** | `trg_Project_PreventDeleteWithAssignments` (Test C5) | Raised **Error 50006** (`Delete blocked: Cannot delete a Project that already has an Assignment.`) via `INSTEAD OF DELETE`. | **PASS** | `24 test C5 block delete project.png` |
| **TC-M5-12** | Reporting Queries 1–6 | All 6 reports returned expected rows (10 freelancers, 10 clients, 10 services, 12 skills, 5 payment groups, 12 projects). | **PASS** | `12 report 1 top freelancers.png` – `17 report 6 proposal competitiveness.png` |
