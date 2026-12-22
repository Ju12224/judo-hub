#!/usr/bin/env node
// Used by Claude to answer a route request. NOT part of the hub parts.
// usage: node tools/answer-request.js <steps.json> [waypoints-code-or-comma-separated-names] [--allow-unknown]
// steps.json: { "steps":[{"type":"go","spot":"Bank","speed":"slow"},{"type":"wait","seconds":10}], "repeat":true, "say":"..." }
// Prints the markdown comment body (a JUDO-REPLY fenced JSON block + one sentence). Post it with:
//   gh issue comment <number> --repo Ju12224/judo-hub --body-file <file>
'use strict';
const fs = require('fs');
const SPEEDS = ['slow', 'normal', 'fast', 'instant'];
const norm = (s) => String(s || '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();

function validate(input) {
  const errors = [];
  if (!input || typeof input !== 'object' || Array.isArray(input)) return { errors: ['top level must be an object {steps, repeat, say}'] };
  if (!Array.isArray(input.steps) || input.steps.length < 1) return { errors: ['"steps" must be a non-empty array'] };
  if (input.steps.length > 100) return { errors: ['too many steps (max 100)'] };
  if (input.repeat !== undefined && typeof input.repeat !== 'boolean') errors.push('"repeat" must be true or false');
  const steps = [];
  input.steps.forEach((s, i) => {
    const at = 'step ' + (i + 1) + ': ';
    if (!s || typeof s !== 'object') { errors.push(at + 'must be an object'); return; }
    if (s.type === 'go') {
      if (typeof s.spot !== 'string' || !s.spot.trim()) { errors.push(at + '"spot" must be a non-empty string'); return; }
      if (s.spot.length > 40) { errors.push(at + '"spot" is longer than 40 characters'); return; }
      if (s.speed !== undefined && SPEEDS.indexOf(s.speed) < 0) { errors.push(at + '"speed" must be one of ' + SPEEDS.join('/')); return; }
      const o = { type: 'go', spot: s.spot.trim() };
      if (s.speed !== undefined) o.speed = s.speed;
      steps.push(o);
    } else if (s.type === 'wait') {
      if (typeof s.seconds !== 'number' || !isFinite(s.seconds) || s.seconds < 0 || s.seconds > 3600) { errors.push(at + '"seconds" must be a number from 0 to 3600'); return; }
      steps.push({ type: 'wait', seconds: s.seconds });
    } else errors.push(at + '"type" must be "go" or "wait"');
  });
  if (errors.length) return { errors };
  let say = typeof input.say === 'string' ? input.say.replace(/[`\r\n]+/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 300) : '';
  const repeat = input.repeat === true;
  if (!say) say = 'I made ' + steps.length + ' step' + (steps.length === 1 ? '' : 's') + (repeat ? ' that repeat forever.' : '.');
  return { value: { steps, repeat, say } };
}

function spotNamesFrom(arg) {
  if (!arg) return null;
  const t = arg.replace(/\s+/g, '');
  if (t.indexOf('JUDO1W:') === 0) {
    const d = JSON.parse(Buffer.from(t.slice(7), 'base64').toString('utf8'));
    return (d.wps || []).filter((w) => w && typeof w.name === 'string').map((w) => w.name);
  }
  return arg.split(',').map((x) => x.trim()).filter(Boolean);
}
function unknownSpots(value, names) {
  if (!names) return [];
  const known = names.map(norm);
  return value.steps.filter((s) => s.type === 'go').map((s) => s.spot).filter((sp) => {
    const w = norm(sp);
    return !w || !known.some((n) => n && (n === w || n.indexOf(w) >= 0 || w.indexOf(n) >= 0));
  });
}
function render(value) {
  return 'Here is your route (paste or wait for the editor to pick it up):\n\n```\nJUDO-REPLY\n' + JSON.stringify(value) + '\n```\n\n' + value.say + '\n';
}
module.exports = { validate, unknownSpots, spotNamesFrom, render };

if (require.main === module) {
  const args = process.argv.slice(2), allow = args.indexOf('--allow-unknown') >= 0;
  const rest = args.filter((a) => a !== '--allow-unknown');
  if (!rest[0]) { console.error('usage: node tools/answer-request.js <steps.json> [waypoints-code-or-names] [--allow-unknown]'); process.exit(1); }
  let input;
  try { input = JSON.parse(fs.readFileSync(rest[0], 'utf8')); } catch (e) { console.error('Cannot read steps JSON: ' + e.message); process.exit(1); }
  const r = validate(input);
  if (r.errors) { console.error('Invalid steps:\n - ' + r.errors.join('\n - ')); process.exit(2); }
  let names = null;
  try { names = spotNamesFrom(rest[1]); } catch (e) { console.error('Cannot read the waypoints code/names: ' + e.message); process.exit(1); }
  const unk = unknownSpots(r.value, names);
  if (unk.length && !allow) { console.error('Unknown spot(s): ' + unk.join(', ') + ' (use --allow-unknown to keep them as red rows)'); process.exit(2); }
  process.stdout.write(render(r.value));
}
