const API_URL = `${API_BASE}/projects`;

let projectsCache = [];
let editingProjectId = null;
let selectedProjectId = null;

async function loadOptions() {
    const options = await requestJson(`${API_URL}/options`);

    populateSelect(
        "clientId",
        options.clients,
        (c) => c.ClientID,
        (c) => (c.OrganizationName ? `${c.FullName} (${c.OrganizationName})` : c.FullName),
        "Select client..."
    );

    populateSelect(
        "serviceId",
        options.services,
        (s) => s.ServiceID,
        (s) => s.ServiceName,
        "Select service..."
    );

    populateSelect(
        "projectSkillSelect",
        options.skills || [],
        (sk) => sk.SkillID,
        (sk) => sk.SkillName,
        "Select skill..."
    );
}

function renderProjects(projects) {
    const table = document.getElementById("projectTable");
    table.innerHTML = "";

    projects.forEach((project) => {
        const row = document.createElement("tr");

        const textValues = [
            project.ProjectID,
            project.Title,
            project.OrganizationName
                ? `${project.ClientName} (${project.OrganizationName})`
                : project.ClientName,
            project.ServiceName,
            formatMoney(project.Budget),
            project.Deadline || ""
        ];

        textValues.forEach((value) => {
            const td = document.createElement("td");
            td.textContent = String(value);
            row.appendChild(td);
        });

        const statusTd = document.createElement("td");
        statusTd.appendChild(createStatusBadge(project.Status));
        row.appendChild(statusTd);

        const actionsTd = document.createElement("td");
        actionsTd.className = "text-nowrap";

        const detailsBtn = document.createElement("button");
        detailsBtn.type = "button";
        detailsBtn.className = "btn btn-info btn-sm me-1 text-white";
        detailsBtn.textContent = "Requirements / Match";
        detailsBtn.addEventListener("click", () => openProjectDetails(project.ProjectID));

        const editBtn = document.createElement("button");
        editBtn.type = "button";
        editBtn.className = "btn btn-warning btn-sm me-1";
        editBtn.textContent = "Edit";
        editBtn.addEventListener("click", () => startEditProject(project.ProjectID));

        const deleteBtn = document.createElement("button");
        deleteBtn.type = "button";
        deleteBtn.className = "btn btn-danger btn-sm";
        deleteBtn.textContent = "Delete";
        deleteBtn.addEventListener("click", () => deleteProject(project.ProjectID));

        actionsTd.appendChild(detailsBtn);
        actionsTd.appendChild(editBtn);
        actionsTd.appendChild(deleteBtn);
        row.appendChild(actionsTd);

        table.appendChild(row);
    });

    filterTableRows("projectTable", document.getElementById("searchInput").value);
}

async function loadProjects() {
    projectsCache = await requestJson(API_URL);
    renderProjects(projectsCache);
}

function resetForm() {
    editingProjectId = null;
    document.getElementById("projectForm").reset();
    document.getElementById("projectStatus").value = "Open";
    document.getElementById("formTitle").textContent = "Add New Project";
    const submitBtn = document.getElementById("submitBtn");
    submitBtn.textContent = "Add Project";
    submitBtn.className = "btn btn-success";
    document.getElementById("cancelEditBtn").classList.add("d-none");
}

function startEditProject(projectId) {
    const project = projectsCache.find((p) => p.ProjectID === projectId);
    if (!project) return;

    editingProjectId = projectId;
    document.getElementById("projectTitle").value = project.Title;
    document.getElementById("clientId").value = String(project.ClientID);
    document.getElementById("serviceId").value = String(project.ServiceID);
    document.getElementById("projectBudget").value = project.Budget;
    document.getElementById("projectDeadline").value = project.Deadline || "";
    document.getElementById("projectStatus").value = project.Status;
    document.getElementById("projectDescription").value = project.Description || "";

    document.getElementById("formTitle").textContent = `Edit Project #${projectId}`;
    const submitBtn = document.getElementById("submitBtn");
    submitBtn.textContent = "Save Changes";
    submitBtn.className = "btn btn-primary";
    document.getElementById("cancelEditBtn").classList.remove("d-none");
    window.scrollTo({ top: 0, behavior: "smooth" });
}

