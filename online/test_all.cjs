'use strict';
const {spawnSync}=require('node:child_process');
const path=require('node:path');
for(const file of ['test.cjs','test_sync.cjs','test_factory.cjs','test_industry.cjs','test_power.cjs','test_friend_codes.cjs','test_parity.cjs','test_world.cjs','test_craft.cjs','test_logistics.cjs','test_progression.cjs','test_network_parity.cjs','test_replant.cjs','test_discovery.cjs','test_stats.cjs','test_biology.cjs','test_playability.cjs','test_retired_structures.cjs','test_demolition.cjs','test_craft_overflow.cjs']){
 const result=spawnSync(process.execPath,[path.join(__dirname,file)],{stdio:'inherit'});
 if(result.error)throw result.error;if(result.status!==0)process.exit(result.status||1);
}
console.log('All cooperative backend regression suites passed');
