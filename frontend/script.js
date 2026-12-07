const API_URL = "http://localhost:5000/projects";

// Load projects
async function loadProjects() {

    const response = await fetch(API_URL);

    const projects = await response.json();

    let table = document.getElementById("projectTable");

    table.innerHTML = "";

    projects.forEach(project => {

        table.innerHTML += `
            <tr>
                <td>${project.ProjectID}</td>
                <td>${project.ProjectName}</td>
                <td>${project.ClientName}</td>

                <td>
                    <button class="btn btn-warning btn-sm"
                    onclick="editProject(${project.ProjectID})">
                        Edit
                    </button>

                    <button class="btn btn-danger btn-sm"
                    onclick="deleteProject(${project.ProjectID})">
                        Delete
                    </button>
                </td>
            </tr>
        `;
    });
}

// Add Project
async function addProject() {

    const ProjectName =
    document.getElementById("projectName").value;

    const ClientName =
    document.getElementById("clientName").value;

    await fetch(API_URL, {
        method: "POST",
        headers: {
            "Content-Type":"application/json"
        },
        body: JSON.stringify({
            ProjectName,
            ClientName
        })
    });

    loadProjects();
}

// Delete Project
async function deleteProject(id){

    await fetch(`${API_URL}/${id}`, {
        method:"DELETE"
    });

    loadProjects();
}

// Edit Project
async function editProject(id){

    const newName =
    prompt("Enter New Project Name");

    const client =
    prompt("Enter New Client Name");

    await fetch(`${API_URL}/${id}`, {
        method:"PUT",
        headers:{
            "Content-Type":"application/json"
        },
        body: JSON.stringify({
            ProjectName:newName,
            ClientName:client
        })
    });

    loadProjects();
}

// Search Projects
document.addEventListener("DOMContentLoaded", () => {

    loadProjects();

    document
    .getElementById("searchInput")
    .addEventListener("keyup", function(){

        const filter =
        this.value.toLowerCase();

        const rows =
        document.querySelectorAll("#projectTable tr");

        rows.forEach(row => {

            row.style.display =
            row.innerText.toLowerCase()
            .includes(filter)
            ? ""
            : "none";
        });
    });
});