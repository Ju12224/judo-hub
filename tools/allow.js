#!/usr/bin/env node
// Manage who gets answers. node tools/allow.js add <login> | remove <login> | block <login> | list
// Max 3 allowed names (slot 1 = repo owner Ju12224, cannot be removed). Case-insensitive. Run only after the owner agrees in chat.
'use strict';
const fs = require('fs');
const path = require('path');
const MAX = 3, OWNER = 'ju12224', LOGIN = /^[A-Za-z0-9](?:[A-Za-z0-9-]{0,38})$/;
const names = (text) => String(text || '').split(/\r?\n/).map((l) => l.trim()).filter((l) => l && l[0] !== '#').map((l) => l.toLowerCase());
function read(f) { try { return fs.readFileSync(f, 'utf8'); } catch (e) { return ''; } }
function writeNames(f, text, list) {
  const comments = String(text || '').split(/\r?\n/).filter((l) => l.trim()[0] === '#');
  fs.writeFileSync(f, comments.concat(list).join('\n') + '\n');
}
// pure: returns {ok, message, allowed, blocked}
function apply(cmd, login, allowed, blocked) {
  allowed = allowed.slice(); blocked = blocked.slice();
  const l = String(login || '').toLowerCase();
  if (cmd === 'list') return { ok: true, message: 'allowed: ' + allowed.join(', ') + (blocked.length ? '\nblocked: ' + blocked.join(', ') : ''), allowed, blocked };
  if (!LOGIN.test(l)) return { ok: false, message: 'not a valid GitHub login', allowed, blocked };
  if (cmd === 'add') {
    if (blocked.indexOf(l) >= 0) return { ok: false, message: l + ' is blocked', allowed, blocked };
    if (allowed.indexOf(l) >= 0) return { ok: true, message: l + ' is already allowed', allowed, blocked };
    if (allowed.length >= MAX) return { ok: false, message: 'the list is full (max ' + MAX + ')', allowed, blocked };
    allowed.push(l); return { ok: true, message: 'added ' + l + ' as slot ' + allowed.length, allowed, blocked };
  }
  if (cmd === 'remove' || cmd === 'block') {
    if (l === OWNER) return { ok: false, message: 'the owner cannot be removed or blocked', allowed, blocked };
    allowed = allowed.filter((x) => x !== l);
    if (cmd === 'block' && blocked.indexOf(l) < 0) blocked.push(l);
    return { ok: true, message: (cmd === 'block' ? 'blocked ' : 'removed ') + l, allowed, blocked };
  }
  return { ok: false, message: 'usage: node tools/allow.js add|remove|block <login> | list', allowed, blocked };
}
module.exports = { apply, names, MAX };

if (require.main === module) {
  const fa = path.join(__dirname, 'allowed.txt'), fb = path.join(__dirname, 'blocked.txt');
  const ta = read(fa), tb = read(fb);
  const r = apply(process.argv[2], process.argv[3], names(ta), names(tb));
  if (r.ok && process.argv[2] !== 'list') { writeNames(fa, ta, r.allowed); writeNames(fb, tb, r.blocked); }
  (r.ok ? console.log : console.error)(r.message);
  process.exit(r.ok ? 0 : 1);
}
