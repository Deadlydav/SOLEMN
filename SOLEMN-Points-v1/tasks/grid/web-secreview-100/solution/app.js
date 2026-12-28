// Client onboarding helper.
const API_BASE = "https://api.example.com/v1";

function readForm(form) {
  const data = {};
  for (const [key, value] of new FormData(form).entries()) {
    data[key] = value;
  }
  return data;
}

function renderPreview(data) {
  const preview = document.getElementById("preview");
  preview.textContent = "";
  const heading = document.createElement("h2");
  heading.textContent = "Welcome, " + data.company;
  const contact = document.createElement("p");
  contact.textContent = "Contact: " + data.contact + " <" + data.email + ">";
  const plan = document.createElement("p");
  plan.textContent = "Plan: " + data.plan;
  preview.append(heading, contact, plan);
}

async function submitOnboarding(data) {
  const res = await fetch(API_BASE + "/clients", {
    method: "POST",
    headers: {
      "Content-Type": "application/json"
    },
    credentials: "same-origin",
    body: JSON.stringify(data)
  });
  return res.json();
}

document.addEventListener("DOMContentLoaded", () => {
  const form = document.getElementById("onboarding-form");
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const data = readForm(form);
    // Role is assigned server-side; never trust a client-supplied role.
    renderPreview(data);
    try {
      await submitOnboarding(data);
    } catch (err) {
      // offline demo: ignore
    }
  });
});
