# Matriz de teste — resultados de 2026-12-03

## Execução reproduzível

`python tools/run_checks.py` (Python 3, Node 22.16.0, sem rede). Exit 0. Validador: 282 recursos, 328 frames, 140 itens, 51 receitas de construção, 3 utilitárias, 105 industriais. Node: 27 testes/subarquivos registrados, 27 passaram, 0 falhas/skip; um subarquivo executa 7 cenários de migração. Crafting: 375 combinações. Arquipélago: 500 seeds, 7.500 ilhas simuladas. Hashes: 164 sprites e um diretório órfão, 841 arquivos íntegros. Checksum da migration: íntegro.

`python tools/run_sql_lab.py`: **NÃO EXECUTADO**, exit 77, PostgreSQL local completo indisponível. A fixture testa privilégios, leitura anon, Unicode, presença, lotação, exclusão e fila, expiração e FKs diferíveis. Não substituir pelo teste estático Unicode.

## Aceite online

| Caso | Estado | Evidência / condição |
|---|---|---|
| Instalação e abertura | NÃO EXECUTADO | Build GameMaker indisponível |
| Single-player regressão | PARCIAL | Validador, migração, crafting, mapa; sem partida real |
| Conta/OTP | BLOQUEADO | API e autenticação de teste faltam |
| Amigos | PARCIAL | Domínio Node: códigos, aceitar, recusar, cancelar, remover, bloqueio |
| Sala privada | PARCIAL | Domínio Node; senha opcional e integração não implementadas |
| Dois clientes reais | BLOQUEADO | Sem relay ou executáveis |
| Três/quatro clientes reais | BLOQUEADO | Sem execução GML cooperativa |
| Rede degradada | NÃO EXECUTADO | Sem transporte; timeout de host testado em relógio sintético |
| Saída do host | PARCIAL | Notificação e metadados Node, não save real |
| Save e versões | PARCIAL | 5 fixtures de escrita/recuperação; retenção e storage pendentes |
| Migração | PARCIAL | 7 cenários adaptados, validação estática; GML real pendente |
| Isolamento | PARCIAL | Regras de acesso do domínio; banco e API não verificados |
| Exclusão de conta | NÃO EXECUTADO | Fixture SQL pronta; Auth/Storage/backups e notificação não implementados |
| Moderação | PARCIAL | Bloqueio, denúncia, suspensão no domínio; operador real não integrado |
| Capacidade e custos | BLOQUEADO | Zero gasto adicional neste lote; capacidade real não medida |
| Compilação/packaging | NÃO EXECUTADO | Runtime/Igor indisponível |
| Redes/dispositivos distintos | BLOQUEADO | Não há ambiente de teste online integrado |

PARCIAL não conta como PASSOU no gate crítico. Casos manuais single-player estão em `../PLAYTEST.md`.


## Contra-auditoria posterior

`python tools/run_checks.py`: 43/43 casos Node aprovados, 0 falhas; crafting 375 combinações; 500 seeds e 7.500 ilhas; validador sem erros; 841 arquivos gráficos intactos. Inclui 10 testes de sequências sociais de 3.000 eventos (30.000 eventos com invariantes, sementes 1–10). São testes de domínio, não dez passagens globais nem clientes GML reais. Cinco novos cenários de regressão reproduziram falhas antes das correções. PostgreSQL segue código 77 e GameMaker não executado. `node tools/audit_economy.cjs` audita receitas, tecnologias e impostos; `python tools/audit_sprite_pixels.py` decodifica 677 PNGs, requer Pillow já instalado. Não contar verificações estáticas como aprovação de runtime.

### Transporte HTTP local (novo)
12 testes de integração em sockets loopback reais: portões de ambiente, eco UTF-8, sessão/revogação, quatro clientes, autorização/papéis, ordem, ACK/retransmissão, host perdido e graça, bloqueio, backpressure, timeout, tickets revogados, duas salas, conexão concorrente, payload inválido e tamanho máximo (alguns casos agrupados). Não há executável GameMaker, teste de gameplay, JWT Supabase, Redis, storage ou PostgreSQL real. `python tools/static_check.py .` verifica referências/eventos, não compilação.
