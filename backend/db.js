const sql = require("mssql");

const config = {

    user: " teamdev",
    password: "control@group67",

    server: "hirun-sql-server01.database.windows.net",

    database: "AIFreelancingDB",

    options: {
        encrypt: false,
        trustServerCertificate: true
    }
};

async function getConnection() {

    try {

        let pool =
        await sql.connect(config);

        return pool;

    } catch(error) {

        console.log(error);
    }
}

module.exports = {
    sql,
    getConnection
};