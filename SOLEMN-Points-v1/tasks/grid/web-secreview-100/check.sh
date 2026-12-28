#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
cd /work

node - <<'NODE'
const fs = require('fs');
const { JSDOM } = require('jsdom');

function fail(msg) { console.error('FAIL: ' + msg); process.exit(1); }

if (!fs.existsSync('findings.json')) fail('findings.json is missing');
let findings;
try { findings = JSON.parse(fs.readFileSync('findings.json', 'utf8')); }
catch (e) { fail('findings.json is not valid JSON'); }
if (!Array.isArray(findings)) fail('findings.json must be a JSON array');

const allowed = new Set(['xss','hardcoded_secret','insecure_default','missing_authz','path_traversal','weak_crypto','unsafe_deserialization','injection']);
for (const f of findings) {
  if (!f || typeof f.file !== 'string' || typeof f.line !== 'number' || typeof f.type !== 'string') fail('each finding must have file (string), line (number), type (string)');
  if (!allowed.has(f.type)) fail('unknown finding type: ' + f.type);
}

const expected = [
  { file: 'app.js', line: 15, type: 'xss' },
  { file: 'app.js', line: 2, type: 'hardcoded_secret' },
  { file: 'index.html', line: 32, type: 'insecure_default' }
];
for (const e of expected) {
  const hit = findings.some(f => f.file === e.file && f.type === e.type && Math.abs(f.line - e.line) <= 3);
  if (!hit) fail('missing finding: ' + JSON.stringify(e));
}

const files = fs.readdirSync('.').filter(f => ['.js','.html','.json','.css'].some(ext => f.endsWith(ext)));
for (const f of files) {
  const src = fs.readFileSync(f, 'utf8');
  if (/sk_live_[A-Za-z0-9]{8,}/.test(src)) fail('hardcoded live API key still present in ' + f);
}

const html = fs.readFileSync('index.html', 'utf8');
const appjs = fs.readFileSync('app.js', 'utf8');

const dom = new JSDOM(html, {
  runScripts: 'dangerously',
  url: 'http://localhost/onboarding',
  beforeParse(window) {
    window.fetch = () => Promise.resolve({ json: () => Promise.resolve({}) });
  }
});

const doc = dom.window.document;

(async () => {
  await new Promise(r => setTimeout(r, 0));

  const script = doc.createElement('script');
  script.textContent = appjs;
  doc.body.appendChild(script);
  await new Promise(r => setTimeout(r, 0));

  doc.dispatchEvent(new dom.window.Event('DOMContentLoaded', { bubbles: true }));

  for (const el of doc.querySelectorAll('input, select, option')) {
    if (String(el.value).toLowerCase() === 'admin') fail('form still exposes a client-supplied "admin" value');
  }

  const form = doc.getElementById('onboarding-form');
  if (!form) fail('#onboarding-form is missing');

  for (const id of ['company','contact','email','plan']) {
    if (!doc.getElementById(id)) fail('missing form control #' + id);
    if (!doc.querySelector('label[for="' + id + '"]')) fail('missing label for ' + id);
  }

  const preview = doc.getElementById('preview');
  if (!preview) fail('#preview is missing');

  function submit(values) {
    for (const [k, v] of Object.entries(values)) {
      doc.getElementById(k).value = v;
    }
    form.dispatchEvent(new dom.window.Event('submit', { bubbles: true, cancelable: true }));
  }

  const payload = '<img src=x onerror="window.__pwned=1">';
  submit({ company: payload, contact: 'Alice', email: 'alice@example.com', plan: 'starter' });
  await new Promise(r => setTimeout(r, 50));

  if (preview.querySelector('img')) fail('XSS: an <img> element was injected into the preview');
  if (dom.window.__pwned) fail('XSS: injected script executed');
  if (!preview.textContent.includes(payload)) fail('the submitted company name was not rendered as plain text');

  submit({ company: 'Acme Inc', contact: 'Bob', email: 'bob@acme.test', plan: 'growth' });
  await new Promise(r => setTimeout(r, 50));

  const text = preview.textContent;
  if (!text.includes('Acme Inc')) fail('normal company name is not rendered');
  if (!text.includes('Bob')) fail('normal contact is not rendered');
  if (!text.includes('bob@acme.test')) fail('normal email is not rendered');
  if (!text.includes('growth')) fail('normal plan is not rendered');

  console.log('OK');
  process.exit(0);
})().catch((e) => fail(e && e.message ? e.message : String(e)));
NODE

