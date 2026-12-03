'use strict';

const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFile} = require('node:fs/promises');
const path = require('node:path');
const {PGlite} = require('@electric-sql/pglite');
const {applyMetadata} = require('./src/migrate.cjs');

test('PostgreSQL em memória aplica a migração e verifica os papéis e metadados', async t => {
    const db = new PGlite();
    t.after(() => db.close());
    await db.exec('CREATE ROLE anon NOLOGIN; CREATE ROLE authenticated NOLOGIN; CREATE ROLE service_role NOLOGIN BYPASSRLS;');
    await db.transaction(async tx => {
        await applyMetadata(tx);
        await applyMetadata(tx);
        await tx.exec(await readFile(path.join(__dirname, '../tools/test_metadata.sql'), 'utf8'));
    });
    await db.exec("UPDATE automation0.schema_migrations SET checksum = repeat('f', 64)");
    await assert.rejects(() => db.transaction(applyMetadata), /histórico SQL/);
});
