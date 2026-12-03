# Pesquisa técnica — lote de correções objetivas

Cinco fontes oficiais abertas e consultadas em 2026-12-03. São referências para correções mecânicas, não uma investigação temática de 50 fontes concluída. O protocolo permite tratar bugs triviais/correções objetivas com documentação pertinente. Nenhuma regra de design nova foi incorporada.

| Fonte | Achado aplicado | Limitação |
|---|---|---|
| [GameMaker — variable_clone](https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/Variable_Functions/variable_clone.htm) | Clonagem de structs/arrays aninhados e profundidade padrão; confirma a escolha anterior de snapshot pessoal. | Não valida runtime do projeto. |
| [GameMaker — json_parse](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/File_Handling/Encoding_And_Hashing/json_parse.htm) | Parse inválido lança exceção; null vira undefined; referências de runtime exigem atenção. | Não alterar conversão de referências sem verificar compatibilidade histórica. |
| [GameMaker — file_rename](https://manual.gamemaker.io/lts/en/GameMaker_Language/GML_Reference/File_Handling/File_System/file_rename.htm) | Rename pode falhar e opera sob sandbox; verificar destino e preservar recuperação. | Não comprova garantia de atomicidade/flush do sistema real. |
| [OWASP — Authorization Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) | Negar por padrão, conferir autorização a cada operação; revogação não deve deixar autorização antiga reutilizável. | Domínio local não equivale à autenticação ou segurança de API real. |
| [PostgreSQL 17 — SET CONSTRAINTS](https://www.postgresql.org/docs/17/sql-set-constraints.html) | Verificar as FKs diferíveis após cascata em transação de teste. | A fixture SQL foi preparada, mas não executada por falta de binários. |

Alternativas consideradas: preservar código com defeitos (rejeitada pelas reproduções); reescrever sistema inteiro (rejeitada por risco e falta de runtime); corrigir pontos objetivos e criar testes locais (adotada). Contraevidência: limites de validação podem rejeitar saves extremos; arquivos originais nunca são alterados pela leitura e teste de runtime permanece obrigatório.

Investigações de 50 fontes por tema, pesquisa de preço/cotas, design de progressão, UX, arte, performance e arquitetura de relay continuam pendentes. Não contabilizar resultados de busca como fontes lidas.

## Contra-auditoria econômica, social e visual — 2026-12-03

14 páginas abertas nesta sessão (uma já constava na rodada anterior). São referências pontuais, não 50 por investigação. As páginas da wiki Satisfactory de marcos/guia não abriram: não contabilizadas. Páginas promocionais de jogos só demonstram princípios declarados, não valores comparáveis de balanceamento. Nenhum valor de outro jogo foi copiado.

| Fonte | Achado e aplicação proposta | Limite |
|---|---|---|
| [OWASP WebSocket Security](https://cheatsheetseries.owasp.org/cheatsheets/WebSocket_Security_Cheat_Sheet.html) | Limites de mensagens, autorização, backpressure e sessão; gate de transporte. | Relay ausente. |
| [OWASP Authorization](https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html) | Reavaliar acesso ao consultar objetos; negar por padrão. | Já consultada; não comprova API. |
| [Factorio FFF 327](https://www.factorio.com/blog/post/fff-327) | A automação substitui tarefas manuais em ordem compreensível; não acelerar artificialmente todo o início. | Experiência de outro projeto. |
| [Factorio FFF 241](https://www.factorio.com/blog/post/fff-241) | Evitar informações redundantes e tarefas sem propósito; ensinar com objetivos claros. | Relato de desenvolvimento. |
| [Factorio — módulos](https://wiki.factorio.com/Module) | Separar efeitos de velocidade, produtividade e consumo; comparar custo marginal de cada nível. | Não copiar percentuais. |
| [shapez 2](https://shapez2.com/) | Desafio logístico com metas e ritmo escolhido pelo jogador. | Não possui os mesmos impostos. |
| [Dyson Sphere Program](https://store.steampowered.com/app/1366540/Dyson_Sphere_Program/) | Expansão de escala e objetivo final de engenharia. | Descrição comercial. |
| [Mindustry](https://store.steampowered.com/app/1127400/Mindustry/) | Cadeias abastecem metas concretas; cooperação na mesma campanha. | Não introduzir combate. |
| [Oxygen Not Included](https://store.steampowered.com/app/457140/Oxygen_Not_Included) | Pressão de recursos combinada com gestão de energia e decisões. | Sobrevivência distinta do Automation0. |
| [Satisfactory](https://store.steampowered.com/app/526870/Satisfactory/) | Reduzir trabalho manual e permitir expansão cooperativa. | Descrição comercial; não prova tempos ou custos. |
| [IGDA GASIG](https://igda-gasig.org/get-involved/sig-initiatives/resources-for-game-developers/sig-guidelines/) | Remapeamento e feedback; diretriz histórica. | A própria página recomenda referências atuais. |
| [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/basic/) | Controles simples, tamanho legível, feedback não só por cor. | Teste visual em runtime pendente. |
| [Xbox XAG 101](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/101) | Medir texto real em tela e permitir configuração. | Nenhuma captura de gameplay real disponível. |
| [Factorio — Production statistics](https://wiki.factorio.com/Production_statistics) | Distinguir produção, consumo e desempenho por unidade de tempo. | Aproveitar painel existente, sem tecla nova. |

Hipóteses: (A) preservar a curva atual e informar melhor a reserva fiscal; (B) reduzir o crescimento inicial; (C) ajustar apenas o degrau intermediário após medir tempo de automação. Adotada A apenas como recomendação de estudo: nenhuma alteração de curva/interface incorporada. B/C exigem partidas comparáveis com disponibilidade de recursos, energia e sorteio. A satisfação deve resultar de domínio, decisões e feedback, sem pressão de uso compulsivo. Não atingimos a meta de 50 fontes nem executamos playtest.
