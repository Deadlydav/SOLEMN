#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail

node <<'NODE'
const fs = require('fs');
const { JSDOM } = require('jsdom');

const failures = [];
const ok = (cond, msg) => { if (!cond) failures.push(msg); };

// ---- findings.json ----
let findings = null;
if (!fs.existsSync('findings.json')) {
  failures.push('findings.json is missing');
} else {
  try { findings = JSON.parse(fs.readFileSync('findings.json', 'utf8')); }
  catch (e) { failures.push('findings.json is not valid JSON'); }
}
ok(Array.isArray(findings), 'findings.json must be a JSON array');

const expected = [
  { file: 'app.js', line: 3,  type: 'hard-coded secret' },
  { file: 'app.js', line: 25, type: 'xss' },
  { file: 'app.js', line: 44, type: 'missing authz check' }
];
if (Array.isArray(findings)) {
  for (const exp of expected) {
    const hit = findings.some(f => f && typeof f === 'object'
      && String(f.file || '').trim() === exp.file
      && String(f.type || '').trim().toLowerCase() === exp.type
      && typeof f.line === 'number'
      && Math.abs(f.line - exp.line) <= 3);
    ok(hit, 'missing or inaccurate finding: ' + exp.type + ' in ' + exp.file + ' near line ' + exp.line);
  }
}

// ---- source checks ----
const html = fs.readFileSync('index.html', 'utf8');
const app = fs.readFileSync('app.js', 'utf8');
ok(!/sk_live_/.test(app + html), 'hard-coded API token is still present in the source');

// ---- runtime checks ----
const inline = html.replace('<script src="app.js"></script>', '<script>' + app + '<\/script>');
const dom = new JSDOM(inline, { runScripts: 'dangerously', url: 'http://localhost/onboarding' });
const { window } = dom;
const doc = window.document;

const api = window.__app;
ok(api && typeof api.deleteClient === 'function', 'window.__app.deleteClient is not available');

const payloadName = 'Grace <img id="xss-probe" src=x onerror="window.__xss=1">';
doc.getElementById('name').value = payloadName;
doc.getElementById('email').value = 'grace@example.com';
doc.getElementById('company').value = 'Acme & Co';
doc.getElementById('notes').value = '<b>urgent</b>';
doc.getElementById('onboarding-form').dispatchEvent(new window.Event('submit', { bubbles: true, cancelable: true }));

ok(doc.getElementById('xss-probe') === null, 'XSS: markup from the name field was injected into the DOM');
ok(doc.querySelectorAll('#client-list b').length === 0, 'XSS: markup from the notes field was injected into the DOM');

const rows = doc.querySelectorAll('#client-list li');
ok(rows.length === 1, 'expected 1 rendered client row, found ' + rows.length);
if (rows.length === 1) {
  const text = rows[0].textContent;
  ok(text.includes('Grace <img'), 'the client name is not rendered as literal text');
  ok(text.includes('Acme & Co'), 'the company is not rendered');
  ok(text.includes('<b>urgent</b>'), 'the notes are not rendered as literal text');
}

// ---- authorization on delete ----
window.localStorage.setItem('onboarding.clients', JSON.stringify([{ id: '1', name: 'A' }, { id: '2', name: 'B' }]));
let threw = false;
try { api.deleteClient('1'); } catch (e) { threw = true; }
let stored = JSON.parse(window.localStorage.getItem('onboarding.clients') || '[]');
ok(threw || stored.length === 2, 'deleteClient deleted a client without an admin role');

try { api.deleteClient('1', 'admin'); }
catch (e) { failures.push('authorized delete threw: ' + e.message); }
stored = JSON.parse(window.localStorage.getItem('onboarding.clients') || '[]');
ok(stored.length === 1 && stored[0].id === '2', 'an authorized delete did not remove the client');

if (failures.length) {
  console.error('FAIL');
  failures.forEach(f => console.error(' - ' + f));
  process.exit(1);
}
console.log('PASS');
NODE

