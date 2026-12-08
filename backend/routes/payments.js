const express = require("express");
const { getConnection } = require("../db");
const {
    sql,
    parsePositiveInt,
    parsePositiveDecimal,
    parseRequiredString,
    parseOptionalString,
    handleSqlError
} = require("../utils/validation");

const router = express.Router();

const VALID_PAYMENT_STATUSES = new Set([
    "Pending",
    "Successful",
    "Failed",
    "Refunded"
]);

router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const result = await pool.request().query(`
            SELECT
                pay.PaymentID,
                pay.AssignmentID,
                pr.ProjectID,
                pr.Title AS ProjectTitle,
                f.FullName AS FreelancerName,
                c.FullName AS ClientName,
                a.AgreedAmount,
                pay.Amount,
                pay.PaymentDate,
                pay.Status,
                pay.PaymentMethod,
                pay.TransactionRef
            FROM dbo.Payment pay
            INNER JOIN dbo.Assignment a ON pay.AssignmentID = a.AssignmentID
            INNER JOIN dbo.Proposal prop ON a.ProposalID = prop.ProposalID
            INNER JOIN dbo.Project pr ON prop.ProjectID = pr.ProjectID
            INNER JOIN dbo.Freelancer f ON prop.FreelancerID = f.FreelancerID
            INNER JOIN dbo.Client c ON pr.ClientID = c.ClientID
            ORDER BY pay.PaymentID DESC
        `);
        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/", async (req, res) => {
    const assignmentId = parsePositiveInt(req.body.AssignmentID);
    const amount = parsePositiveDecimal(req.body.Amount);
    const paymentMethod = parseRequiredString(req.body.PaymentMethod, 30);
    const status =
        typeof req.body.Status === "string" && req.body.Status.trim()
            ? req.body.Status.trim()
            : "Successful";
    const transactionRef = parseOptionalString(req.body.TransactionRef, 100);

    if (!assignmentId) {
        return res.status(400).json({ error: "Valid AssignmentID is required." });
    }
    if (!amount) {
        return res.status(400).json({ error: "Amount must be greater than 0." });
    }
    if (!paymentMethod || paymentMethod.tooLong) {
        return res.status(400).json({ error: "PaymentMethod is required (max 30 chars)." });
    }
    if (!VALID_PAYMENT_STATUSES.has(status)) {
        return res.status(400).json({
            error: "Status must be Pending, Successful, Failed, or Refunded."
        });
    }
    if (transactionRef && transactionRef.tooLong) {
        return res.status(400).json({ error: "TransactionRef must be at most 100 chars." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("AssignmentID", sql.Int, assignmentId)
            .input("Amount", sql.Decimal(12, 2), amount)
            .input("PaymentMethod", sql.VarChar(30), paymentMethod)
            .input("Status", sql.VarChar(20), status)
            .input("TransactionRef", sql.NVarChar(100), transactionRef)
            .execute("dbo.usp_RecordPayment");

        res.status(201).json({
            message: "Payment Recorded",
            payment: result.recordset[0]
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.put("/:id/status", async (req, res) => {
    const paymentId = parsePositiveInt(req.params.id);
    const status = typeof req.body.Status === "string" ? req.body.Status.trim() : "";

    if (!paymentId) {
        return res.status(400).json({ error: "Invalid PaymentID." });
    }
    if (!VALID_PAYMENT_STATUSES.has(status)) {
        return res.status(400).json({
            error: "Status must be Pending, Successful, Failed, or Refunded."
        });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("PaymentID", sql.Int, paymentId)
            .input("Status", sql.VarChar(20), status)
            .query(`
                UPDATE dbo.Payment
                SET Status = @Status
                WHERE PaymentID = @PaymentID
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Payment not found." });
        }
        res.json({ message: "Payment Status Updated" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
