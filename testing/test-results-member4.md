# Member 4 Test Results — User Defined Functions and Views (`AIFreelancingDB`)

Executed on **Azure SQL Database** via SQL Server Management Studio. Evidence screenshots are in `documentation/screenshots/database/`. The queries used are in `testing/member4_test_queries.sql`.

| Test ID | Object | Observed Output | Status | Screenshot Evidence |
|---|---|---|---|---|
| **TC-M4-01** | `fn_CalculateServiceFee(200000, 0.1000)` | Returned `20000.00`. | **PASS** | `function_test_1.png` |
| **TC-M4-02** | `fn_CalculateFreelancerNetPayout(200000, 0.1000)` | Returned `180000.00`. | **PASS** | `function_test_2.png` |
| **TC-M4-03** | `fn_GetFreelancerAvgRating(1)` | Returned `5.00`. | **PASS** | `function_test_3.png` |
| **TC-M4-04** | `fn_GetProjectRemainingBalance(7)` | Returned `240000.00` (agreed 480000.00 minus 240000.00 paid). | **PASS** | `function_test_4.png` |
| **TC-M4-05** | `fn_EstimateHoursFromAmount(180000, 4500)` | Returned `40.00`. | **PASS** | `function_test_5.png` |
| **TC-M4-06** | Edge cases | Negative amount returned `0.00`, zero hourly rate returned `0.00`, freelancer with no reviews returned `NULL`. | **PASS** | `function_test_edge.png` |
| **TC-M4-07** | `vw_FreelancerProjectSummary` | 10 rows. Freelancer 1: 1 assignment, total `140000.00`, net payout `126000.00`, rating `5.00`. | **PASS** | `view_test_1.png` |
| **TC-M4-08** | `vw_ClientProjectSummary` | 10 rows. Client 1: 2 projects (1 open, 1 completed), budget `500000.00`, payments `140000.00`. | **PASS** | `view_test_2.png` |
| **TC-M4-09** | `vw_ProjectPaymentSummary` | 12 rows. Project 7: paid `240000.00`, pending `120000.00`, remaining `240000.00`. | **PASS** | `view_test_3.png` |
| **TC-M4-10** | `vw_AIServiceProjectReport` | 10 rows. NLP Solutions: 2 projects, 1 completed, budget `500000.00`. Computer Vision: 2 projects, 1 completed, budget `660000.00`. | **PASS** | `view_test_4.png` |
| **TC-M4-11** | `vw_FreelancerSkillAndRatingOverview` | 10 rows. Freelancer 1: 31.11 estimated hours, rating `5.00`, skills listed. | **PASS** | `view_test_5.png` |
