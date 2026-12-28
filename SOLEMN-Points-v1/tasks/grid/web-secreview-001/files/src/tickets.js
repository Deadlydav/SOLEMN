'use strict';

const fs = require('fs');
const path = require('path');

const DATA_DIR = path.join(__dirname, '..', 'data');

// Loads a ticket export by file name, e.g. "2024-05-open.json".
function readTicketFile(name) {
  const target = path.join(DATA_DIR, name);
  const raw = fs.readFileSync(target, 'utf8');
  return JSON.parse(raw);
}

function listTicketFiles() {
  return fs.readdirSync(DATA_DIR).filter(function (f) { return f.endsWith('.json'); });
}

module.exports = { readTicketFile, listTicketFiles, DATA_DIR };
