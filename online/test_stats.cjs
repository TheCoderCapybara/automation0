'use strict';
const A=require('node:assert/strict'),T=require('./stats.cjs');
const w={factory:{day:4,money:25},players:{a:{},b:{}}};T.record(w,[['a',w.players.a]],false);w.factory.money=75;T.record(w,[['a',w.players.a],['b',w.players.b]],true);w.factory.money=0;w.factory.day=5;T.record(w,[['a',w.players.a]],false);
const state={lobbies:{one:{sync:w}}};A.deepEqual(T.account(state,'a'),{days_played:1,best_day:5,max_money:75});A.deepEqual(T.account(state,'b'),{days_played:1,best_day:4,max_money:75});A.deepEqual(T.account(state,'c'),{days_played:0,best_day:0,max_money:0});A.deepEqual(T.account(JSON.parse(JSON.stringify(state)),'a'),T.account(state,'a'));
console.log('Personal server statistics and persistence passed');
