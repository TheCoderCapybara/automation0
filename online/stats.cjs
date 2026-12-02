'use strict';
const zero=()=>({days_played:0,best_day:0,max_money:0});
function record(w,active,completed){for(const [,p] of active){const s=p.statistics??=zero();s.best_day=Math.max(s.best_day,w.factory.day);s.max_money=Math.max(s.max_money,w.factory.money);if(completed)s.days_played++;}}
function account(state,id){const out=zero();for(const l of Object.values(state.lobbies)){const s=l.sync?.players?.[id]?.statistics;if(!s)continue;out.days_played+=s.days_played;out.best_day=Math.max(out.best_day,s.best_day);out.max_money=Math.max(out.max_money,s.max_money);}return out;}
module.exports={record,account};
