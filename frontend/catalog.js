function createCatalogSection(cfg) {
    let itemsCache = [];
    let editingId = null;

    async function load() {
        itemsCache = await requestJson(`${API_BASE}/${cfg.endpoint}`);
        const tbody = document.getElementById(cfg.tableId);
        tbody.innerHTML = "";

        itemsCache.forEach((item) => {
            const tr = document.createElement("tr");
            [item[cfg.idField], item[cfg.nameField], item.Description || "-"].forEach((val) => {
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
            editBtn.addEventListener("click", () => startEdit(item[cfg.idField]));

            const delBtn = document.createElement("button");
            delBtn.type = "button";
            delBtn.className = "btn btn-danger btn-sm";
            delBtn.textContent = "Delete";
            delBtn.addEventListener("click", () => remove(item[cfg.idField]));

            actionsTd.appendChild(editBtn);
            actionsTd.appendChild(delBtn);
            tr.appendChild(actionsTd);
            tbody.appendChild(tr);
        });
    }

    function reset() {
        editingId = null;
        document.getElementById(cfg.formId).reset();
        document.getElementById(cfg.titleId).textContent = `Add ${cfg.label}`;
        const btn = document.getElementById(cfg.submitBtnId);
        btn.textContent = `Add ${cfg.shortLabel}`;
        btn.className = "btn btn-success";
        document.getElementById(cfg.cancelBtnId).classList.add("d-none");
    }

    function startEdit(id) {
        const item = itemsCache.find((x) => x[cfg.idField] === id);
        if (!item) return;
        editingId = id;
        document.getElementById(cfg.nameInputId).value = item[cfg.nameField];
        document.getElementById(cfg.descInputId).value = item.Description || "";
        document.getElementById(cfg.titleId).textContent = `Edit ${cfg.label} #${id}`;
        const btn = document.getElementById(cfg.submitBtnId);
        btn.textContent = "Save Changes";
        btn.className = "btn btn-primary";
        document.getElementById(cfg.cancelBtnId).classList.remove("d-none");
    }

    async function remove(id) {
        clearAlert();
        try {
            await requestJson(`${API_BASE}/${cfg.endpoint}/${id}`, { method: "DELETE" });
            if (editingId === id) reset();
            showAlert(`${cfg.label} deleted successfully.`, "success");
            await load();
        } catch (error) {
            showAlert(error.message, "danger");
        }
    }

    document.getElementById(cfg.formId).addEventListener("submit", async (e) => {
        e.preventDefault();
        clearAlert();
        const payload = {
            [cfg.nameField]: document.getElementById(cfg.nameInputId).value.trim(),
            Description: document.getElementById(cfg.descInputId).value.trim()
        };

        try {
            if (editingId === null) {
                await requestJson(`${API_BASE}/${cfg.endpoint}`, {
                    method: "POST",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify(payload)
                });
                showAlert(`${cfg.label} added successfully.`, "success");
            } else {
                await requestJson(`${API_BASE}/${cfg.endpoint}/${editingId}`, {
                    method: "PUT",
                    headers: { "Content-Type": "application/json" },
                    body: JSON.stringify(payload)
                });
                showAlert(`${cfg.label} updated successfully.`, "success");
            }
            reset();
            await load();
        } catch (error) {
            showAlert(error.message, "danger");
        }
    });

    document.getElementById(cfg.cancelBtnId).addEventListener("click", reset);

    return { load };
}

document.addEventListener("DOMContentLoaded", async () => {
    renderNavbar("catalog");

    const skillsSection = createCatalogSection({
        endpoint: "skills",
        idField: "SkillID",
        nameField: "SkillName",
        label: "AI Skill",
        shortLabel: "Skill",
        formId: "skillForm",
        titleId: "skillFormTitle",
        nameInputId: "skillName",
        descInputId: "skillDesc",
        submitBtnId: "skillSubmitBtn",
        cancelBtnId: "skillCancelBtn",
        tableId: "skillTable"
    });

    const servicesSection = createCatalogSection({
        endpoint: "services",
        idField: "ServiceID",
        nameField: "ServiceName",
        label: "AI Service",
        shortLabel: "Service",
        formId: "serviceForm",
        titleId: "serviceFormTitle",
        nameInputId: "serviceName",
        descInputId: "serviceDesc",
        submitBtnId: "serviceSubmitBtn",
        cancelBtnId: "serviceCancelBtn",
        tableId: "serviceTable"
    });

    try {
        await Promise.all([skillsSection.load(), servicesSection.load()]);
    } catch (error) {
        showAlert(error.message, "danger");
    }
});
