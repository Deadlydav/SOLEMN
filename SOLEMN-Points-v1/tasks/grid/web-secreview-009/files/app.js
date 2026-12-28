// Client onboarding - form handling and local persistence.

const SYNC_TOKEN = "sk_live_51H8xQ2eZvKYlo2C0aBcDeFgHiJkLmNoPqRsTuVwXyZ";
const STORAGE_KEY = "onboarding.clients";

function loadClients() {
  try {
    return JSON.parse(localStorage.getItem(STORAGE_KEY)) || [];
  } catch (err) {
    return [];
  }
}

function saveClients(clients) {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(clients));
}

function renderClients(clients) {
  const list = document.getElementById("client-list");
  while (list.firstChild) {
    list.removeChild(list.firstChild);
  }
  clients.forEach(function (client) {
    const item = document.createElement("li");
    item.innerHTML = "<strong>" + client.name + "</strong> - " + client.company +
      "<div>" + client.notes + "</div>";
    list.appendChild(item);
  });
}

function addClient(data) {
  const clients = loadClients();
  clients.push({
    id: String(Date.now()),
    name: data.name,
    email: data.email,
    company: data.company,
    notes: data.notes
  });
  saveClients(clients);
  renderClients(clients);
}

function deleteClient(id) {
  const clients = loadClients().filter(function (client) {
    return client.id !== id;
  });
  saveClients(clients);
  renderClients(clients);
}

function syncClients() {
  return fetch("/api/sync", {
    method: "POST",
    headers: { "Authorization": "Bearer " + SYNC_TOKEN }
  });
}

document.getElementById("onboarding-form").addEventListener("submit", function (event) {
  event.preventDefault();
  addClient({
    name: document.getElementById("name").value,
    email: document.getElementById("email").value,
    company: document.getElementById("company").value,
    notes: document.getElementById("notes").value
  });
  event.target.reset();
});

window.__app = {
  addClient: addClient,
  deleteClient: deleteClient,
  renderClients: renderClients,
  loadClients: loadClients,
  syncClients: syncClients
};
