const REPORT_TITLES = {
    topFreelancers: "Report 1: Top Ranked Freelancers by Earnings & Rating",
    clientBudgets: "Report 2: Client Budgets, Contracted Amounts & Remaining Balances",
    serviceDemand: "Report 3: AI Service Demand & Platform Fee Revenue",
    skillGap: "Report 4: AI Skill Demand vs. Active Freelancer Supply",
    paymentBreakdown: "Report 5: Payment Method & Status Breakdown",
    proposalCompetitiveness: "Report 6: Project Proposal Competitiveness & Budget Savings",
    projectPayments: "Database View: vw_ProjectPaymentSummary",
    freelancerSkillsOverview: "Database View: vw_FreelancerSkillAndRatingOverview"
};

let reportsCache = {};
let activeReportKey = "topFreelancers";

function renderReportTable(key) {
    activeReportKey = key;
    document.getElementById("reportHeading").textContent = REPORT_TITLES[key] || key;

    const rows = reportsCache[key] || [];
    const thead = document.getElementById("reportTableHead");
    const tbody = document.getElementById("reportTableBody");
    thead.innerHTML = "";
    tbody.innerHTML = "";

    if (rows.length === 0) {
        const tr = document.createElement("tr");
        const td = document.createElement("td");
        td.textContent = "No data returned.";
        tr.appendChild(td);
        tbody.appendChild(tr);
        return;
    }

    const columns = Object.keys(rows[0]);
    const headRow = document.createElement("tr");
    columns.forEach((col) => {
        const th = document.createElement("th");
        th.textContent = col;
        headRow.appendChild(th);
    });
    thead.appendChild(headRow);

    rows.forEach((row) => {
        const tr = document.createElement("tr");
        columns.forEach((col) => {
            const td = document.createElement("td");
            const val = row[col];
            td.textContent = val === null || val === undefined ? "-" : String(val);
            tr.appendChild(td);
        });
        tbody.appendChild(tr);
    });
}

async function loadReports() {
    clearAlert();
    try {
        reportsCache = await requestJson(`${API_BASE}/reports/all`);
        renderReportTable(activeReportKey);
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    renderNavbar("reports");

    document.querySelectorAll("#reportTabs button").forEach((btn) => {
        btn.addEventListener("click", () => {
            document.querySelectorAll("#reportTabs button").forEach((b) => b.classList.remove("active"));
            btn.classList.add("active");
            renderReportTable(btn.getAttribute("data-report"));
        });
    });

    document.getElementById("refreshReportsBtn").addEventListener("click", loadReports);
    await loadReports();
});