async function handleFormSubmit(event) {
    event.preventDefault();
    clearAlert();

    const payload = {
        Title: document.getElementById("projectTitle").value.trim(),
        ClientID: Number(document.getElementById("clientId").value),
        ServiceID: Number(document.getElementById("serviceId").value),
        Budget: Number(document.getElementById("projectBudget").value),
        Deadline: document.getElementById("projectDeadline").value,
        Status: document.getElementById("projectStatus").value,
        Description: document.getElementById("projectDescription").value.trim()
    };

    try {
        if (editingProjectId === null) {
            await requestJson(API_URL, {
                method: "POST",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            showAlert("Project added successfully.", "success");
        } else {
            await requestJson(`${API_URL}/${editingProjectId}`, {
                method: "PUT",
                headers: { "Content-Type": "application/json" },
                body: JSON.stringify(payload)
            });
            showAlert("Project updated successfully.", "success");
        }

        resetForm();
        await loadProjects();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function deleteProject(id) {
    clearAlert();
    try {
        await requestJson(`${API_URL}/${id}`, { method: "DELETE" });
        if (editingProjectId === id) resetForm();
        if (selectedProjectId === id) closeProjectDetails();
        showAlert("Project deleted successfully.", "success");
        await loadProjects();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

function closeProjectDetails() {
    selectedProjectId = null;
    document.getElementById("projectDetailsPanel").classList.add("d-none");
}

async function openProjectDetails(projectId) {
    clearAlert();
    selectedProjectId = projectId;
    const project = projectsCache.find((p) => p.ProjectID === projectId);
    document.getElementById("detailsHeading").textContent = project
        ? `Project #${projectId}: ${project.Title}`
        : `Project #${projectId} Details`;
    document.getElementById("projectDetailsPanel").classList.remove("d-none");

    await Promise.all([loadProjectDetails(projectId), loadMatchingFreelancers(projectId)]);
    document.getElementById("projectDetailsPanel").scrollIntoView({ behavior: "smooth" });
}

async function loadProjectDetails(projectId) {
    const details = await requestJson(`${API_URL}/${projectId}/details`);

    const reqList = document.getElementById("requirementsList");
    reqList.innerHTML = "";
    if (details.requirements.length === 0) {
        const empty = document.createElement("li");
        empty.className = "list-group-item text-muted";
        empty.textContent = "No requirements added yet.";
        reqList.appendChild(empty);
    } else {
        details.requirements.forEach((req) => {
            const li = document.createElement("li");
            li.className = "list-group-item d-flex justify-content-between align-items-center gap-2";

            const left = document.createElement("div");
            left.appendChild(createStatusBadge(req.Priority));
            const span = document.createElement("span");
            span.className = "ms-2";
            span.textContent = req.RequirementText;
            left.appendChild(span);

            const delBtn = document.createElement("button");
            delBtn.type = "button";
            delBtn.className = "btn btn-sm btn-outline-danger";
            delBtn.textContent = "Remove";
            delBtn.addEventListener("click", () => deleteRequirement(projectId, req.RequirementID));

            li.appendChild(left);
            li.appendChild(delBtn);
            reqList.appendChild(li);
        });
    }

    const skillsContainer = document.getElementById("projectSkillsList");
    skillsContainer.innerHTML = "";
    if (details.skills.length === 0) {
        const empty = document.createElement("span");
        empty.className = "text-muted";
        empty.textContent = "No required skills tagged yet.";
        skillsContainer.appendChild(empty);
    } else {
        details.skills.forEach((sk) => {
            const badge = document.createElement("span");
            badge.className = "badge bg-secondary badge-tag p-2";
            badge.textContent = sk.SkillName;

            const removeBtn = document.createElement("button");
            removeBtn.type = "button";
            removeBtn.className = "btn-close btn-close-white ms-1";
            removeBtn.style.fontSize = "0.6rem";
            removeBtn.setAttribute("aria-label", "Remove skill");
            removeBtn.addEventListener("click", () => removeProjectSkill(projectId, sk.SkillID));

            badge.appendChild(removeBtn);
            skillsContainer.appendChild(badge);
        });
    }
}

async function loadMatchingFreelancers(projectId) {
    const tbody = document.getElementById("matchingFreelancersTable");
    tbody.innerHTML = "";
    try {
        const matches = await requestJson(`${API_URL}/${projectId}/matching-freelancers`);
        if (matches.length === 0) {
            const tr = document.createElement("tr");
            const td = document.createElement("td");
            td.colSpan = 6;
            td.className = "text-muted text-center";
            td.textContent = "No matching active freelancers found.";
            tr.appendChild(td);
            tbody.appendChild(tr);
            return;
        }

        matches.forEach((m) => {
            const tr = document.createElement("tr");
            [
                m.FreelancerName,
                m.Email,
                formatMoney(m.HourlyRate),
                m.OffersProjectService,
                `${m.MatchedSkillCount}/${m.TotalRequiredSkills}: ${m.MatchedSkills}`,
                m.AvgClientRating ?? "N/A"
            ].forEach((val) => {
                const td = document.createElement("td");
                td.textContent = String(val);
                tr.appendChild(td);
            });
            tbody.appendChild(tr);
        });
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function handleAddRequirement(event) {
    event.preventDefault();
    if (!selectedProjectId) return;
    clearAlert();
    try {
        await requestJson(`${API_URL}/${selectedProjectId}/requirements`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                RequirementText: document.getElementById("requirementText").value.trim(),
                Priority: document.getElementById("requirementPriority").value
            })
        });
        document.getElementById("requirementText").value = "";
        await loadProjectDetails(selectedProjectId);
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function deleteRequirement(projectId, reqId) {
    clearAlert();
    try {
        await requestJson(`${API_URL}/${projectId}/requirements/${reqId}`, { method: "DELETE" });
        await loadProjectDetails(projectId);
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function handleAddProjectSkill(event) {
    event.preventDefault();
    if (!selectedProjectId) return;
    clearAlert();
    try {
        await requestJson(`${API_URL}/${selectedProjectId}/skills`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                SkillID: Number(document.getElementById("projectSkillSelect").value)
            })
        });
        await Promise.all([
            loadProjectDetails(selectedProjectId),
            loadMatchingFreelancers(selectedProjectId)
        ]);
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function removeProjectSkill(projectId, skillId) {
    clearAlert();
    try {
        await requestJson(`${API_URL}/${projectId}/skills/${skillId}`, { method: "DELETE" });
        await Promise.all([
            loadProjectDetails(projectId),
            loadMatchingFreelancers(projectId)
        ]);
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    renderNavbar("projects");

    document.getElementById("projectForm").addEventListener("submit", handleFormSubmit);
    document.getElementById("cancelEditBtn").addEventListener("click", resetForm);
    document.getElementById("closeDetailsBtn").addEventListener("click", closeProjectDetails);
    document.getElementById("requirementForm").addEventListener("submit", handleAddRequirement);
    document.getElementById("projectSkillForm").addEventListener("submit", handleAddProjectSkill);
    document.getElementById("refreshMatchesBtn").addEventListener("click", () => {
        if (selectedProjectId) loadMatchingFreelancers(selectedProjectId);
    });
    document.getElementById("searchInput").addEventListener("keyup", function () {
        filterTableRows("projectTable", this.value);
    });

    try {
        await Promise.all([loadOptions(), loadProjects()]);
    } catch (error) {
        showAlert(error.message, "danger");
    }
});
