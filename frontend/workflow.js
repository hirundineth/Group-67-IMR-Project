async function loadWorkflowDropdowns() {
    const [projects, freelancers, assignments] = await Promise.all([
        requestJson(`${API_BASE}/projects`),
        requestJson(`${API_BASE}/freelancers`),
        requestJson(`${API_BASE}/assignments`)
    ]);

    populateSelect(
        "propProjectId",
        projects,
        (p) => p.ProjectID,
        (p) => `#${p.ProjectID} - ${p.Title} (${p.Status})`,
        "Select project..."
    );

    populateSelect(
        "propFreelancerId",
        freelancers,
        (f) => f.FreelancerID,
        (f) => `${f.FullName} (${f.ProfileStatus})`,
        "Select freelancer..."
    );

    populateSelect(
        "payAssignmentId",
        assignments,
        (a) => a.AssignmentID,
        (a) => `#${a.AssignmentID} - ${a.ProjectTitle} | ${a.FreelancerName} (Bal: ${formatMoney(a.RemainingBalance)}) [${a.Status}]`,
        "Select assignment..."
    );

    populateSelect(
        "revAssignmentId",
        assignments,
        (a) => a.AssignmentID,
        (a) => `#${a.AssignmentID} - ${a.ProjectTitle} | ${a.FreelancerName} [${a.Status}]`,
        "Select assignment..."
    );
}

async function loadProposals() {
    const proposals = await requestJson(`${API_BASE}/proposals`);
    const tbody = document.getElementById("proposalTable");
    tbody.innerHTML = "";

    proposals.forEach((p) => {
        const tr = document.createElement("tr");
        [
            p.ProposalID,
            `${p.ProjectTitle} (${p.ProjectStatus})`,
            p.ClientName,
            `${p.FreelancerName} (${p.FreelancerStatus})`,
            formatMoney(p.BidAmount),
            p.ProposalText
        ].forEach((val) => {
            const td = document.createElement("td");
            td.textContent = String(val);
            tr.appendChild(td);
        });

        const statusTd = document.createElement("td");
        statusTd.appendChild(createStatusBadge(p.Status));
        tr.appendChild(statusTd);

        const actionsTd = document.createElement("td");
        actionsTd.className = "text-nowrap";

        if (p.Status === "Pending") {
            const acceptBtn = document.createElement("button");
            acceptBtn.type = "button";
            acceptBtn.className = "btn btn-success btn-sm me-1";
            acceptBtn.textContent = "Accept & Assign";
            acceptBtn.addEventListener("click", () => acceptProposal(p.ProposalID));

            const rejectBtn = document.createElement("button");
            rejectBtn.type = "button";
            rejectBtn.className = "btn btn-outline-danger btn-sm";
            rejectBtn.textContent = "Reject";
            rejectBtn.addEventListener("click", () => updateProposalStatus(p.ProposalID, "Rejected"));

            actionsTd.appendChild(acceptBtn);
            actionsTd.appendChild(rejectBtn);
        } else {
            actionsTd.textContent = "-";
        }

        tr.appendChild(actionsTd);
        tbody.appendChild(tr);
    });
}

async function loadAssignments() {
    const assignments = await requestJson(`${API_BASE}/assignments`);
    const tbody = document.getElementById("assignmentTable");
    tbody.innerHTML = "";

    assignments.forEach((a) => {
        const tr = document.createElement("tr");
        [
            a.AssignmentID,
            `${a.ProjectTitle} (${a.ProjectStatus})`,
            a.ClientName,
            a.FreelancerName,
            formatMoney(a.AgreedAmount),
            formatMoney(a.ServiceFee),
            formatMoney(a.NetPayout),
            formatMoney(a.RemainingBalance),
            `${a.StartDate || ""} → ${a.EndDate || "Ongoing"}`
        ].forEach((val) => {
            const td = document.createElement("td");
            td.textContent = String(val);
            tr.appendChild(td);
        });

        const statusTd = document.createElement("td");
        statusTd.appendChild(createStatusBadge(a.Status));
        tr.appendChild(statusTd);

        const actionsTd = document.createElement("td");
        actionsTd.className = "text-nowrap";

        if (a.Status === "Active") {
            const completeBtn = document.createElement("button");
            completeBtn.type = "button";
            completeBtn.className = "btn btn-success btn-sm me-1";
            completeBtn.textContent = "Complete";
            completeBtn.addEventListener("click", () => completeAssignment(a.AssignmentID));

            const cancelBtn = document.createElement("button");
            cancelBtn.type = "button";
            cancelBtn.className = "btn btn-outline-dark btn-sm";
            cancelBtn.textContent = "Cancel";
            cancelBtn.addEventListener("click", () => cancelAssignment(a.AssignmentID));

            actionsTd.appendChild(completeBtn);
            actionsTd.appendChild(cancelBtn);
        } else {
            actionsTd.textContent = "-";
        }

        tr.appendChild(actionsTd);
        tbody.appendChild(tr);
    });
}

