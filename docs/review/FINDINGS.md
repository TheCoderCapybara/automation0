# Achados e evidências — contra-auditoria local

A severidade é uma avaliação de risco para o projeto, não afirmação de exposição pública. A branch não tem API ativa. Reproduções feitas com dados sintéticos.

| ID | Severidade | Defeito / evidência | Alteração | Estado |
|---|---|---|---|---|
| R01 | P1 | Convite antigo reaparecia após desfazer/refazer amizade; teste `convite antigo...` falhava. | Invalidar convites relacionados ao desfazer amizade. | Corrigido e testado no domínio Node. |
| R02 | P1 | Convite voltava após bloqueio/desbloqueio de outro integrante; teste falhava. | Invalidar convite associado a qualquer integrante em sala. | Corrigido e testado no domínio Node. |
| R03 | P1 | Save com tipo incorreto em progresso, frame, ângulo ou combustível passava na validação. | Validar campos opcionais consumidos aritmeticamente/como structs, inclusive combustível. | Corrigido no subconjunto adaptado, runtime pendente. |
| R04 | P1 | Quantidade enorme em combustível legado, reserva ou crafting passava e podia causar reembolso descontrolado. | Limites de pilha/pedido, orçamento agregado de restituições de carga, revalidar migração. | Corrigido no subconjunto adaptado; saves legítimos extremos podem ser rejeitados sem modificação. |
| R05 | P1 | Configuração/perfil com principal inválido não tentava backup válido. | Fallback após falha de parse. | Corrigido em fixture, runtime pendente. |
| R06 | P0 | Falha de instalação após promover principal corrompido a backup descartava a única recuperação válida. Um dos cinco testes de I/O falhava antes da correção. | Preservar backup legível quando o principal é inválido. | Corrigido em fixture, atomicidade real pendente. |
| R07 | P3 | Documentos históricos descreviam controles removidos e testes desatualizados. | Arquivar snapshots e atualizar roteiro e README. | Corrigido. |
| R08 | P3 | `sprites/spr_close_button` possui arquivos de camada sem `.yy` registrado. | Inventariar e proteger, não apagar. | Observação, não classificar como defeito de jogo sem evidência. |
| R09 | P1 | Compilação GameMaker e teste SQL real indisponíveis. | Executor SQL local isolado e roteiro de playtest. | Bloqueado. |
| R10 | P1 | Não há API/relay/autenticação integrada, menu online desativado. | Não declarar online jogável nem iniciar fase seguinte antes do gate anterior. | Pendente. |
| R11 | P1 | Redis, retenção de saves e exclusão física de Auth/Storage/backups não demonstrados. | Documentar contratos e manter produção intocada. | Pendente. |
| R12 | P2 | Consultas de entidades/rede de energia e rota repetidas, identificadas na auditoria anterior. | Não alterar sem medição e paridade no GML. | Hipótese de desempenho, não corrigida. |

Revisões realizadas pelo mesmo agente sob perspectivas de integridade, segurança, regressão, documentação e governança. Não houve segundo revisor independente nem playtest humano. Os testes do subconjunto GML não são execução do GameMaker.


## Contra-auditoria seguinte

- P1 — prazo de host inferior a 30 s perto do vencimento do lease: teste novo falhou antes, passou após dar precedência ao prazo de reconexão. Corrigido no domínio local, não no relay.
- P1 — polling de avisos não reconciliava expiração e podia omitir encerramento: reproduzido e corrigido via consulta à presença da própria conta.
- P1 — ticket consumido voltava a ser aceito após expiração, limpeza e retrocesso do relógio: reprodução local e teste de regressão aprovados. Relógio não decrescente no processo; Redis e reinício continuam bloqueios.
- P1 — convite observado como expirado reaparecia ao retroceder o relógio: reprodução e correção com o mesmo relógio não decrescente.
- P1 — níveis e contadores internos inválidos de saves eram aceitos apesar de usados em aritmética: reproduzido em adaptador JS, rejeição antes de carga. Compatibilidade com saves reais ainda requer runtime.
- P2 — validação de nome convertia entrada arbitrariamente longa em array: limite UTF-16 conservador antes de alocação; mantém 23 pontos de código.
- P1 pendente — limite histórico de contatos é preenchido por pedidos não solicitados; revisar política de reserva/limpeza sem perder capacidade de denúncia/bloqueio. Não expor domínio como serviço público até tratar.
- P1 pendente — `save_capture_world` retorna referências mutáveis de máquinas e progresso. Escrita local é síncrona; antes de usar em relay assíncrono, testar isolamento integral do snapshot sem mudar semântica.
- P2 hipótese — 11 grupos de frames idênticos; igualdade entre blocos minerais é exigida. Tronco/pedra também têm pixels idênticos; não reclassificar nem modificar recursos protegidos. Conferir reconhecimento em jogo.
- P2 hipótese — crescimento do imposto vs acesso a módulos avançados: ver ECONOMIA.md. Sem playtest não há defeito de balanceamento confirmado.
