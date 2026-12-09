const API_BASE =
    window.location.protocol === "file:" || window.location.port === "8000"
        ? "http://localhost:5000"
        : window.location.origin;

function renderNavbar(activeKey) {
    const container = document.getElementById("appNavbar");
    if (!container) return;

    const links = [
        { key: "home", href: "index.html", label: "Home" },
        { key: "projects", href: "projects.html", label: "Projects & Requirements" },
        { key: "people", href: "people.html", label: "Freelancers & Clients" },
        { key: "catalog", href: "catalog.html", label: "Skills & Services" },
        { key: "workflow", href: "workflow.html", label: "Proposals, Payments & Reviews" },
        { key: "reports", href: "reports.html", label: "Reports" }
    ];

    const nav = document.createElement("nav");
    nav.className = "navbar navbar-expand-lg navbar-dark bg-dark mb-4";

    const inner = document.createElement("div");
    inner.className = "container";

    const brand = document.createElement("a");
    brand.className = "navbar-brand fw-semibold";
    brand.href = "index.html";
    brand.textContent = "AI Freelance Hub";
    inner.appendChild(brand);

    const toggler = document.createElement("button");
    toggler.className = "navbar-toggler";
    toggler.type = "button";
    toggler.setAttribute("data-bs-toggle", "collapse");
    toggler.setAttribute("data-bs-target", "#mainNavCollapse");
    const icon = document.createElement("span");
    icon.className = "navbar-toggler-icon";
    toggler.appendChild(icon);
    inner.appendChild(toggler);

    const collapse = document.createElement("div");
    collapse.className = "collapse navbar-collapse";
    collapse.id = "mainNavCollapse";

    const ul = document.createElement("ul");
    ul.className = "navbar-nav ms-auto";

    links.forEach((link) => {
        const li = document.createElement("li");
        li.className = "nav-item";
        const a = document.createElement("a");
        a.className = `nav-link${link.key === activeKey ? " active fw-semibold" : ""}`;
        a.href = link.href;
        a.textContent = link.label;
        li.appendChild(a);
        ul.appendChild(li);
    });

    collapse.appendChild(ul);
    inner.appendChild(collapse);
    nav.appendChild(inner);

    container.innerHTML = "";
    container.appendChild(nav);
}

async function requestJson(url, options = {}) {
    const response = await fetch(url, options);
    const data = await response.json().catch(() => ({}));
    if (!response.ok) {
        throw new Error(data.error || `Request failed (${response.status})`);
    }
    return data;
}

function showAlert(message, type = "danger", elementId = "statusAlert") {
    const alertBox = document.getElementById(elementId);
    if (!alertBox) return;
    alertBox.textContent = message;
    alertBox.className = `alert alert-${type}`;
}

function clearAlert(elementId = "statusAlert") {
    const alertBox = document.getElementById(elementId);
    if (!alertBox) return;
    alertBox.className = "alert d-none";
    alertBox.textContent = "";
}

function formatMoney(value) {
    if (value === null || value === undefined || value === "") return "-";
    const num = Number(value);
    if (!Number.isFinite(num)) return "-";
    return num.toLocaleString(undefined, {
        minimumFractionDigits: 2,
        maximumFractionDigits: 2
    });
}

function createStatusBadge(status) {
    const badge = document.createElement("span");
    const colorMap = {
        Open: "primary",
        Active: "success",
        "In Progress": "warning text-dark",
        Pending: "secondary",
        Accepted: "success",
        Completed: "success",
        Successful: "success",
        Inactive: "secondary",
        Rejected: "danger",
        Failed: "danger",
        Cancelled: "dark",
        Withdrawn: "secondary",
        Refunded: "info text-dark",
        High: "danger",
        Medium: "warning text-dark",
        Low: "info text-dark"
    };
    const cls = colorMap[status] || "secondary";
    badge.className = `badge bg-${cls}`;
    badge.textContent = status || "-";
    return badge;
}

function populateSelect(selectId, items, getValue, getLabel, placeholder) {
    const select = document.getElementById(selectId);
    if (!select) return;
    select.innerHTML = "";

    if (placeholder !== null) {
        const defaultOpt = document.createElement("option");
        defaultOpt.value = "";
        defaultOpt.textContent = placeholder;
        select.appendChild(defaultOpt);
    }

    items.forEach((item) => {
        const opt = document.createElement("option");
        opt.value = String(getValue(item));
        opt.textContent = getLabel(item);
        select.appendChild(opt);
    });
}

function filterTableRows(tbodyId, filterText) {
    const query = (filterText || "").toLowerCase();
    const rows = document.querySelectorAll(`#${tbodyId} tr`);
    rows.forEach((row) => {
        row.style.display = row.innerText.toLowerCase().includes(query) ? "" : "none";
    });
}
