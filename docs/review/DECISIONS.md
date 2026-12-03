# Decisões vigentes — v1

Fontes: instruções explícitas do proprietário no protocolo mestre e na revisão anterior, mais documentação histórica do projeto. Sem dados privados ou credenciais. O arquivo JSON mantém a versão estruturada.

## D01 — Arquitetura

**Decisão:** Gameplay GML compartilhado; Node somente para serviços, relay e coordenação. Até quatro jogadores; não restaurar motor paralelo.

Origem: Protocolo mestre §§2.1,6.1; auditoria do porte.

Restrição/pendência: Sem compilação ou relay real: autoridade integral não demonstrada.

Evidência: Arquitetura e matriz de aceite.

## D02 — Custo e produção

**Decisão:** R$ 0 adicional; testes locais; sem deploy, DNS, e-mail real, credenciais ou mudanças de infraestrutura real.

Origem: Protocolo mestre §1, §8 e mandato vigente.

Restrição/pendência: Integrações disponíveis não equivalem a autorização de produção.

Evidência: Nenhuma rede externa nos testes.

## D03 — Identidade e salas

**Decisão:** Código de amizade de dez dígitos, salas privadas por padrão, sem chat; bloqueio, denúncia, suspensão.

Origem: Protocolo mestre §2.1; decisão de moderação.

Restrição/pendência: Descoberta pública não ativada; senha opcional e OTP pendentes.

Evidência: private_beta.test.cjs.

## D04 — Host

**Decisão:** Encerrar sessão após perda definitiva do host e tolerância de 30 s para reconexão; preservar save. Não transferir autoridade.

Origem: Decisão de revisão de 2026-12-03; protocolo mestre §2.1.

Restrição/pendência: Domínio local apenas; save/relay real pendente.

Evidência: private_beta.test.cjs.

## D05 — Exclusão de conta

**Decisão:** Excluir mundos do proprietário inclusive compartilhados, e dados associados; notificar membros.

Origem: Instrução específica posterior de 2026-12-03, prevalece sobre seleção de arquivamento.

Restrição/pendência: Exclusão física de Storage, Auth, backups e notificação real pendentes; retenção residual de moderação e auditoria exige política coerente.

Evidência: tools/test_metadata.sql (não executado).

## D06 — Persistência

**Decisão:** Supabase PostgreSQL e Storage privado; memória em desenvolvimento; Redis obrigatório antes de produção; cinco revisões anteriores mais atual e backups diários por 30 dias.

Origem: Decisões de infraestrutura; protocolo mestre §2.1.

Restrição/pendência: Backups reais, Redis e worker não implementados.

Evidência: Matriz de testes.

## D07 — Migração

**Decisão:** Remover Colhedora e Pedreira após backup; restituir receitas integrais, reservas, módulos e estoques. Compensar pesquisas antigas; contratos concluídos não recebem pagamento duplicado.

Origem: Decisões da revisão; histórico main d2daf31.

Restrição/pendência: Migração GML real não executada; cap de segurança pode bloquear saves extremos sem alterar original.

Evidência: test_save_migration.cjs.

## D08 — Unicode

**Decisão:** Permitir emojis ZWJ válidos, nome com máximo de 23 pontos de código; bloquear controles/formato indevido.

Origem: Decisão de revisão de 2026-12-03.

Restrição/pendência: SQL real não executado.

Evidência: test_metadata_unicode.cjs; private_beta.test.cjs.

## D09 — UX e progressão

**Decisão:** Câmera fixa, hotbar com referências, interfaces contextuais; M para loja, sem novos atalhos/poluição; remover contratos e pesquisas antigas; tecnologias diárias; replantio base 40 s; um módulo por slot de 25–100%.

Origem: Protocolo mestre §§2.1,9,12; instrução atual.

Restrição/pendência: Não alterar regras de gameplay sem prova; playtest pendente.

Evidência: PLAYTEST.md; validate_project.py.

## D10 — Arte

**Decisão:** Personagem e sell_box absolutamente protegidos; demais sprites de autoria do dono ou incerta protegidos. Alterar somente elegíveis com proveniência e backup.

Origem: Instrução explícita e protocolo mestre §13.

Restrição/pendência: 164 sprites e um diretório órfão conservadoramente protegidos; nenhuma autoria individual IA comprovada.

Evidência: audit_sprites.py.

## D11 — Git

**Decisão:** Manter histórico e branches; sem force push/exclusões; ordem fase 1 → 2 → 3 → 4; integração em main apenas após gates; documentação antiga arquivada.

Origem: Documento anterior e protocolo mestre §§1,2.1,15.

Restrição/pendência: Exportação local com histórico reconstruído; git de terminal sem DNS; branch remota intocada.

Evidência: git diff --check; hashes da base.

## D12 — Compras e voto

**Decisão:** Compra individual com saldo compartilhado, preço por N, lease exclusivo na loja M; votação diária de 30 s ou unanimidade.

Origem: Decisões multiplayer anteriores; protocolo mestre §2.1.

Restrição/pendência: Parâmetros exatos e validação concorrente ainda devem ser recuperados antes de implementar; não inventar regras.

Evidência: Matriz de aceite.
