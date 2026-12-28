#!/bin/bash
cd /work
#!/usr/bin/env bash
set -euo pipefail
node <<'NODE'
const fs = require('fs');
const path = require('path');
const { JSDOM } = require('jsdom');
const csstree = require('css-tree');

function fail(msg) {
  console.error('FAIL: ' + msg);
  process.exit(1);
}

const cssPath = path.join(process.cwd(), 'styles.css');
if (!fs.existsSync(cssPath)) fail('styles.css missing');
const cssText = fs.readFileSync(cssPath, 'utf8');
const ast = csstree.parse(cssText);

let dashboardRule = null;
let backupRowRules = [];
let hasFloat = false;
let hasAbsoluteOnRow = false;

csstree.walk(ast, {
  visit: 'Rule',
  enter(node) {
    const selector = csstree.generate(node.prelude);
    const decls = {};
    node.block.children.forEach(child => {
      if (child.type === 'Declaration') {
        const prop = child.property.toLowerCase();
        const val = csstree.generate(child.value).trim();
        decls[prop] = val;
        if (prop === 'float') hasFloat = true;
        if (prop === 'position' && val === 'absolute' && selector.includes('.backup-row')) {
          hasAbsoluteOnRow = true;
        }
      }
    });
    if (selector === '.dashboard') {
      dashboardRule = { selector, decls };
    }
    if (selector === '.backup-row') {
      backupRowRules.push({ selector, decls });
    }
  }
});

if (!dashboardRule || dashboardRule.decls.display !== 'grid') {
  fail('.dashboard must use display: grid');
}
if (!dashboardRule.decls['grid-template-columns'] ||
    !/ |repeat/.test(dashboardRule.decls['grid-template-columns'])) {
  fail('.dashboard must define grid-template-columns with at least two tracks');
}
if (backupRowRules.length !== 1) {
  fail('Expected exactly one .backup-row rule, found ' + backupRowRules.length);
}
if (backupRowRules[0].decls.display !== 'flex') {
  fail('.backup-row must use display: flex');
}
if (hasFloat) fail('float declarations must be removed');
if (hasAbsoluteOnRow) fail('position: absolute on .backup-row must be removed');
if (cssText.includes('137px')) fail('magic number 137px must be removed');
if (/:nth-child/.test(cssText)) fail(':nth-child positioning must be removed');

const html = fs.readFileSync('index.html', 'utf8');
const appJs = fs.readFileSync('app.js', 'utf8');
const dom = new JSDOM(html, { runScripts: 'outside-only' });
dom.window.eval(appJs);
const app = dom.window.BackupApp;
if (!app || typeof app.rotateBackups !== 'function' || typeof app.renderBackups !== 'function') {
  fail('BackupApp with rotateBackups and renderBackups must be defined');
}

const backups = [
  { name: 'backup-2024-01-05.tar', size: '1.2 GB', date: '2024-01-05' },
  { name: 'backup-2024-01-03.tar', size: '1.1 GB', date: '2024-01-03' },
  { name: 'backup-2024-01-04.tar', size: '1.3 GB', date: '2024-01-04' },
  { name: 'backup-2024-01-01.tar', size: '1.0 GB', date: '2024-01-01' },
  { name: 'backup-2024-01-02.tar', size: '1.05 GB', date: '2024-01-02' }
];
const rotated = app.rotateBackups(backups, 3);
if (rotated.length !== 3) fail('rotateBackups should keep 3 backups');
if (rotated[0].date !== '2024-01-05' || rotated[1].date !== '2024-01-04' || rotated[2].date !== '2024-01-03') {
  fail('rotateBackups should keep the 3 newest by date');
}
if (backups.length !== 5) fail('rotateBackups must not mutate input');

const container = dom.window.document.createElement('div');
app.renderBackups(container, rotated);
const rows = container.querySelectorAll('.backup-row');
if (rows.length !== 3) fail('renderBackups should render 3 rows');
const firstRow = rows[0];
if (!firstRow.querySelector('.cell.name') || !firstRow.querySelector('.cell.size') || !firstRow.querySelector('.cell.date')) {
  fail('each row must have name, size, and date cells');
}
if (firstRow.querySelector('.cell.name').textContent !== 'backup-2024-01-05.tar') {
  fail('name cell content mismatch');
}

console.log('All checks passed');
NODE

