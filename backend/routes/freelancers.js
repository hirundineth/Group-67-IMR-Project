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

const VALID_PROFILE_STATUSES = new Set(["Active", "Inactive"]);
const VALID_PROFICIENCIES = new Set([
    "Beginner",
    "Intermediate",
    "Advanced",
    "Expert"
]);

function validateFreelancerBody(body) {
    const fullName = parseRequiredString(body.FullName, 100);
    if (!fullName || fullName.tooLong) {
        return { error: "FullName is required (max 100 chars)." };
    }
    const email = parseRequiredString(body.Email, 255);
    if (!email || email.tooLong) {
        return { error: "Email is required (max 255 chars)." };
    }
    const bio = parseOptionalString(body.Bio, 1000);
    if (bio && bio.tooLong) {
        return { error: "Bio must be at most 1000 characters." };
    }
    const phone = parseOptionalString(body.Phone, 30);
    if (phone && phone.tooLong) {
        return { error: "Phone must be at most 30 characters." };
    }
    let hourlyRate = null;
    if (body.HourlyRate !== undefined && body.HourlyRate !== null && body.HourlyRate !== "") {
        hourlyRate = parsePositiveDecimal(body.HourlyRate);
        if (!hourlyRate) {
            return { error: "HourlyRate must be greater than 0." };
        }
    }
    const profileStatus =
        typeof body.ProfileStatus === "string" && body.ProfileStatus.trim()
            ? body.ProfileStatus.trim()
            : "Active";
    if (!VALID_PROFILE_STATUSES.has(profileStatus)) {
        return { error: "ProfileStatus must be Active or Inactive." };
    }

    return {
        data: {
            FullName: fullName,
            Email: email,
            Bio: bio,
            Phone: phone,
            HourlyRate: hourlyRate,
            ProfileStatus: profileStatus
        }
    };
}

function bindFreelancerInputs(request, data) {
    return request
        .input("FullName", sql.NVarChar(100), data.FullName)
        .input("Email", sql.NVarChar(255), data.Email)
        .input("Bio", sql.NVarChar(1000), data.Bio)
        .input("Phone", sql.NVarChar(30), data.Phone)
        .input("HourlyRate", sql.Decimal(12, 2), data.HourlyRate)
        .input("ProfileStatus", sql.VarChar(20), data.ProfileStatus);
}

