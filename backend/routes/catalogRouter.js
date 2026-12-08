const express = require("express");
const { getConnection } = require("../db");
const {
    sql,
    parsePositiveInt,
    parseRequiredString,
    parseOptionalString,
    handleSqlError
} = require("../utils/validation");

/**
 * Creates a standard CRUD router for catalog tables (AI_Skill, AI_Service).
 */
function createCatalogRouter({ table, idCol, nameCol, label }) {
    const router = express.Router();

    function validateCatalogBody(body) {
        const name = parseRequiredString(body[nameCol], 100);
        if (!name || name.tooLong) {
            return {
                error: `${nameCol} is required and must be at most 100 characters.`
            };
        }
        const description = parseOptionalString(body.Description, 500);
        if (description && description.tooLong) {
            return { error: "Description must be at most 500 characters." };
        }
        return { data: { name, description } };
    }

    router.get("/", async (req, res) => {
        try {
            const pool = await getConnection();
            const result = await pool.request().query(`
                SELECT ${idCol}, ${nameCol}, Description
                FROM dbo.${table}
                ORDER BY ${nameCol} ASC
            `);
            res.json(result.recordset);
        } catch (error) {
            handleSqlError(res, error);
        }
    });

    router.post("/", async (req, res) => {
        const parsed = validateCatalogBody(req.body);
        if (parsed.error) {
            return res.status(400).json({ error: parsed.error });
        }

        try {
            const pool = await getConnection();
            const result = await pool
                .request()
                .input("Name", sql.NVarChar(100), parsed.data.name)
                .input("Description", sql.NVarChar(500), parsed.data.description)
                .query(`
                    INSERT INTO dbo.${table} (${nameCol}, Description)
                    OUTPUT INSERTED.${idCol}
                    VALUES (@Name, @Description)
                `);
            res.status(201).json({
                message: `${label} Added`,
                [idCol]: result.recordset[0][idCol]
            });
        } catch (error) {
            handleSqlError(res, error);
        }
    });

    router.put("/:id", async (req, res) => {
        const id = parsePositiveInt(req.params.id);
        if (!id) {
            return res.status(400).json({ error: `Invalid ${idCol}.` });
        }

        const parsed = validateCatalogBody(req.body);
        if (parsed.error) {
            return res.status(400).json({ error: parsed.error });
        }

        try {
            const pool = await getConnection();
            const result = await pool
                .request()
                .input("ID", sql.Int, id)
                .input("Name", sql.NVarChar(100), parsed.data.name)
                .input("Description", sql.NVarChar(500), parsed.data.description)
                .query(`
                    UPDATE dbo.${table}
                    SET ${nameCol} = @Name, Description = @Description
                    WHERE ${idCol} = @ID
                `);

            if (result.rowsAffected[0] === 0) {
                return res.status(404).json({ error: `${label} not found.` });
            }
            res.json({ message: `${label} Updated` });
        } catch (error) {
            handleSqlError(res, error);
        }
    });

    router.delete("/:id", async (req, res) => {
        const id = parsePositiveInt(req.params.id);
        if (!id) {
            return res.status(400).json({ error: `Invalid ${idCol}.` });
        }

        try {
            const pool = await getConnection();
            const result = await pool
                .request()
                .input("ID", sql.Int, id)
                .query(`DELETE FROM dbo.${table} WHERE ${idCol} = @ID`);

            if (result.rowsAffected[0] === 0) {
                return res.status(404).json({ error: `${label} not found.` });
            }
            res.json({ message: `${label} Deleted` });
        } catch (error) {
            handleSqlError(res, error);
        }
    });

    return router;
}

module.exports = { createCatalogRouter };
