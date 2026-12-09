const express = require("express");
const { getConnection } = require("../db");
const {
    sql,
    parsePositiveInt,
    parseRequiredString,
    parseOptionalString,
    handleSqlError
} = require("../utils/validation");

const router = express.Router();

const VALID_CLIENT_TYPES = new Set(["Individual", "Organization"]);

function validateClientBody(body) {
    const fullName = parseRequiredString(body.FullName, 100);
    if (!fullName || fullName.tooLong) {
        return { error: "FullName is required (max 100 chars)." };
    }
    const email = parseRequiredString(body.Email, 255);
    if (!email || email.tooLong) {
        return { error: "Email is required (max 255 chars)." };
    }
    const clientType =
        typeof body.ClientType === "string" ? body.ClientType.trim() : "";
    if (!VALID_CLIENT_TYPES.has(clientType)) {
        return { error: "ClientType must be Individual or Organization." };
    }
    const organizationName = parseOptionalString(body.OrganizationName, 150);
    if (organizationName && organizationName.tooLong) {
        return { error: "OrganizationName must be at most 150 characters." };
    }
    const phone = parseOptionalString(body.Phone, 30);
    if (phone && phone.tooLong) {
        return { error: "Phone must be at most 30 characters." };
    }

    return {
        data: {
            FullName: fullName,
            Email: email,
            OrganizationName: organizationName,
            Phone: phone,
            ClientType: clientType
        }
    };
}

function bindClientInputs(request, data) {
    return request
        .input("FullName", sql.NVarChar(100), data.FullName)
        .input("Email", sql.NVarChar(255), data.Email)
        .input("OrganizationName", sql.NVarChar(150), data.OrganizationName)
        .input("Phone", sql.NVarChar(30), data.Phone)
        .input("ClientType", sql.VarChar(20), data.ClientType);
}

router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const result = await pool.request().query(`
            SELECT ClientID, FullName, Email, OrganizationName, Phone, ClientType
            FROM dbo.Client
            ORDER BY ClientID DESC
        `);
        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/", async (req, res) => {
    const parsed = validateClientBody(req.body);
    if (parsed.error) return res.status(400).json({ error: parsed.error });

    try {
        const pool = await getConnection();
        const result = await bindClientInputs(pool.request(), parsed.data).query(`
            INSERT INTO dbo.Client (FullName, Email, OrganizationName, Phone, ClientType)
            OUTPUT INSERTED.ClientID
            VALUES (@FullName, @Email, @OrganizationName, @Phone, @ClientType)
        `);
        res.status(201).json({
            message: "Client Added",
            ClientID: result.recordset[0].ClientID
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.put("/:id", async (req, res) => {
    const id = parsePositiveInt(req.params.id);
    if (!id) return res.status(400).json({ error: "Invalid ClientID." });

    const parsed = validateClientBody(req.body);
    if (parsed.error) return res.status(400).json({ error: parsed.error });

    try {
        const pool = await getConnection();
        const result = await bindClientInputs(
            pool.request().input("ClientID", sql.Int, id),
            parsed.data
        ).query(`
            UPDATE dbo.Client
            SET FullName = @FullName,
                Email = @Email,
                OrganizationName = @OrganizationName,
                Phone = @Phone,
                ClientType = @ClientType
            WHERE ClientID = @ClientID
        `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Client not found." });
        }
        res.json({ message: "Client Updated" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.delete("/:id", async (req, res) => {
    const id = parsePositiveInt(req.params.id);
    if (!id) return res.status(400).json({ error: "Invalid ClientID." });

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ClientID", sql.Int, id)
            .query("DELETE FROM dbo.Client WHERE ClientID = @ClientID");

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Client not found." });
        }
        res.json({ message: "Client Deleted" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
