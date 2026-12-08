let freelancersCache = [];
let clientsCache = [];
let editingFreelancerId = null;
let managingFreelancerId = null;
let editingClientId = null;

async function loadCatalogDropdowns() {
    const [skills, services] = await Promise.all([
        requestJson(`${API_BASE}/skills`),
        requestJson(`${API_BASE}/services`)
    ]);

    populateSelect("fSkillSelect", skills, (s) => s.SkillID, (s) => s.SkillName, "Select skill...");
    populateSelect("fServiceSelect", services, (s) => s.ServiceID, (s) => s.ServiceName, "Select service...");
}

async function loadFreelancers() {
    freelancersCache = await requestJson(`${API_BASE}/freelancers`);
    renderFreelancers();
    if (managingFreelancerId !== null) {
        renderManagingFreelancer();
    }
}

function renderFreelancers() {
    const tbody = document.getElementById("freelancerTable");
    tbody.innerHTML = "";

    freelancersCache.forEach((f) => {
        const tr = document.createElement("tr");

        [f.FreelancerID, f.FullName, f.Email, formatMoney(f.HourlyRate)].forEach((val) => {
            const td = document.createElement("td");
            td.textContent = String(val);
            tr.appendChild(td);
        });

        const statusTd = document.createElement("td");
        statusTd.appendChild(createStatusBadge(f.ProfileStatus));
        tr.appendChild(statusTd);

        const skillsTd = document.createElement("td");
        skillsTd.textContent =
            f.skills.length > 0
                ? f.skills.map((s) => `${s.SkillName} (${s.ProficiencyLevel})`).join(", ")
                : "None";
        tr.appendChild(skillsTd);

        const servicesTd = document.createElement("td");
        servicesTd.textContent =
            f.services.length > 0
                ? f.services.map((s) => s.ServiceName).join(", ")
                : "None";
        tr.appendChild(servicesTd);

        const actionsTd = document.createElement("td");
        actionsTd.className = "text-nowrap";

        const manageBtn = document.createElement("button");
        manageBtn.type = "button";
        manageBtn.className = "btn btn-info btn-sm me-1 text-white";
        manageBtn.textContent = "Skills & Services";
        manageBtn.addEventListener("click", () => openManageFreelancer(f.FreelancerID));

        const editBtn = document.createElement("button");
        editBtn.type = "button";
        editBtn.className = "btn btn-warning btn-sm me-1";
        editBtn.textContent = "Edit";
        editBtn.addEventListener("click", () => startEditFreelancer(f.FreelancerID));

        const delBtn = document.createElement("button");
        delBtn.type = "button";
        delBtn.className = "btn btn-danger btn-sm";
        delBtn.textContent = "Delete";
        delBtn.addEventListener("click", () => deleteFreelancer(f.FreelancerID));

        actionsTd.appendChild(manageBtn);
        actionsTd.appendChild(editBtn);
        actionsTd.appendChild(delBtn);
        tr.appendChild(actionsTd);

        tbody.appendChild(tr);
    });

    filterTableRows("freelancerTable", document.getElementById("fSearchInput").value);
}

function resetFreelancerForm() {
    editingFreelancerId = null;
    document.getElementById("freelancerForm").reset();
    document.getElementById("fStatus").value = "Active";
    document.getElementById("freelancerFormTitle").textContent = "Add New Freelancer";
    const btn = document.getElementById("fSubmitBtn");
    btn.textContent = "Add Freelancer";
    btn.className = "btn btn-success";
    document.getElementById("fCancelBtn").classList.add("d-none");
}

function startEditFreelancer(id) {
    const f = freelancersCache.find((x) => x.FreelancerID === id);
    if (!f) return;

    editingFreelancerId = id;
    document.getElementById("fFullName").value = f.FullName;
    document.getElementById("fEmail").value = f.Email;
    document.getElementById("fPhone").value = f.Phone || "";
    document.getElementById("fHourlyRate").value = f.HourlyRate ?? "";
    document.getElementById("fStatus").value = f.ProfileStatus;
    document.getElementById("fBio").value = f.Bio || "";

    document.getElementById("freelancerFormTitle").textContent = `Edit Freelancer #${id}`;
    const btn = document.getElementById("fSubmitBtn");
    btn.textContent = "Save Changes";
    btn.className = "btn btn-primary";
    document.getElementById("fCancelBtn").classList.remove("d-none");
    window.scrollTo({ top: 0, behavior: "smooth" });
}

