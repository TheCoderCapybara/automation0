# AUTOMATION0 — CHECKPOINT

- Base remota `multiplayer-port` `a8e662c9440ac5c51613a42e011bcdadb721f5bd`, conferida por consulta GitHub; main `d2daf3123a89c0e15fb9118e2edc3a3e533ab918`. O clone local foi reconstruído do ZIP; commits locais não são descendentes Git do remoto original. Branch local `auditoria-protocolo-mestre`. Tags locais `archive/multiplayer-port-20261203` e `archive/checkpoint-fase2-20261203`.
- Rodada: saneamento e contra-auditoria local da fase 2 anterior. Não equivale a macro-rodada completa do protocolo mestre. Nenhuma rodada global estável demonstrada.
- Testes: `python tools/run_checks.py`, exit 0; PostgreSQL `python tools/run_sql_lab.py`, exit 77 (não executado); GameMaker não executado. Consulte `TEST_MATRIX.md`.
- Protegidos: 164 sprites registrados, 1 diretório órfão, 841 arquivos iguais ao ZIP base; zero elegíveis por autoria individual comprovada, zero alterações visuais nesta sessão. As duas remoções anteriores estão registradas e autorizadas.
- Decisões: versão 1, D01–D12; sem nova regra de gameplay. P0/P1 corrigidos apenas no escopo das fixtures; release gates bloqueados. Cinco fontes técnicas abertas; pesquisas temáticas de 50 fontes pendentes.
- Custo adicional R$ 0. Nenhum push, merge, deploy ou alteração de infraestrutura. O terminal não resolve github.com; GitHub somente leitura confirmado pelo conector. Não forçar integração por caminhos alternativos sem validar os gates.

## Retomada ordenada

1. Revalidar o checkpoint e comparar hashes/base com GitHub; preservar trabalho novo do dono. Executar suíte local.
2. Rodar laboratório SQL descartável com PostgreSQL e revisar falhas reais (incluindo concorrência, índices, privilégios, cascatas e restauração). Testar saves, carregamento e slots no GameMaker real.
3. Concluir fase 2 apenas com evidência; se houver falhas, corrigir e reexecutar. Não trocar ausência de compilador por aprovação.
4. Fase 3: baseline de performance no GML, otimizações reversíveis, mesma seed/comandos, paridade. Só então fase 4 de integração seletiva na main, preservando branches e histórico.
5. Protocolo mestre: API/relay local e integração GML compartilhada, autenticação de teste, autorização, concorrência, persistência, rede degradada, multiplayer real, custos/Redis, pesquisas temáticas, UX/arte elegível, três macro-rodadas quando possível. Preservar personagem e sell_box.

Condição exata: retomar do ZIP/patch commitado e do hash indicado no relatório entregue junto ao pacote; nenhum processo em segundo plano foi iniciado.

## Novo checkpoint — contra-auditoria aprofundada
Base local anterior `ab715dc`. Correções de prazos/notificações, relógio e validação interna de save; ver FINDINGS e TEST_MATRIX. 43 testes Node, dez seeds sociais, auditoria de economia e 677 PNGs decodificados. Nenhuma regra econômica, sprite, tecla ou painel alterado. Quatorze páginas abertas; nenhuma investigação temática de 50 completa. O pedido de dez passagens globais sem defeitos permanece não atingido (zero comprovadas). PostgreSQL e GameMaker continuam bloqueados; não há transporte de gameplay na branch. Próximos passos: preservar/validar as correções de fase 2 em runtime; tratar limites de contatos e snapshot assíncrono; somente depois prosseguir com performance, integração, paridade online e testes de jogo. Não há execução de nove horas nem em segundo plano. R$ 0 adicional.

## Novo checkpoint — transporte HTTP em laboratório
Base exportada da revisão profunda, branch local `multiplayer-testavel`. Brevo já configurado segundo proprietário; nenhuma alteração de SMTP. Relay HTTP real restrito a loopback, com 12 testes de integração Node, diagnóstico HTTP opcional GML e verificador estático. M0 e M1 parciais; gameplay permanece desativado. Nenhum motor de jogo paralelo, nenhuma alteração de sprite, nenhuma configuração remota. `docs/TESTABILIDADE.md` e `docs/ROTEIRO_TESTE_REAL.md` são a referência dos novos gates. Próximo passo: executar Gate 0 no GameMaker, só depois conectar INPUT/STATE à simulação real; testar SQL em ambiente descartável. A atualização cumulativa deve ser aplicada sobre a base remota original via patch se o DNS continuar indisponível.