router.get("/", async (req, res) => {
    try {
        const pool = await getConnection();
        const [freelancersRes, skillsRes, servicesRes] = await Promise.all([
            pool.request().query(`
                SELECT FreelancerID, FullName, Email, Bio, Phone, HourlyRate, ProfileStatus
                FROM dbo.Freelancer
                ORDER BY FreelancerID DESC
            `),
            pool.request().query(`
                SELECT fs.FreelancerID, fs.SkillID, s.SkillName, fs.ProficiencyLevel
                FROM dbo.Freelancer_Skill fs
                INNER JOIN dbo.AI_Skill s ON fs.SkillID = s.SkillID
                ORDER BY s.SkillName ASC
            `),
            pool.request().query(`
                SELECT fsrv.FreelancerID, fsrv.ServiceID, sv.ServiceName
                FROM dbo.Freelancer_Service fsrv
                INNER JOIN dbo.AI_Service sv ON fsrv.ServiceID = sv.ServiceID
                ORDER BY sv.ServiceName ASC
            `)
        ]);

        const skillsByFreelancer = new Map();
        for (const row of skillsRes.recordset) {
            if (!skillsByFreelancer.has(row.FreelancerID)) {
                skillsByFreelancer.set(row.FreelancerID, []);
            }
            skillsByFreelancer.get(row.FreelancerID).push({
                SkillID: row.SkillID,
                SkillName: row.SkillName,
                ProficiencyLevel: row.ProficiencyLevel
            });
        }

        const servicesByFreelancer = new Map();
        for (const row of servicesRes.recordset) {
            if (!servicesByFreelancer.has(row.FreelancerID)) {
                servicesByFreelancer.set(row.FreelancerID, []);
            }
            servicesByFreelancer.get(row.FreelancerID).push({
                ServiceID: row.ServiceID,
                ServiceName: row.ServiceName
            });
        }

        const result = freelancersRes.recordset.map((f) => ({
            ...f,
            skills: skillsByFreelancer.get(f.FreelancerID) || [],
            services: servicesByFreelancer.get(f.FreelancerID) || []
        }));

        res.json(result);
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/", async (req, res) => {
    const parsed = validateFreelancerBody(req.body);
    if (parsed.error) {
        return res.status(400).json({ error: parsed.error });
    }

    try {
        const pool = await getConnection();
        const result = await bindFreelancerInputs(pool.request(), parsed.data).query(`
            INSERT INTO dbo.Freelancer (FullName, Email, Bio, Phone, HourlyRate, ProfileStatus)
            OUTPUT INSERTED.FreelancerID
            VALUES (@FullName, @Email, @Bio, @Phone, @HourlyRate, @ProfileStatus)
        `);
        res.status(201).json({
            message: "Freelancer Added",
            FreelancerID: result.recordset[0].FreelancerID
        });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.put("/:id", async (req, res) => {
    const id = parsePositiveInt(req.params.id);
    if (!id) return res.status(400).json({ error: "Invalid FreelancerID." });

    const parsed = validateFreelancerBody(req.body);
    if (parsed.error) return res.status(400).json({ error: parsed.error });

    try {
        const pool = await getConnection();
        const result = await bindFreelancerInputs(
            pool.request().input("FreelancerID", sql.Int, id),
            parsed.data
        ).query(`
            UPDATE dbo.Freelancer
            SET FullName = @FullName,
                Email = @Email,
                Bio = @Bio,
                Phone = @Phone,
                HourlyRate = @HourlyRate,
                ProfileStatus = @ProfileStatus
            WHERE FreelancerID = @FreelancerID
        `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Freelancer not found." });
        }
        res.json({ message: "Freelancer Updated" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.delete("/:id", async (req, res) => {
    const id = parsePositiveInt(req.params.id);
    if (!id) return res.status(400).json({ error: "Invalid FreelancerID." });

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("FreelancerID", sql.Int, id)
            .query("DELETE FROM dbo.Freelancer WHERE FreelancerID = @FreelancerID");

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Freelancer not found." });
        }
        res.json({ message: "Freelancer Deleted" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/:id/skills", async (req, res) => {
    const freelancerId = parsePositiveInt(req.params.id);
    const skillId = parsePositiveInt(req.body.SkillID);
    const level =
        typeof req.body.ProficiencyLevel === "string"
            ? req.body.ProficiencyLevel.trim()
            : "";

    if (!freelancerId || !skillId) {
        return res.status(400).json({ error: "Valid FreelancerID and SkillID are required." });
    }
    if (!VALID_PROFICIENCIES.has(level)) {
        return res.status(400).json({
            error: "ProficiencyLevel must be Beginner, Intermediate, Advanced, or Expert."
        });
    }

    try {
        const pool = await getConnection();
        await pool
            .request()
            .input("FreelancerID", sql.Int, freelancerId)
            .input("SkillID", sql.Int, skillId)
            .input("ProficiencyLevel", sql.VarChar(20), level)
            .query(`
                IF EXISTS (
                    SELECT 1 FROM dbo.Freelancer_Skill
                    WHERE FreelancerID = @FreelancerID AND SkillID = @SkillID
                )
                    UPDATE dbo.Freelancer_Skill
                    SET ProficiencyLevel = @ProficiencyLevel
                    WHERE FreelancerID = @FreelancerID AND SkillID = @SkillID
                ELSE
                    INSERT INTO dbo.Freelancer_Skill (FreelancerID, SkillID, ProficiencyLevel)
                    VALUES (@FreelancerID, @SkillID, @ProficiencyLevel)
            `);
        res.status(201).json({ message: "Freelancer Skill Saved" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.delete("/:id/skills/:skillId", async (req, res) => {
    const freelancerId = parsePositiveInt(req.params.id);
    const skillId = parsePositiveInt(req.params.skillId);
    if (!freelancerId || !skillId) {
        return res.status(400).json({ error: "Invalid FreelancerID or SkillID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("FreelancerID", sql.Int, freelancerId)
            .input("SkillID", sql.Int, skillId)
            .query(`
                DELETE FROM dbo.Freelancer_Skill
                WHERE FreelancerID = @FreelancerID AND SkillID = @SkillID
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Freelancer skill mapping not found." });
        }
        res.json({ message: "Skill Removed" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.post("/:id/services", async (req, res) => {
    const freelancerId = parsePositiveInt(req.params.id);
    const serviceId = parsePositiveInt(req.body.ServiceID);
    if (!freelancerId || !serviceId) {
        return res.status(400).json({ error: "Valid FreelancerID and ServiceID are required." });
    }

    try {
        const pool = await getConnection();
        await pool
            .request()
            .input("FreelancerID", sql.Int, freelancerId)
            .input("ServiceID", sql.Int, serviceId)
            .query(`
                IF NOT EXISTS (
                    SELECT 1 FROM dbo.Freelancer_Service
                    WHERE FreelancerID = @FreelancerID AND ServiceID = @ServiceID
                )
                    INSERT INTO dbo.Freelancer_Service (FreelancerID, ServiceID)
                    VALUES (@FreelancerID, @ServiceID)
            `);
        res.status(201).json({ message: "Freelancer Service Added" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

router.delete("/:id/services/:serviceId", async (req, res) => {
    const freelancerId = parsePositiveInt(req.params.id);
    const serviceId = parsePositiveInt(req.params.serviceId);
    if (!freelancerId || !serviceId) {
        return res.status(400).json({ error: "Invalid FreelancerID or ServiceID." });
    }

    try {
        const pool = await getConnection();
        const result = await pool
            .request()
            .input("FreelancerID", sql.Int, freelancerId)
            .input("ServiceID", sql.Int, serviceId)
            .query(`
                DELETE FROM dbo.Freelancer_Service
                WHERE FreelancerID = @FreelancerID AND ServiceID = @ServiceID
            `);

        if (result.rowsAffected[0] === 0) {
            return res.status(404).json({ error: "Freelancer service mapping not found." });
        }
        res.json({ message: "Service Removed" });
    } catch (error) {
        handleSqlError(res, error);
    }
});

module.exports = router;
