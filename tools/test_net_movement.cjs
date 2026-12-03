'use strict';

const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const path = require('node:path');
const source = readFileSync(path.join(__dirname, '../scripts/scr_net/scr_net.gml'), 'utf8');
const reconcile = new Function(`
    const point_distance = (x, y, u, v) => Math.hypot(u - x, v - y);
    const lerp = (a, b, factor) => a + (b - a) * factor;
    ${source.slice(source.indexOf('function scr_net_reconcile_movement'), source.indexOf('// Canal da arena.'))}
    return scr_net_reconcile_movement;
`)();

test('snapshots atrasados dentro da tolerância não freiam o avatar em movimento', () => {
    const player = {x: 0, y: 0, is_running: true, hspd: 5, vspd: 0};
    for (let tick = 1; tick <= 20; tick++) {
        player.x += 15;
        reconcile(player, player.x - 30, 0);
        assert.equal(player.x, tick * 15);
    }
    reconcile(player, 250, 0);
    assert.equal(player.x, 299);
    assert.equal(player.hspd, 5);
});

test('ao parar, converge à posição do host e corrige divergências grandes', () => {
    const player = {x: 100, y: 40, is_running: false, hspd: 0, vspd: 0};
    for (let tick = 0; tick < 25; tick++) reconcile(player, 80, 20);
    assert.deepEqual([player.x, player.y], [80, 20]);
    player.is_running = true;
    player.hspd = 5;
    reconcile(player, 250, 250);
    assert.deepEqual([player.x, player.y, player.hspd, player.vspd], [250, 250, 0, 0]);
});
