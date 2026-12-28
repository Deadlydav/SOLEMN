'use strict';

const fs = require('fs');
const path = require('path');

const DATA_DIR = path.join(__dirname, '..', 'data');

// Loads a ticket export by file name, e.g. "2024-05-open.json".
function readTicketFile(name) {
  if (typeof name !== 'string' || name.length === 0) {
    throw new Error('ticket file name is required');
  }
  const base = path.resolve(DATA_DIR);
  const target = path.resolve(base, name);
  if (target !== base && target.indexOf(base + path.sep) !== 0) {
    throw new Error('ticket file is outside the data directory');
  }
  const raw = fs.readFileSync(target, 'utf8');
  return JSON.parse(raw);
}

function listTicketFiles() {
  return fs.readdirSync(DATA_DIR).filter(function (f) { return f.endsWith('.json'); });
}

module.exports = { readTicketFile, listTicketFiles, DATA_DIR };
