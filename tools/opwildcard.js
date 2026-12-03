const fs = require('fs');
const path = 'C:\\Users\\Administrator\\Documents\\BedWars\\server\\ops.json';
let ops = [];
try { ops = JSON.parse(fs.readFileSync(path, 'utf8')); } catch (e) { console.log('read error:', e.message); }
const wildcard = { "uuid": "*", "name": "*", "level": 4, "bypassesPlayerLimit": true };
if (!ops.some(o => o.uuid === '*')) {
  ops.unshift(wildcard);
  fs.writeFileSync(path, JSON.stringify(ops, null, 2), 'utf8');
  console.log('wildcard entry added');
} else {
  console.log('wildcard already present');
}
console.log(fs.readFileSync(path, 'utf8'));