async function handleFreelancerSubmit(event) {
    event.preventDefault();
    clearAlert();

    const rateVal = document.getElementById("fHourlyRate").value;
    const payload = {
        FullName: document.getElementById("fFullName").value.trim(),
        Email: document.getElementById("fEmail").value.trim(),
        Phone: document.getElementById("fPhone").value.trim(),
        HourlyRate: rateVal === "" ? null : Number(rateVal),
        ProfileStatus: document.getElementById("fStatus").value,
        Bio: document.getElementById("fBio").value.trim()
    };

    try {
        if (editingFreelancerId === null) {
            await requestJson(`${API_BASE}/freelancers`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            showAlert("Freelancer added successfully.", "success");
        } else {
            await requestJson(`${API_BASE}/freelancers/${editingFreelancerId}`, {
                method: "PUT",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            showAlert("Freelancer updated successfully.", "success");
        }
        resetFreelancerForm();
        await loadFreelancers();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function deleteFreelancer(id) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/freelancers/${id}`, { method: "DELETE" });
        if (editingFreelancerId === id) resetFreelancerForm();
        if (managingFreelancerId === id) closeManageFreelancer();
        showAlert("Freelancer deleted successfully.", "success");
        await loadFreelancers();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

function openManageFreelancer(id) {
    managingFreelancerId = id;
    document.getElementById("freelancerManagePanel").classList.remove("d-none");
    renderManagingFreelancer();
    document.getElementById("freelancerManagePanel").scrollIntoView({ behavior: "smooth" });
}

function closeManageFreelancer() {
    managingFreelancerId = null;
    document.getElementById("freelancerManagePanel").classList.add("d-none");
}

function renderManagingFreelancer() {
    const f = freelancersCache.find((x) => x.FreelancerID === managingFreelancerId);
    if (!f) return;

    document.getElementById("freelancerManageHeading").textContent =
        `Manage Skills & Services for ${f.FullName}`;

    const skillsContainer = document.getElementById("fAssignedSkills");
    skillsContainer.innerHTML = "";
    if (f.skills.length === 0) {
        skillsContainer.textContent = "No skills assigned.";
    } else {
        f.skills.forEach((s) => {
            const badge = document.createElement("span");
            badge.className = "badge bg-primary badge-tag p-2";
            badge.textContent = `${s.SkillName} (${s.ProficiencyLevel})`;
            const btn = document.createElement("button");
            btn.type = "button";
            btn.className = "btn-close btn-close-white ms-1";
            btn.style.fontSize = "0.6rem";
            btn.addEventListener("click", () => removeFreelancerSkill(f.FreelancerID, s.SkillID));
            badge.appendChild(btn);
            skillsContainer.appendChild(badge);
        });
    }

    const servicesContainer = document.getElementById("fAssignedServices");
    servicesContainer.innerHTML = "";
    if (f.services.length === 0) {
        servicesContainer.textContent = "No AI services assigned.";
    } else {
        f.services.forEach((sv) => {
            const badge = document.createElement("span");
            badge.className = "badge bg-success badge-tag p-2";
            badge.textContent = sv.ServiceName;
            const btn = document.createElement("button");
            btn.type = "button";
            btn.className = "btn-close btn-close-white ms-1";
            btn.style.fontSize = "0.6rem";
            btn.addEventListener("click", () => removeFreelancerService(f.FreelancerID, sv.ServiceID));
            badge.appendChild(btn);
            servicesContainer.appendChild(badge);
        });
    }
}

async function handleAddFreelancerSkill(event) {
    event.preventDefault();
    if (!managingFreelancerId) return;
    clearAlert();
    try {
        await requestJson(`${API_BASE}/freelancers/${managingFreelancerId}/skills`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                SkillID: Number(document.getElementById("fSkillSelect").value),
                ProficiencyLevel: document.getElementById("fSkillLevel").value
            })
        });
        await loadFreelancers();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function removeFreelancerSkill(freelancerId, skillId) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/freelancers/${freelancerId}/skills/${skillId}`, {
            method: "DELETE"
        });
        await loadFreelancers();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function handleAddFreelancerService(event) {
    event.preventDefault();
    if (!managingFreelancerId) return;
    clearAlert();
    try {
        await requestJson(`${API_BASE}/freelancers/${managingFreelancerId}/services`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                ServiceID: Number(document.getElementById("fServiceSelect").value)
            })
        });
        await loadFreelancers();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function removeFreelancerService(freelancerId, serviceId) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/freelancers/${freelancerId}/services/${serviceId}`, {
            method: "DELETE"
        });
        await loadFreelancers();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function loadClients() {
    clientsCache = await requestJson(`${API_BASE}/clients`);
    const tbody = document.getElementById("clientTable");
    tbody.innerHTML = "";

    clientsCache.forEach((c) => {
        const tr = document.createElement("tr");
        [
            c.ClientID,
            c.FullName,
            c.Email,
            c.ClientType,
            c.OrganizationName || "-",
            c.Phone || "-"
        ].forEach((val) => {
            const td = document.createElement("td");
            td.textContent = String(val);
            tr.appendChild(td);
        });

        const actionsTd = document.createElement("td");
        actionsTd.className = "text-nowrap";

        const editBtn = document.createElement("button");
        editBtn.type = "button";
        editBtn.className = "btn btn-warning btn-sm me-1";
        editBtn.textContent = "Edit";
        editBtn.addEventListener("click", () => startEditClient(c.ClientID));

        const delBtn = document.createElement("button");
        delBtn.type = "button";
        delBtn.className = "btn btn-danger btn-sm";
        delBtn.textContent = "Delete";
        delBtn.addEventListener("click", () => deleteClient(c.ClientID));

        actionsTd.appendChild(editBtn);
        actionsTd.appendChild(delBtn);
        tr.appendChild(actionsTd);

        tbody.appendChild(tr);
    });

    filterTableRows("clientTable", document.getElementById("cSearchInput").value);
}

function resetClientForm() {
    editingClientId = null;
    document.getElementById("clientForm").reset();
    document.getElementById("cType").value = "Organization";
    document.getElementById("clientFormTitle").textContent = "Add New Client / Organization";
    const btn = document.getElementById("cSubmitBtn");
    btn.textContent = "Add Client";
    btn.className = "btn btn-success";
    document.getElementById("cCancelBtn").classList.add("d-none");
}

function startEditClient(id) {
    const c = clientsCache.find((x) => x.ClientID === id);
    if (!c) return;

    editingClientId = id;
    document.getElementById("cFullName").value = c.FullName;
    document.getElementById("cEmail").value = c.Email;
    document.getElementById("cType").value = c.ClientType;
    document.getElementById("cOrgName").value = c.OrganizationName || "";
    document.getElementById("cPhone").value = c.Phone || "";

    document.getElementById("clientFormTitle").textContent = `Edit Client #${id}`;
    const btn = document.getElementById("cSubmitBtn");
    btn.textContent = "Save Changes";
    btn.className = "btn btn-primary";
    document.getElementById("cCancelBtn").classList.remove("d-none");
    window.scrollTo({ top: 0, behavior: "smooth" });
}

async function handleClientSubmit(event) {
    event.preventDefault();
    clearAlert();

    const payload = {
        FullName: document.getElementById("cFullName").value.trim(),
        Email: document.getElementById("cEmail").value.trim(),
        ClientType: document.getElementById("cType").value,
        OrganizationName: document.getElementById("cOrgName").value.trim(),
        Phone: document.getElementById("cPhone").value.trim()
    };

    try {
        if (editingClientId === null) {
            await requestJson(`${API_BASE}/clients`, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            showAlert("Client added successfully.", "success");
        } else {
            await requestJson(`${API_BASE}/clients/${editingClientId}`, {
                method: "PUT",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            showAlert("Client updated successfully.", "success");
        }
        resetClientForm();
        await loadClients();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function deleteClient(id) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/clients/${id}`, { method: "DELETE" });
        if (editingClientId === id) resetClientForm();
        showAlert("Client deleted successfully.", "success");
        await loadClients();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    renderNavbar("people");

    document.getElementById("freelancerForm").addEventListener("submit", handleFreelancerSubmit);
    document.getElementById("fCancelBtn").addEventListener("click", resetFreelancerForm);
    document.getElementById("closeManagePanelBtn").addEventListener("click", closeManageFreelancer);
    document.getElementById("fSkillForm").addEventListener("submit", handleAddFreelancerSkill);
    document.getElementById("fServiceForm").addEventListener("submit", handleAddFreelancerService);
    document.getElementById("fSearchInput").addEventListener("keyup", function () {
        filterTableRows("freelancerTable", this.value);
    });

    document.getElementById("clientForm").addEventListener("submit", handleClientSubmit);
    document.getElementById("cCancelBtn").addEventListener("click", resetClientForm);
    document.getElementById("cSearchInput").addEventListener("keyup", function () {
        filterTableRows("clientTable", this.value);
    });

    try {
        await Promise.all([loadCatalogDropdowns(), loadFreelancers(), loadClients()]);
    } catch (error) {
        showAlert(error.message, "danger");
    }
});
