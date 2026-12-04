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

test('inventários da arena são isolados e recriar o avatar mantém o estoque da conta', () => {
    const inventorySource = readFileSync(path.join(__dirname,
        '../scripts/scr_add_to_inventory/scr_add_to_inventory.gml'), 'utf8');
    const labSource = readFileSync(path.join(__dirname,
        '../scripts/scr_lab_movement/scr_lab_movement.gml'), 'utf8');
    const inventoryFunctions = inventorySource.slice(inventorySource.indexOf('function scr_inventory_starting_kit'),
        inventorySource.indexOf('function scr_drop_item'))
        .replace(/repeat \((\d+)\) ([^;]+);/g, 'for (let i = 0; i < $1; i++) $2;');
    const bind = labSource.slice(labSource.indexOf('    bind_inventory ='),
        labSource.indexOf('    depot_by_id =')).replace(/\[\$\s+/g, '[');
    const {bind_inventory, scr_add_to_inventory, scr_inventory_occupied_slots} = new Function(`
        const noone = null;
        const ITEM_STACK_LIMIT = 50;
        const player_inventory = {};
        const account = 'host';
        const use_world = false;
        const world_avatar = noone;
        const plank_recipe = {};
        const spill_craft = () => {};
        const scr_bind_crafting = () => {};
        const array_create = (size, value) => Array(size).fill(value);
        const array_length = array => array.length;
        const array_push = (array, value) => array.push(value);
        const instance_exists = () => false;
        const is_struct = value => value !== null && typeof value === 'object';
        ${inventoryFunctions}
        let bind_inventory;
        ${bind}
        return {bind_inventory, scr_add_to_inventory, scr_inventory_occupied_slots};
    `)();
    const host = {}, guest = {}, rejoined = {};
    bind_inventory(host, 'host');
    bind_inventory(guest, 'guest');
    assert.equal(scr_add_to_inventory('log', guest.lab_inventory), true);
    bind_inventory(rejoined, 'guest');
    assert.equal(rejoined.lab_inventory, guest.lab_inventory);
    assert.deepEqual(scr_inventory_occupied_slots(rejoined.lab_inventory.inventory), [
        {slot: 0, type: 'log', qty: 7}, {slot: 1, type: 'stone', qty: 4},
    ]);
    assert.equal(host.lab_inventory.inventory[0].qty, 6);
});
