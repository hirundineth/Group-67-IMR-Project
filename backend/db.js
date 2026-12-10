require("dotenv").config({
    path: require("path").resolve(__dirname, "..", ".env")
});

const sql = require("mssql");

function parseBool(value, fallback) {
    if (value === undefined || value === "") return fallback;
    return value.toLowerCase() === "true";
}

function buildConfig() {
    const rawServer = (process.env.DB_SERVER || "").trim();
    let server = rawServer;
    let instanceName;

    if (rawServer.includes("\\")) {
        const [host, instance] = rawServer.split("\\");
        server = host === "." ? "localhost" : host;
        instanceName = instance;
    } else if (rawServer === ".") {
        server = "localhost";
    }

    const isLocal =
        server.toLowerCase() === "localhost" ||
        server === "127.0.0.1" ||
        Boolean(instanceName);

    const options = {
        encrypt: parseBool(process.env.DB_ENCRYPT, !isLocal),
        trustServerCertificate: parseBool(
            process.env.DB_TRUST_SERVER_CERTIFICATE,
            isLocal
        )
    };

    if (instanceName) {
        options.instanceName = instanceName;
    }

    const config = {
        user: process.env.DB_USER,
        password: process.env.DB_PASSWORD,
        server,
        database: process.env.DB_NAME,
        options
    };

    if (process.env.DB_PORT && !instanceName) {
        config.port = Number(process.env.DB_PORT);
    }

    return config;
}

const config = buildConfig();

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
