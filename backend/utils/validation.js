const { sql } = require("../db");

function parsePositiveInt(value) {
    const num = Number(value);
    return Number.isInteger(num) && num > 0 ? num : null;
}

function parsePositiveDecimal(value) {
    const num = Number(value);
    return Number.isFinite(num) && num > 0 ? Number(num.toFixed(2)) : null;
}

function parseOptionalString(value, maxLen) {
    if (value === undefined || value === null) return null;
    const trimmed = String(value).trim();
    if (!trimmed) return null;
    if (maxLen && trimmed.length > maxLen) {
        return { tooLong: true };
    }
    return trimmed;
}

function parseRequiredString(value, maxLen) {
    if (typeof value !== "string") return null;
    const trimmed = value.trim();
    if (!trimmed) return null;
    if (maxLen && trimmed.length > maxLen) {
        return { tooLong: true };
    }
    return trimmed;
}

function parseDateOnly(value) {
    if (typeof value !== "string") return null;
    const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value.trim());
    if (!match) return null;

    const year = Number(match[1]);
    const month = Number(match[2]);
    const day = Number(match[3]);
    const date = new Date(Date.UTC(year, month - 1, day));

    if (
        date.getUTCFullYear() !== year ||
        date.getUTCMonth() !== month - 1 ||
        date.getUTCDate() !== day
    ) {
        return null;
    }

    return date;
}

function handleSqlError(res, error) {
    const code = error && error.number;
    if (code === 2627 || code === 2601) {
        return res.status(409).json({
            error: "A record with this unique value already exists."
        });
    }
    if (code === 547) {
        return res.status(409).json({
            error: "Operation blocked because related records exist or a referenced record was not found."
        });
    }
    if (code === 50006 || code === 50107 || code === 50204) {
        return res.status(409).json({ error: error.message });
    }
    if (code >= 50001 && code <= 50999) {
        return res.status(400).json({ error: error.message });
    }
    return res.status(500).json({ error: error.message });
}

module.exports = {
    sql,
    parsePositiveInt,
    parsePositiveDecimal,
    parseOptionalString,
    parseRequiredString,
    parseDateOnly,
    handleSqlError
};
