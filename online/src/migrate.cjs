'use strict';

const {createHash} = require('node:crypto');
const {readFile} = require('node:fs/promises');
const path = require('node:path');

async function applyMetadata(transaction) {
    const base = path.join(__dirname, '../migrations/001_metadata');
    const sql = await readFile(base + '.sql');
    const expected = (await readFile(base + '.sha256', 'utf8')).trim().split(/\s+/)[0];
    const checksum = createHash('sha256').update(sql).digest('hex');
    if (checksum !== expected) throw Error('checksum SQL inválido');

    const {rows: [schema]} = await transaction.query(
        "SELECT to_regclass('automation0.schema_migrations') IS NOT NULL AS installed",
    );
    if (schema.installed) {
        const {rows: [migration]} = await transaction.query(
            'SELECT checksum FROM automation0.schema_migrations WHERE version = $1', [1],
        );
        if (migration?.checksum !== checksum) throw Error('histórico SQL diverge da migração local');
        return;
    }

    await transaction.exec(sql.toString('utf8'));
    await transaction.query(
        'INSERT INTO automation0.schema_migrations(version, checksum) VALUES ($1, $2)',
        [1, checksum],
    );
}

module.exports = {applyMetadata};
