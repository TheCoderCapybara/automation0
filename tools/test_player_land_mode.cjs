'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {test} = require('node:test');

const step = fs.readFileSync(path.join(__dirname, '../objects/obj_player/Step_0.gml'), 'utf8');
const runStep = new Function('native_remote_control', 'native_replica', 'land_mode', `
    const global = {settings: {controls: {right: 'd', left: 'a', down: 's', up: 'w'}}};
    const keyboard_check = key => key === 'd';
    const instance_exists = Boolean;
    const obj_draw_GUI = {land_mode};
    const native_move_x = 0, native_move_y = -1;
    let hspd = 3, vspd = 2;
    const calls = [];
    const native_movement_step = (x, y) => calls.push([x, y, hspd, vspd]);
    ${step.replace(/\bexit;/g, 'return calls;')}
    return calls;
`);

test('loja de ilhas zera a entrada local e ainda executa o movimento', () => {
    assert.deepEqual(runStep(false, false, true), [[0, 0, 0, 0]]);
    assert.deepEqual(runStep(false, false, false), [[1, 0, 3, 2]]);
    assert.deepEqual(runStep(true, false, true), [[0, -1, 3, 2]]);
    assert.deepEqual(runStep(true, true, true), []);
});
