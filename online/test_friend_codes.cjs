'use strict';
const assert=require('node:assert/strict');
const F=require('./friend_codes.cjs');
assert.equal(F.valid('1234567890'),true);
for(const v of ['123456789','12345678901','123456789a','1234567890\n',1234567890,null])assert.equal(F.valid(v),false);
const accounts={a:{friendCode:'oldhex',alias:'A'},b:{friendCode:'1234567890'},c:{friendCode:'1234567890'}};
const draws=[1234567890,9876543210,9876543210,1111111111];
assert.equal(F.migrate(accounts,()=>draws.shift()),2);
assert.equal(accounts.a.friendCode,'9876543210');
assert.equal(accounts.a.alias,'A');
assert.equal(accounts.b.friendCode,'1234567890');
assert.equal(accounts.c.friendCode,'1111111111');
assert.equal(F.migrate(accounts),0);
const used=new Set(Object.values(accounts).map(a=>a.friendCode));
for(let i=0;i<200;i++){const code=F.generate(used);assert.equal(F.valid(code),true);}
assert.equal(used.size,203);
assert.throws(()=>F.generate(new Set(['1234567890']),()=>1234567890));
console.log('Friend code regression tests passed');