async function loadPayments() {
    const payments = await requestJson(`${API_BASE}/payments`);
    const tbody = document.getElementById("paymentTable");
    tbody.innerHTML = "";

    payments.forEach((pay) => {
        const tr = document.createElement("tr");
        [
            pay.PaymentID,
            pay.ProjectTitle,
            pay.FreelancerName,
            pay.ClientName,
            formatMoney(pay.Amount),
            pay.PaymentMethod,
            pay.TransactionRef || "-"
        ].forEach((val) => {
            const td = document.createElement("td");
            td.textContent = String(val);
            tr.appendChild(td);
        });

        const statusTd = document.createElement("td");
        statusTd.appendChild(createStatusBadge(pay.Status));
        tr.appendChild(statusTd);

        const actionTd = document.createElement("td");
        actionTd.className = "text-nowrap";
        if (pay.Status === "Pending") {
            const markPaidBtn = document.createElement("button");
            markPaidBtn.type = "button";
            markPaidBtn.className = "btn btn-success btn-sm me-1";
            markPaidBtn.textContent = "Mark Successful";
            markPaidBtn.addEventListener("click", () => updatePaymentStatus(pay.PaymentID, "Successful"));

            const failBtn = document.createElement("button");
            failBtn.type = "button";
            failBtn.className = "btn btn-outline-danger btn-sm";
            failBtn.textContent = "Mark Failed";
            failBtn.addEventListener("click", () => updatePaymentStatus(pay.PaymentID, "Failed"));

            actionTd.appendChild(markPaidBtn);
            actionTd.appendChild(failBtn);
        } else if (pay.Status === "Successful") {
            const refundBtn = document.createElement("button");
            refundBtn.type = "button";
            refundBtn.className = "btn btn-outline-secondary btn-sm";
            refundBtn.textContent = "Refund";
            refundBtn.addEventListener("click", () => updatePaymentStatus(pay.PaymentID, "Refunded"));
            actionTd.appendChild(refundBtn);
        } else {
            actionTd.textContent = "-";
        }
        tr.appendChild(actionTd);

        tbody.appendChild(tr);
    });
}

async function loadReviews() {
    const reviews = await requestJson(`${API_BASE}/reviews`);
    const tbody = document.getElementById("reviewTable");
    tbody.innerHTML = "";

    reviews.forEach((r) => {
        const tr = document.createElement("tr");
        [
            r.ReviewID,
            r.ProjectTitle,
            r.ReviewerRole,
            r.ClientName,
            r.FreelancerName,
            `${r.Rating} / 5`,
            r.Comment || "-"
        ].forEach((val) => {
            const td = document.createElement("td");
            td.textContent = String(val);
            tr.appendChild(td);
        });

        const actionTd = document.createElement("td");
        const delBtn = document.createElement("button");
        delBtn.type = "button";
        delBtn.className = "btn btn-danger btn-sm";
        delBtn.textContent = "Delete";
        delBtn.addEventListener("click", () => deleteReview(r.ReviewID));
        actionTd.appendChild(delBtn);
        tr.appendChild(actionTd);

        tbody.appendChild(tr);
    });
}

async function refreshAll() {
    await Promise.all([
        loadWorkflowDropdowns(),
        loadProposals(),
        loadAssignments(),
        loadPayments(),
        loadReviews()
    ]);
}

async function handleProposalSubmit(event) {
    event.preventDefault();
    clearAlert();
    try {
        await requestJson(`${API_BASE}/proposals`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                ProjectID: Number(document.getElementById("propProjectId").value),
                FreelancerID: Number(document.getElementById("propFreelancerId").value),
                BidAmount: Number(document.getElementById("propBidAmount").value),
                ProposalText: document.getElementById("propText").value.trim()
            })
        });
        document.getElementById("proposalForm").reset();
        showAlert("Proposal submitted successfully.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function acceptProposal(proposalId) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/proposals/${proposalId}/accept`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({})
        });
        showAlert("Proposal accepted and assignment created.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function updateProposalStatus(proposalId, status) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/proposals/${proposalId}/status`, {
            method: "PUT",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ Status: status })
        });
        showAlert(`Proposal marked as ${status}.`, "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function completeAssignment(assignmentId) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/assignments/${assignmentId}/complete`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({})
        });
        showAlert("Assignment completed and project marked Completed.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function cancelAssignment(assignmentId) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/assignments/${assignmentId}/cancel`, {
            method: "PUT"
        });
        showAlert("Assignment cancelled.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function handlePaymentSubmit(event) {
    event.preventDefault();
    clearAlert();
    try {
        await requestJson(`${API_BASE}/payments`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                AssignmentID: Number(document.getElementById("payAssignmentId").value),
                Amount: Number(document.getElementById("payAmount").value),
                PaymentMethod: document.getElementById("payMethod").value,
                Status: document.getElementById("payStatus").value,
                TransactionRef: document.getElementById("payRef").value.trim()
            })
        });
        document.getElementById("paymentForm").reset();
        showAlert("Payment recorded successfully.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function updatePaymentStatus(paymentId, status) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/payments/${paymentId}/status`, {
            method: "PUT",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ Status: status })
        });
        showAlert(`Payment marked as ${status}.`, "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function handleReviewSubmit(event) {
    event.preventDefault();
    clearAlert();
    try {
        await requestJson(`${API_BASE}/reviews`, {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
                AssignmentID: Number(document.getElementById("revAssignmentId").value),
                ReviewerRole: document.getElementById("revRole").value,
                Rating: Number(document.getElementById("revRating").value),
                Comment: document.getElementById("revComment").value.trim()
            })
        });
        document.getElementById("reviewForm").reset();
        showAlert("Review submitted successfully.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

async function deleteReview(reviewId) {
    clearAlert();
    try {
        await requestJson(`${API_BASE}/reviews/${reviewId}`, { method: "DELETE" });
        showAlert("Review deleted.", "success");
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
}

document.addEventListener("DOMContentLoaded", async () => {
    renderNavbar("workflow");

    document.getElementById("proposalForm").addEventListener("submit", handleProposalSubmit);
    document.getElementById("paymentForm").addEventListener("submit", handlePaymentSubmit);
    document.getElementById("reviewForm").addEventListener("submit", handleReviewSubmit);

    try {
        await refreshAll();
    } catch (error) {
        showAlert(error.message, "danger");
    }
});
