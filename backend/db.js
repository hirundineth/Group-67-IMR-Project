require("dotenv").config({
    path: require("path").resolve(__dirname, "..", ".env")
});

const sql = require("mssql");

const config = {
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    server: process.env.DB_SERVER,
    database: process.env.DB_NAME,
    options: {
        encrypt: true,
        trustServerCertificate: false
    }
};

async function getConnection() {
    const missingSettings = Object.entries({
        DB_USER: config.user,
        DB_PASSWORD: config.password,
        DB_SERVER: config.server,
        DB_NAME: config.database
    })
        .filter(([, value]) => !value)
        .map(([name]) => name);

    if (missingSettings.length > 0) {
        throw new Error(
            `Missing database settings: ${missingSettings.join(", ")}`
        );
    }

    return sql.connect(config);
}

module.exports = {
    sql,
    getConnection
};