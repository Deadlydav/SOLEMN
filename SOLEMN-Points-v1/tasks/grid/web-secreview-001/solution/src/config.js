'use strict';

// Admin token used by the maintenance CLI when it talks to the ticketing API.
// It is supplied through the environment so it never lands in version control.
function getAdminToken() {
  const token = process.env.HELPDESK_ADMIN_TOKEN;
  if (!token) {
    throw new Error('HELPDESK_ADMIN_TOKEN is not set');
  }
  return token;
}

module.exports = { getAdminToken };
