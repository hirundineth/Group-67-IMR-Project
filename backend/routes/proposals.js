const express = require("express");
const { getConnection } = require("../db");
const {
    sql,
    parsePositiveInt,
    parsePositiveDecimal,
    parseRequiredString,
    parseDateOnly,
    handleSqlError
} = require("../utils/validation");

const router = express.Router();

const VALID_UPDATABLE_STATUSES = new Set(["Pending", "Rejected", "Withdrawn"]);

router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const projectId = req.query.projectId ? parsePositiveInt(req.query.projectId) : null;
        const request = pool.request();

        let whereClause = "";
        if (projectId) {
            request.input("ProjectID", sql.Int, projectId);
            whereClause = "WHERE prop.ProjectID = @ProjectID";
        }

        const result = await request.query(`
            SELECT
                prop.ProposalID,
                prop.FreelancerID,
                f.FullName AS FreelancerName,
                f.ProfileStatus AS FreelancerStatus,
                prop.ProjectID,
                pr.Title AS ProjectTitle,
                pr.Status AS ProjectStatus,
                c.FullName AS ClientName,
                prop.BidAmount,
                prop.ProposalText,
                prop.SubmittedDate,
                prop.Status
            FROM dbo.Proposal prop
            INNER JOIN dbo.Freelancer f ON prop.FreelancerID = f.FreelancerID
            INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
            INNER JOIN dbo.Client c ON pr.ClientID = c.ClientID
            ${whereClause}
            ORDER BY prop.ProposalID DESC
        `);

        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/", async (req, res) => {
    const freelancerId = parsePositiveInt(req.body.FreelancerID);
    const projectId = parsePositiveInt(req.body.ProjectID);
    const bidAmount = parsePositiveDecimal(req.body.BidAmount);
    const proposalText = parseRequiredString(req.body.ProposalText);

    if (!freelancerId || !projectId) {
        return res.status(400).json({ error: "Valid FreelancerID and ProjectID are required." });
    }
    if (!bidAmount) {
        return res.status(400).json({ error: "BidAmount must be greater than 0." });
    }
    if (!proposalText) {
        return res.status(400).json({ error: "ProposalText is required." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("FreelancerID", sql.Int, freelancerId)
            .input("ProjectID", sql.Int, projectId)
            .input("BidAmount", sql.Decimal(12, 2), bidAmount)
            .input("ProposalText", sql.NVarChar(sql.MAX), proposalText)
            .execute("dbo.usp_SubmitProposal");

        res.status(201).json({
            message: "Proposal Submitted",
            proposal: result.recordset[0]
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/:id/accept", async (req, res) => {
    const proposalId = parsePositiveInt(req.params.id);
    if (!proposalId) {
        return res.status(400).json({ error: "Invalid ProposalID." });
    }

    let startDate = null;
    if (req.body && req.body.StartDate) {
        startDate = parseDateOnly(req.body.StartDate);
        if (!startDate) {
            return res.status(400).json({ error: "StartDate must be a valid YYYY-MM-DD date." });
        }
    }

    try {
        const pool = await getConnection();
        const request = pool.request().input("ProposalID", sql.Int, proposalId);
        if (startDate) {
            request.input("StartDate", sql.Date, startDate);
        } else {
            request.input("StartDate", sql.Date, null);
        }

        const result = await request.execute("dbo.usp_AcceptProposalAndCreateAssignment");
        res.status(201).json({
            message: "Proposal Accepted & Assignment Created",
            assignment: result.recordset[0]
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.put("/:id/status", async (req, res) => {
    const proposalId = parsePositiveInt(req.params.id);
    const status = typeof req.body.Status === "string" ? req.body.Status.trim() : "";

    if (!proposalId) {
        return res.status(400).json({ error: "Invalid ProposalID." });
    }
    if (!VALID_UPDATABLE_STATUSES.has(status)) {
        return res.status(400).json({
            error: "Status must be Pending, Rejected, or Withdrawn. Use Accept to create an Assignment."
        });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ProposalID", sql.Int, proposalId)
            .input("Status", sql.VarChar(20), status)
            .query(`
                UPDATE dbo.Proposal
                SET Status = @Status
                WHERE ProposalID = @ProposalID AND Status <> 'Accepted'
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(409).json({
                error: "Proposal not found or already Accepted."
            });
        }
        res.json({ message: "Proposal Status Updated" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
