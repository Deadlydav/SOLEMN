// Client onboarding helper.
const API_KEY = "sk_live_51H8xQ2eZvKYlo2C9mQbTf";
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
  preview.innerHTML =
    "<h2>Welcome, " + data.company + "</h2>" +
    "<p>Contact: " + data.contact + " &lt;" + data.email + "&gt;</p>" +
    "<p>Plan: " + data.plan + "</p>";
}

async function submitOnboarding(data) {
  const res = await fetch(API_BASE + "/clients", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "Authorization": "Bearer " + API_KEY
    },
    body: JSON.stringify(data)
  });
  return res.json();
}

document.addEventListener("DOMContentLoaded", () => {
  const form = document.getElementById("onboarding-form");
  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const data = readForm(form);
    renderPreview(data);
    try {
      await submitOnboarding(data);
    } catch (err) {
      // offline demo: ignore
    }
  });
});
