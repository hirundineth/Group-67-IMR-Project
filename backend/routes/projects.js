const express = require("express");

const router = express.Router();

const { sql, getConnection }
= require("../db");


// GET ALL PROJECTS
router.get("/", async (req,res)=>{

    try {

        const pool =
        await getConnection();

        const result =
        await pool.request()
        .query("SELECT * FROM Projects");

        res.json(result.recordset);

    } catch(error){

        res.status(500).send(error.message);
    }
});


// ADD PROJECT
router.post("/", async (req,res)=>{

    try {

        const { ProjectName, ClientName }
        = req.body;

        const pool =
        await getConnection();

        await pool.request()

        .input(
            "ProjectName",
            sql.VarChar,
            ProjectName
        )

        .input(
            "ClientName",
            sql.VarChar,
            ClientName
        )

        .query(`
            INSERT INTO Projects
            (ProjectName, ClientName)

            VALUES
            (@ProjectName, @ClientName)
        `);

        res.send("Project Added");

    } catch(error){

        res.status(500).send(error.message);
    }
});


// UPDATE PROJECT
router.put("/:id", async (req,res)=>{

    try {

        const { ProjectName, ClientName }
        = req.body;

        const pool =
        await getConnection();

        await pool.request()

        .input(
            "ProjectID",
            sql.Int,
            req.params.id
        )

        .input(
            "ProjectName",
            sql.VarChar,
            ProjectName
        )

        .input(
            "ClientName",
            sql.VarChar,
            ClientName
        )

        .query(`
            UPDATE Projects

            SET
            ProjectName=@ProjectName,
            ClientName=@ClientName

            WHERE ProjectID=@ProjectID
        `);

        res.send("Project Updated");

    } catch(error){

        res.status(500).send(error.message);
    }
});


// DELETE PROJECT
router.delete("/:id", async (req,res)=>{

    try {

        const pool =
        await getConnection();

        await pool.request()

        .input(
            "ProjectID",
            sql.Int,
            req.params.id
        )

        .query(`
            DELETE FROM Projects
            WHERE ProjectID=@ProjectID
        `);

        res.send("Project Deleted");

    } catch(error){

        res.status(500).send(error.message);
    }
});

module.exports = router;