# Automation0 — roteiro ativo de teste local

Esta revisão é experimental, não compilada no GameMaker e não publicada. O menu online permanece desativado enquanto não há transporte, autenticação e integração GML reais. O estado verificável fica em `ESTADO_DO_PROJETO.md` e `review/TEST_MATRIX.md`.

## Antes de jogar

1. Abra `Automation0.yyp` na cópia isolada desta revisão. Não faça pull sobre arquivos locais alterados.
2. Preserve uma cópia externa dos quatro slots e do perfil. Teste primeiro em mundo novo, depois em cópias de saves antigos.
3. Rode `python tools/run_checks.py` na raiz e compile pelo IDE GameMaker. Os testes automatizados não substituem essa compilação.

## Controles atuais (inspeção de código, não playtest)

| Ação | Controle |
|---|---|
| Movimento | W, A, S, D (configurável) |
| Inventário | Q (configurável) |
| Atacar, selecionar ou colocar | Clique esquerdo, conforme contexto |
| Abrir máquina ou cancelar posicionamento | Clique direito |
| Hotbar (10 posições) | Clique, roda do mouse, 1–9 e 0; atribuir a partir do inventário; clique direito remove referência |
| Loja de ilhas | M; escolha no mapa com clique |
| Girar | R, durante posicionamento ou sobre construção elegível |
| Reparar | Segurar o botão esquerdo sobre a construção danificada, com kit de reparo |
| Cópia de configuração (avançado) | C / V, quando aplicável |
| Demolir construção | Shift + botão esquerdo |
| Conta-gotas | Q sobre uma construção |
| Fabricação | Clique esquerdo (1), direito (lote), Shift + esquerdo (máximo) |
| Melhorias diárias | Escolha e novo sorteio pelos cartões/botão na tela |
| Módulos | Ferramenta de melhoria selecionada, interface contextual |
| Pausa/fechar/cancelar | Esc, conforme contexto |

Não há zoom pela roda, entrega de contratos J/N ou programas de pesquisa F6. A roda seleciona hotbar. A complexidade dos sistemas de produção não exige novos atalhos nesta revisão.

## Casos de aceite pendentes no runtime

- [ ] Compilação e abertura em janela/tela cheia, incluindo resolução pequena e ultrawide.
- [ ] Mundo novo em três seeds: terreno inicial, caixa de venda, recursos e câmera fixa. Reabrir mundo sem perder progresso.
- [ ] Quatro slots: criar, continuar, alternar, salvar, excluir; arquivo inválido nunca aparece como vazio; corrupção do principal recupera o backup; sem backup válido, volta ao menu sem sobrescrever.
- [ ] Saves v1 de teste: máquinas aposentadas, itens na mão, atalhos, estoques, combustível, módulos, drops, fila de crafting e pesquisas parcialmente entregues. Conferir materiais antes/depois, overflow, segunda carga sem duplicação, e aviso de migração.
- [ ] Colher recursos, pagar imposto, escolher melhoria diária pela tela; testar novo sorteio e persistência.
- [ ] Loja M durante corrida: animação para, movimento fica zerado; fechamento retorna controle e clique não alcança mundo.
- [ ] Hotbar, crafting, máquina, módulo e inventário: foco, arrastar, cancelar, inventário cheio e falta de material. Atalhos são referências e não criam itens.
- [ ] Replantadora: contador e barra de crescimento base de 40 s, árvore natural não conta erroneamente na área plantada; colher e verificar ciclo. Macacos equipados podem cumprir conquista de coleta automática de árvore replantada.
- [ ] Cabana, curral, plantação e depósitos: ausência de recurso, combustível, lotação, configuração e restituição.
- [ ] Extrator, triturador, fundição, prensa, esteiras e junções: rotas, filtro, congestionamento, orientação, save com itens em trânsito, conservação de inventário.
- [ ] Rede elétrica: um/quatro/cinco consumidores, solar, acumulador, desligamento/destruição de poste, reconexão e múltiplos geradores; preservar ordem de atendimento existente.
- [ ] Módulos de 25% a 100% e slots: cada tipo ocupa sua posição; comparar bônus e custos, sem novos atalhos.
- [ ] Progressão até computação: dependências e marcos, produção após primeiro supercomputador, perfil separado da partida.
- [ ] Identidade visual: personagem, caixa de venda, ícones, minérios ocultos e animações intactos. Testar leitura em contexto, sem editar arte protegida.

## Multiplayer

Nenhum percurso de ponta a ponta está aprovado. Testes unitários de domínio e tickets são locais e não simulam um executável. Antes de liberar: autenticação OTP de teste, API, relay, isolamento, saves e recuperação, Redis, dois a quatro clientes GameMaker reais e redes distintas; depois medir capacidade e custo. A matriz detalhada está em `review/TEST_MATRIX.md`.
