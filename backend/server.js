const express = require("express");
const cors = require("cors");
const path = require("path");

const { createCatalogRouter } = require("./routes/catalogRouter");
const projectRoutes = require("./routes/projects");
const freelancerRoutes = require("./routes/freelancers");
const clientRoutes = require("./routes/clients");
const proposalRoutes = require("./routes/proposals");
const assignmentRoutes = require("./routes/assignments");
const paymentRoutes = require("./routes/payments");
const reviewRoutes = require("./routes/reviews");
const reportRoutes = require("./routes/reports");

const app = express();

app.use(cors());
app.use(express.json());

app.use("/projects", projectRoutes);
app.use("/freelancers", freelancerRoutes);
app.use("/clients", clientRoutes);
app.use(
    "/skills",
    createCatalogRouter({
        table: "AI_Skill",
        idCol: "SkillID",
        nameCol: "SkillName",
        label: "AI Skill"
    })
);
app.use(
    "/services",
    createCatalogRouter({
        table: "AI_Service",
        idCol: "ServiceID",
        nameCol: "ServiceName",
        label: "AI Service"
    })
);
app.use("/proposals", proposalRoutes);
app.use("/assignments", assignmentRoutes);
app.use("/payments", paymentRoutes);
app.use("/reviews", reviewRoutes);
app.use("/reports", reportRoutes);

app.use(express.static(path.join(__dirname, "..", "frontend")));

const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
    console.log(`Server running on port ${PORT}`);
});
