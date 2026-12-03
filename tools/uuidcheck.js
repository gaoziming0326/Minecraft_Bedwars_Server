const crypto = require('crypto');
// 验证离线模式 UUID 算法：UUID.nameUUIDFromBytes("OfflinePlayer:" + name)
const name = 'gaokobe88';
const bytes = Buffer.from('OfflinePlayer:' + name, 'utf8');
const md5 = crypto.createHash('md5').update(bytes).digest();
md5[6] = (md5[6] & 0x0f) | 0x30; // version 3
md5[8] = (md5[8] & 0x3f) | 0x80; // variant
const hex = md5.toString('hex');
const uuid = `${hex.slice(0,8)}-${hex.slice(8,12)}-${hex.slice(12,16)}-${hex.slice(16,20)}-${hex.slice(20)}`;
console.log('computed offline UUID:', uuid);
console.log('usercache UUID      : f935c7aa-b10c-3fb4-a40d-88b4c2b56b0a');
console.log('MATCH:', uuid === 'f935c7aa-b10c-3fb4-a40d-88b4c2b56b0a');
