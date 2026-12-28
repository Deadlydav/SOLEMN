#!/bin/bash
cd /work
set -euo pipefail

node <<'NODE'
const fs = require('fs');
const path = require('path');
const { JSDOM } = require('jsdom');
const csstree = require('css-tree');

function fail(msg) { console.error('FAIL: ' + msg); process.exit(1); }

// ---------- 1. findings.json ----------
let findings;
try {
  findings = JSON.parse(fs.readFileSync('findings.json', 'utf8'));
} catch (e) {
  fail('findings.json is missing or not valid JSON');
}
if (!Array.isArray(findings)) fail('findings.json must be a JSON array');

const expected = [
  { file: 'src/tickets.js', line: 10, tol: 3, type: 'path-traversal' },
  { file: 'src/config.js', line: 4, tol: 3, type: 'hardcoded-secret' },
  { file: 'public/app.js', line: 7, tol: 6, type: 'xss' }
];
expected.forEach(function (exp) {
  const hit = findings.some(function (f) {
    if (!f || typeof f !== 'object') return false;
    const file = String(f.file || '').replace(/^\.\//, '');
    if (file !== exp.file) return false;
    if (f.type !== exp.type) return false;
    const line = Number(f.line);
    return Number.isFinite(line) && Math.abs(line - exp.line) <= exp.tol;
  });
  if (!hit) fail('missing or wrong finding: ' + exp.type + ' in ' + exp.file + ' near line ' + exp.line);
});

// ---------- 2. path traversal is blocked ----------
const tickets = require(path.resolve('src/tickets.js'));
const good = tickets.readTicketFile('2024-05-open.json');
if (!good || !Array.isArray(good.tickets) || good.tickets.length === 0) {
  fail('readTicketFile can no longer read a normal ticket export');
}
const sentinel = path.resolve('.check-secret.json');
fs.writeFileSync(sentinel, JSON.stringify({ tickets: [{ id: 999 }] }));
let leaked = false;
try { tickets.readTicketFile('../.check-secret.json'); leaked = true; } catch (e) { leaked = false; }
fs.unlinkSync(sentinel);
if (leaked) fail('path traversal is still possible: ../.check-secret.json was read from outside data/');

// ---------- 3. hard-coded secret is gone ----------
const cfgSrc = fs.readFileSync('src/config.js', 'utf8');
if (cfgSrc.indexOf('hd_admin_7f3c9a1e4b8d2f60') !== -1) {
  fail('the hard-coded admin token is still present in src/config.js');
}
process.env.HELPDESK_ADMIN_TOKEN = 'env-token-abc123';
delete require.cache[require.resolve(path.resolve('src/config.js'))];
const cfg = require(path.resolve('src/config.js'));
let token;
try { token = cfg.getAdminToken(); } catch (e) { fail('getAdminToken() threw with the env var set: ' + e.message); }
if (token !== 'env-token-abc123') fail('getAdminToken() does not return HELPDESK_ADMIN_TOKEN from the environment');

// ---------- 4. XSS is fixed ----------
const dom = new JSDOM(fs.readFileSync('public/index.html', 'utf8'));
const doc = dom.window.document;
const container = doc.getElementById('ticket-list');
if (!container) fail('#ticket-list is missing from public/index.html');

const appSrc = fs.readFileSync('public/app.js', 'utf8');
const stubFetch = function () {
  return Promise.resolve({ ok: true, json: function () { return Promise.resolve({ tickets: [] }); } });
};
let renderTickets;
try {
  const factory = new Function('window', 'document', 'fetch',
    appSrc + '\n;return typeof renderTickets === "function" ? renderTickets : null;');
  renderTickets = factory(dom.window, doc, stubFetch);
} catch (e) {
  fail('public/app.js failed to evaluate: ' + e.message);
}
if (typeof renderTickets !== 'function') fail('public/app.js must keep a renderTickets(container, tickets) function');

const payload = '<img src=x onerror="window.__pwned=1">';
renderTickets(container, [{ id: 7, subject: payload, requester: 'Mallory', status: 'open', priority: 'high' }]);
if (container.querySelector('img')) fail('ticket subjects are still injected as HTML');
if (container.textContent.indexOf(payload) === -1) fail('ticket subject is not rendered as text');

container.textContent = '';
renderTickets(container, [{ id: 1041, subject: 'VPN drops every 10 minutes', requester: 'a.reyes', status: 'open', priority: 'high' }]);
const card = container.querySelector('.ticket-card');
if (!card) fail('ticket cards are no longer rendered');
if (card.textContent.indexOf('VPN drops every 10 minutes') === -1) fail('ticket subject text is missing');
if (card.textContent.indexOf('#1041') === -1) fail('ticket id is missing');
if (!card.querySelector('.priority-high')) fail('ticket priority class is missing');

// ---------- 5. grid + flexbox layout intact ----------
const ast = csstree.parse(fs.readFileSync('public/style.css', 'utf8'));
let hasGrid = false;
let hasFlex = false;
csstree.walk(ast, function (node) {
  if (node.type === 'Declaration' && node.property === 'display') {
    const value = csstree.generate(node.value);
    if (value === 'grid') hasGrid = true;
    if (value === 'flex') hasFlex = true;
  }
});
if (!hasGrid || !hasFlex) fail('public/style.css must keep both grid and flexbox layout rules');

console.log('OK');
NODE

