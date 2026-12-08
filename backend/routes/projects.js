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

const VALID_STATUSES = new Set([
    "Open",
    "In Progress",
    "Completed",
    "Cancelled"
]);
const VALID_PRIORITIES = new Set(["Low", "Medium", "High"]);

function validateProjectPayload(body, isUpdate) {
    const title = parseRequiredString(body.Title, 150);
    const description = parseRequiredString(body.Description);
    const clientId = parsePositiveInt(body.ClientID);
    const serviceId = parsePositiveInt(body.ServiceID);
    const budget = parsePositiveDecimal(body.Budget);
    const deadline = parseDateOnly(body.Deadline);
    const status =
        typeof body.Status === "string" && body.Status.trim()
            ? body.Status.trim()
            : "Open";

    if (!title || title.tooLong) {
        return { error: "Title is required and must be at most 150 characters." };
    }
    if (!description) {
        return { error: "Description is required." };
    }
    if (!clientId) {
        return { error: "A valid ClientID is required." };
    }
    if (!serviceId) {
        return { error: "A valid ServiceID is required." };
    }
    if (!budget) {
        return { error: "Budget must be greater than 0." };
    }
    if (!deadline) {
        return { error: "Deadline must be a valid YYYY-MM-DD date." };
    }
    if ((isUpdate || body.Status !== undefined) && !VALID_STATUSES.has(status)) {
        return {
            error: "Status must be one of: Open, In Progress, Completed, Cancelled."
        };
    }

    return {
        data: {
            Title: title,
            Description: description,
            ClientID: clientId,
            ServiceID: serviceId,
            Budget: budget,
            Deadline: deadline,
            Status: status
        }
    };
}

function bindProjectInputs(request, data) {
    return request
        .input("ClientID", sql.Int, data.ClientID)
        .input("ServiceID", sql.Int, data.ServiceID)
        .input("Title", sql.NVarChar(150), data.Title)
        .input("Description", sql.NVarChar(sql.MAX), data.Description)
        .input("Budget", sql.Decimal(12, 2), data.Budget)
        .input("Deadline", sql.Date, data.Deadline)
        .input("Status", sql.VarChar(20), data.Status);
}

