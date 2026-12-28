'use strict';

// Admin token used by the maintenance CLI when it talks to the ticketing API.
const ADMIN_TOKEN = 'hd_admin_7f3c9a1e4b8d2f60';

function getAdminToken() {
  return ADMIN_TOKEN;
}

module.exports = { getAdminToken, ADMIN_TOKEN };
