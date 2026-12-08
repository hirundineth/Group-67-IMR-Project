const express = require("express");
const { getConnection } = require("../db");
const {
    sql,
    parsePositiveInt,
    parseOptionalString,
    handleSqlError
} = require("../utils/validation");

const router = express.Router();

const VALID_ROLES = new Set(["Client", "Freelancer"]);

router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const result = await pool.request().query(`
            SELECT
                r.ReviewID,
                r.AssignmentID,
                pr.ProjectID,
                pr.Title AS ProjectTitle,
                c.FullName AS ClientName,
                f.FullName AS FreelancerName,
                r.ReviewerRole,
                r.Rating,
                r.Comment,
                r.ReviewDate
            FROM dbo.Review r
            INNER JOIN dbo.Assignment a ON r.AssignmentID = a.AssignmentID
            INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
            INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
            INNER JOIN dbo.Client c ON pr.ClientID = c.ClientID
            INNER JOIN dbo.Freelancer f ON prop.FreelancerID = f.FreelancerID
            ORDER BY r.ReviewID DESC
        `);
        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/", async (req, res) => {
    const assignmentId = parsePositiveInt(req.body.AssignmentID);
    const reviewerRole =
        typeof req.body.ReviewerRole === "string"
            ? req.body.ReviewerRole.trim()
            : "";
    const rating = parsePositiveInt(req.body.Rating);
    const comment = parseOptionalString(req.body.Comment, 1000);

    if (!assignmentId) {
        return res.status(400).json({ error: "Valid AssignmentID is required." });
    }
    if (!VALID_ROLES.has(reviewerRole)) {
        return res.status(400).json({ error: "ReviewerRole must be Client or Freelancer." });
    }
    if (!rating || rating < 1 || rating > 5) {
        return res.status(400).json({ error: "Rating must be an integer between 1 and 5." });
    }
    if (comment && comment.tooLong) {
        return res.status(400).json({ error: "Comment must be at most 1000 characters." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("AssignmentID", sql.Int, assignmentId)
            .input("ReviewerRole", sql.VarChar(25), reviewerRole)
            .input("Rating", sql.Int, rating)
            .input("Comment", sql.NVarChar(1000), comment)
            .query(`
                INSERT INTO dbo.Review (AssignmentID, ReviewerRole, Rating, Comment)
                OUTPUT INSERTED.ReviewID
                VALUES (@AssignmentID, @ReviewerRole, @Rating, @Comment)
            `);
        res.status(201).json({
            message: "Review Submitted",
            ReviewID: result.recordset[0].ReviewID
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.delete("/:id", async (req, res) => {
    const reviewId = parsePositiveInt(req.params.id);
    if (!reviewId) {
        return res.status(400).json({ error: "Invalid ReviewID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ReviewID", sql.Int, reviewId)
            .query("DELETE FROM dbo.Review WHERE ReviewID = @ReviewID");

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Review not found." });
        }
        res.json({ message: "Review Deleted" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