// GET DROPDOWN OPTIONS (Clients, AI Services, AI Skills)
router.get("/options", async (req, res) => {
    try {
        const pool = await getConnection();
        const [clientsResult, servicesResult, skillsResult] = await Promise.all([
            pool.request().query(`
                SELECT ClientID, FullName, OrganizationName, ClientType
                FROM dbo.Client
                ORDER BY FullName ASC
            `),
            pool.request().query(`
                SELECT ServiceID, ServiceName
                FROM dbo.AI_Service
                ORDER BY ServiceName ASC
            `),
            pool.request().query(`
                SELECT SkillID, SkillName
                FROM dbo.AI_Skill
                ORDER BY SkillName ASC
            `)
        ]);

        res.json({
            clients: clientsResult.recordset,
            services: servicesResult.recordset,
            skills: skillsResult.recordset
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// GET ALL PROJECTS
router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const result = await pool.request().query(`
            SELECT
                p.ProjectID,
                p.Title,
                p.Description,
                p.Budget,
                p.PostedDate,
                CONVERT(VARCHAR(10), p.Deadline, 23) AS Deadline,
                p.Status,
                p.ClientID,
                c.FullName AS ClientName,
                c.OrganizationName,
                p.ServiceID,
                s.ServiceName
            FROM dbo.Project p
            INNER JOIN dbo.Client c ON p.ClientID = c.ClientID
            INNER JOIN dbo.AI_Service s ON p.ServiceID = s.ServiceID
            ORDER BY p.ProjectID DESC
        `);

        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

// GET PROJECT DETAILS (Requirements + Required Skills)
router.get("/:id/details", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    if (!projectId) {
        return res.status(400).json({ error: "Invalid ProjectID." });
    }

    try {
        const pool = await getConnection();
        const [reqRes, skillRes] = await Promise.all([
            pool
                .request()
                .input("ProjectID", sql.Int, projectId)
                .query(`
                    SELECT RequirementID, ProjectID, RequirementText, Priority
                    FROM dbo.Project_Requirement
                    WHERE ProjectID = @ProjectID
                    ORDER BY RequirementID ASC
                `),
            pool
                .request()
                .input("ProjectID", sql.Int, projectId)
                .query(`
                    SELECT ps.ProjectID, ps.SkillID, sk.SkillName
                    FROM dbo.Project_Skill ps
                    INNER JOIN dbo.AI_Skill sk ON ps.SkillID = sk.SkillID
                    WHERE ps.ProjectID = @ProjectID
                    ORDER BY sk.SkillName ASC
                `)
        ]);

        res.json({
            requirements: reqRes.recordset,
            skills: skillRes.recordset
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// SEARCH MATCHING FREELANCERS FOR PROJECT
router.get("/:id/matching-freelancers", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    if (!projectId) {
        return res.status(400).json({ error: "Invalid ProjectID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ProjectID", sql.Int, projectId)
            .execute("dbo.usp_SearchMatchingFreelancersForProject");

        res.json(result.recordset);
    } catch (error) {
        handleSqlError(res, error);
    }
});

// ADD PROJECT
router.post("/", async (req, res) => {
    const parsed = validateProjectPayload(req.body, false);
    if (parsed.error) {
        return res.status(400).json({ error: parsed.error });
    }

    try {
        const pool = await getConnection();
        const result = await bindProjectInputs(pool.request(), parsed.data).query(`
            INSERT INTO dbo.Project (
                ClientID,
                ServiceID,
                Title,
                Description,
                Budget,
                Deadline,
                Status
            )
            OUTPUT INSERTED.ProjectID
            VALUES (
                @ClientID,
                @ServiceID,
                @Title,
                @Description,
                @Budget,
                @Deadline,
                @Status
            )
        `);

        res.status(201).json({
            message: "Project Added",
            ProjectID: result.recordset[0].ProjectID
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// UPDATE PROJECT
router.put("/:id", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    if (!projectId) {
        return res.status(400).json({ error: "Invalid ProjectID." });
    }

    const parsed = validateProjectPayload(req.body, true);
    if (parsed.error) {
        return res.status(400).json({ error: parsed.error });
    }

    try {
        const pool = await getConnection();
        const result = await bindProjectInputs(
            pool.request().input("ProjectID", sql.Int, projectId),
            parsed.data
        ).query(`
            UPDATE dbo.Project
            SET
                ClientID = @ClientID,
                ServiceID = @ServiceID,
                Title = @Title,
                Description = @Description,
                Budget = @Budget,
                Deadline = @Deadline,
                Status = @Status
            WHERE ProjectID = @ProjectID
        `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Project not found." });
        }

        res.json({ message: "Project Updated" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// DELETE PROJECT
router.delete("/:id", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    if (!projectId) {
        return res.status(400).json({ error: "Invalid ProjectID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ProjectID", sql.Int, projectId)
            .query("DELETE FROM dbo.Project WHERE ProjectID = @ProjectID");

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Project not found." });
        }

        res.json({ message: "Project Deleted" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// ADD PROJECT REQUIREMENT
router.post("/:id/requirements", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    const reqText = parseRequiredString(req.body.RequirementText, 1000);
    const priority =
        typeof req.body.Priority === "string" ? req.body.Priority.trim() : "";

    if (!projectId) {
        return res.status(400).json({ error: "Invalid ProjectID." });
    }
    if (!reqText || reqText.tooLong) {
        return res.status(400).json({
            error: "RequirementText is required and must be at most 1000 characters."
        });
    }
    if (!VALID_PRIORITIES.has(priority)) {
        return res.status(400).json({ error: "Priority must be Low, Medium, or High." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ProjectID", sql.Int, projectId)
            .input("RequirementText", sql.NVarChar(1000), reqText)
            .input("Priority", sql.VarChar(10), priority)
            .query(`
                INSERT INTO dbo.Project_Requirement (ProjectID, RequirementText, Priority)
                OUTPUT INSERTED.RequirementID
                VALUES (@ProjectID, @RequirementText, @Priority)
            `);
        res.status(201).json({
            message: "Requirement Added",
            RequirementID: result.recordset[0].RequirementID
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// DELETE PROJECT REQUIREMENT
router.delete("/:id/requirements/:reqId", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    const reqId = parsePositiveInt(req.params.reqId);
    if (!projectId || !reqId) {
        return res.status(400).json({ error: "Invalid ProjectID or RequirementID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ProjectID", sql.Int, projectId)
            .input("RequirementID", sql.Int, reqId)
            .query(`
                DELETE FROM dbo.Project_Requirement
                WHERE ProjectID = @ProjectID AND RequirementID = @RequirementID
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Requirement not found." });
        }
        res.json({ message: "Requirement Deleted" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// ADD REQUIRED SKILL TO PROJECT
router.post("/:id/skills", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    const skillId = parsePositiveInt(req.body.SkillID);
    if (!projectId || !skillId) {
        return res.status(400).json({ error: "Valid ProjectID and SkillID are required." });
    }

    try {
        const pool = await getConnection();
        await pool
            .request()
            .input("ProjectID", sql.Int, projectId)
            .input("SkillID", sql.Int, skillId)
            .query(`
                IF NOT EXISTS (
                    SELECT 1 FROM dbo.Project_Skill
                    WHERE ProjectID = @ProjectID AND SkillID = @SkillID
                )
                    INSERT INTO dbo.Project_Skill (ProjectID, SkillID)
                    VALUES (@ProjectID, @SkillID)
            `);
        res.status(201).json({ message: "Required Skill Added" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

// REMOVE REQUIRED SKILL FROM PROJECT
router.delete("/:id/skills/:skillId", async (req, res) => {
    const projectId = parsePositiveInt(req.params.id);
    const skillId = parsePositiveInt(req.params.skillId);
    if (!projectId || !skillId) {
        return res.status(400).json({ error: "Invalid ProjectID or SkillID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("ProjectID", sql.Int, projectId)
            .input("SkillID", sql.Int, skillId)
            .query(`
                DELETE FROM dbo.Project_Skill
                WHERE ProjectID = @ProjectID AND SkillID = @SkillID
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Project skill mapping not found." });
        }
        res.json({ message: "Required Skill Removed" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
