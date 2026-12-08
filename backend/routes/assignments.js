const express = require("express");
const { getConnection } = require("../db");
const {
    sql,
    parsePositiveInt,
    parseDateOnly,
    handleSqlError
} = require("../utils/validation");

const router = express.Router();

router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const result = await pool.request().query(`
            SELECT
                a.AssignmentID,
                a.ProposalID,
                pr.ProjectID,
                pr.Title AS ProjectTitle,
                pr.Status AS ProjectStatus,
                c.FullName AS ClientName,
                f.FreelancerID,
                f.FullName AS FreelancerName,
                a.AgreedAmount,
                dbo.fn_CalculateServiceFee(a.AgreedAmount, 0.1000) AS ServiceFee,
                dbo.fn_CalculateFreelancerNetPayout(a.AgreedAmount, 0.1000) AS NetPayout,
                dbo.fn_GetProjectRemainingBalance(pr.ProjectID) AS RemainingBalance,
                CONVERT(VARCHAR(10), a.StartDate, 23) AS StartDate,
                CONVERT(VARCHAR(10), a.EndDate, 23) AS EndDate,
                a.Status
            FROM dbo.Assignment a
            INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
            INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
            INNER JOIN dbo.Client c ON pr.ClientID = c.ClientID
            INNER JOIN dbo.Freelancer f ON prop.FreelancerID = f.FreelancerID
            ORDER BY a.AssignmentID DESC
        `);
        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/:id/complete", async (req, res) => {
    const assignmentId = parsePositiveInt(req.params.id);
    if (!assignmentId) {
        return res.status(400).json({ error: "Invalid AssignmentID." });
    }

    let endDate = null;
    if (req.body && req.body.EndDate) {
        endDate = parseDateOnly(req.body.EndDate);
        if (!endDate) {
            return res.status(400).json({ error: "EndDate must be a valid YYYY-MM-DD date." });
        }
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("AssignmentID", sql.Int, assignmentId)
            .input("EndDate", sql.Date, endDate)
            .execute("dbo.usp_CompleteAssignment");

        res.json({
            message: "Assignment Completed",
            assignment: result.recordset[0]
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.put("/:id/cancel", async (req, res) => {
    const assignmentId = parsePositiveInt(req.params.id);
    if (!assignmentId) {
        return res.status(400).json({ error: "Invalid AssignmentID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("AssignmentID", sql.Int, assignmentId)
            .query(`
                UPDATE dbo.Assignment
                SET Status = 'Cancelled'
                WHERE AssignmentID = @AssignmentID AND Status = 'Active'
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(409).json({
                error: "Assignment not found or not currently Active."
            });
        }
        res.json({ message: "Assignment Cancelled" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
