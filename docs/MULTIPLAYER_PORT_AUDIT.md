# Auditoria do porte multiplayer — Fase A, primeira passagem

Data: 2026-12-02. Base main: d2daf3123a89c0e15fb9118e2edc3a3e533ab918. Fontes posteriores: ux-hotbar-review b81cef72a462734811da0ff1f07363456551ff0a; online-native-rewrite f09dc2a0e57beca021554082090cf919a4cc4fcb.
A nova branch parte da main; NÃO altera gameplay nesta etapa. As melhorias posteriores serão integradas de forma seletiva, não com merge cego do motor Node. Inventário da árvore main: 112 arquivos GML, 76 objetos, 79 recursos .yy de sprites. Escopo lido nesta passagem: fontes centrais abaixo, AGENTS.md, PLAYTEST.md, servidor e módulos de infraestrutura. A leitura exaustiva dos demais eventos/recursos, o diff completo das melhorias posteriores e o validador ainda estão pendentes; não declarar a Fase A concluída.

## Decisões do dono, vinculantes

- Motor GML único, Room1, host jogador; relay Railway; sem regras de gameplay em Node; sem servidor dedicado/P2P/migração de host nesta fase.
- main + melhorias locais revisadas da ux; remover contratos J/N, suas metas/recompensas e UI; preservar pesquisas industriais após revisar conflito com o sistema de tecnologias mais recente. Não misturar versões de módulos: um item por slot elegível, tiers 25/50/75/100%. Preservar replantadora 40 s e barra coerente, remover colhedora/pedreira, restituição integral da receita e conteúdos, excedente no chão, hotbar roda exclusiva, slot 1 destacado inicialmente, zoom padrão fixo, estatísticas em tela própria.
- N fixo 1–4 no save; área N (dimensão aproximada sqrt(N)), lote/capacidade naturais, imposto, preço de ilhas, metas quantitativas e recompensas de pesquisas/expedições N. Receitas e ferramentas não escalam. N=1 não modifica RNG/mapa. Kit 6 madeira/4 pedra por jogador, inclusive ingresso tardio. Jazidas ocupam 2, respeitar vagas.
- Inventário 80 slots/50 por pilha, held, hotbar, fabricação, avatar, câmera e UI pessoais; dinheiro, mundo, fábrica, tempo, pesquisa, marcos e melhorias compartilhados. Índice espacial único no obj_game. Obra avança um frame por trabalhador elegível (soma). Demolição por qualquer membro, crédito ao golpe final; bloqueada enquanto outro edita a máquina. Lease exclusivo, sem abertura concorrente. Trocas pelos drops/depósitos originais. Compras de ilhas e pesquisas por voto.
- Esc local: avatar imóvel, crafting/cooldown continuam se mundo ativo. Mundo congela se todos conectados pausados; também durante decisão diária. Desconectado congela contexto. Nenhuma votação de pausa global. Voto diário: clique 1 destaca e conta ao vencer prazo; clique 2 na mesma opção confirma sem troca, alternativas atenuadas, indicação aos colegas. 30 s monotônico ou todos confirmados; empate/zero primeira carta; eleitores fixos; ingresso tardio observa; único conectado decide imediatamente. Reroll por maioria, custo uma vez. Questão 23 inaplicável.
- Salas privadas por padrão, opção pública após gates de lançamento; salas privadas dos amigos aparecem, entrada sujeita à autorização/senha. Host pode remover, entrada tardia e vagas não ocupadas permitidas, saída libera vaga imediatamente sem apagar contexto salvo. Somente host original reabre; saída normal salva e encerra; perda abrupta aguarda reconexão curta e último save válido. Autosave 30 s e eventos críticos; cloud e backup local. Arquivar saves Node, não converter saves single-player.
- Mesmo sprite com nome/cor discreta; lista de nomes ao segurar Tab. Nome editável com <24 caracteres, sem unicidade/restrição arbitrária; tratar caracteres de controle e texto literal sem execução. Perfil de conquistas comum aos modos, concessão a participantes presentes elegíveis. Estatísticas separadas: dias completos ativos, maior dia, maior saldo compartilhado enquanto conectado; resultados online declarados não competitivos e informados pelo host.
- Windows, staging privado, sem liberar público antes dos testes. Novos scripts auxiliares autorizados, não novos serviços fora do plano sem consulta. Fases autorizadas após decisões, exceto ambiguidades; a arquitetura da infraestrutura deve ser apresentada antes de implementar.

## Mapa inicial de riscos GML (linhas da main congelada)

| Arquivo | Localização | Migração |
|---|---|---|
| objects/obj_draw_GUI/Create_0.gml | 1–3 índices; 430,469,610 ordem; 620 tempo; 646,660,825–826 jogador; 708 input | mover índices ao obj_game; contexto explícito para receitas, reembolso, mão e construção; separar input |
| objects/obj_draw_GUI/Step_0.gml | 21 globals; 27–28,45,52,61,63,134,136,339,341 jogador; 5–396 input; 101,283–306 clocks | controlador local emite intenção; host aplica com contexto autenticado |
| objects/obj_draw_GUI/Draw_0.gml | 3 input | cursor/ghost local |
| objects/obj_draw_GUI/Draw_64.gml | 15,378–392 input; 48,101,260,350 tempo | renderização local, auditar mutações |
| objects/obj_game/Create_0.gml | 13–14,249–250 globals; 115–118,137–138,193–198,308–310,533–534 GUI; 93 RNG; 379–447 ordem; 108,121,478–491,590 pausa | mundo único; funções de jogador recebem contexto; separar decisões locais; remover contratos; preservar RNG N=1 |
| objects/obj_game/Step_0.gml | 8–19 melhorias; 32–78 F2–F8/B/J/N/K/Y/Esc; 66–68 jogador | UI local; compra/pesquisa/votos no host; remover J/N |
| objects/obj_game/Step_1.gml | 1–6 Begin Step | época de energia e solar antes de produção |
| objects/obj_game/Step_2.gml | 1–11 End Step | carga, metas, relógio/imposto uma vez; congela durante escolhas |
| objects/obj_game/Draw_64.gml | 6 relógio; 34–35 GUI; 202–204 jogador | HUD e minimapa locais; Tab; sem efeitos de gameplay |
| objects/obj_parent_construcao/Create_0.gml | 52–60,334,511,523–529,564 GUI; 88,121,518,554 ordem; 12,79,102,127,133,142,200 timers | índice mundo, ordenar energia por ID estável após teste de N=1; não duplicar receitas |
| objects/obj_parent_construcao/Step_0.gml | 6 GUI; 14,22,26,33 refund; 47–59 replantio; 136,213 relógio | preservar lógica, selecionar destinatário explícito, obra soma trabalhadores |
| objects/obj_parent_construcao/Draw_0.gml | 43 global; 50–60,109–113,147–158 jogador/GUI/input; 61–69 tempo | consulta local de seleção e status, não simular máquina |
| objects/obj_player/Step_0.gml | 2 global; 5–6 teclado | buffer de input por ator, mesmo movimento e máscara |
| objects/obj_camera/Create_0.gml | 1 alvo; 12–24 globais | seguir avatar local, vídeo por máquina |
| objects/obj_camera/Step_0.gml | 2–3 GUI/roda; 6–11 globais | retirar zoom de roda, manter proporção |
| objects/obj_mouse/Step_0.gml | 1–7 input/jogador/GUI; 13 busca; 34–39 jogador/tempo | host valida alcance/cooldown/tile e resolve golpe final |
| objects/obj_parent_breakable/Draw_0.gml | 5–15 seleção, select_start escrito no Draw; 23 alarme | estado visual local, HP no host |
| objects/obj_parent_drop_item/Create_0.gml | 3–6 direção por jogador/RNG | origem/direção do ator correto, sorteio do host |
| objects/obj_parent_drop_item/Step_0.gml | 3–4 GUI; 16,24,31,35 jogador | esteira primeiro; jogador mais próximo, empate menor ID, inventário alvo |
| objects/obj_spawner/Create_0.gml | 7 FPS; 35–39 capacidade/GUI; 69 RNG; 82–85 jogador/recursos; 123–131 índice/ordem; 154,166,173 RNG/grama | multiplicador N e índice mundo, testar exclusões de spawn por todos os atores |
| objects/obj_spawner/Step_0.gml | evento completo (28 linhas) | spawn somente host |
| objects/obj_island/Create_0.gml | 12–27 jogador/tempo; 30–58,200 RNG; 206–228 ordem | N=1 trajetória RNG intacta; escala/posições válidas |
| objects/obj_island/Alarm_0.gml | 3–15 continue; 22–27 seed/RNG | fluxo Room1, seed autorizada; restauração única |
| objects/obj_tree/Destroy_0.gml | 2–4 RNG | loot e posição somente host |
| objects/obj_rock/Destroy_0.gml | 2,7,10 RNG | loot/ocultação do minério somente host |
| scripts/scr_save/scr_save.gml | 42–45,58–106,151–152,200–245 iteração/jogador/GUI; 164,187,396–413 globais | versão multiplayer separada, IDs persistentes e contextos por conta; save local intacto |
| scripts/scr_add_to_inventory/scr_add_to_inventory.gml | 7 GUI singleton, 66–67 GUI | player_ctx explícito e operações transacionais |
| scripts/scr_settings/scr_settings.gml | 41–112 settings; 214–281 vídeo/áudio | configurações locais, nunca replicar |
| objects/obj_menu/Create_0.gml | 268–269 load; 315–347 seed/mundo/Room1 | integrar fluxos lobby sem engine paralelo |
| objects/obj_menu/Step_0.gml | 4–114 input/configuração | menu local, nenhuma entrada direta de simulação remota |
| objects/obj_menu/Draw_64.gml | 32,41,81,111,182 globals/tempo | sessão e estatística local, sem dados pessoais alheios |

Inventário não exaustivo. Repetir caça lexical em todos os arquivos incluindo `with`, `instance_find`, `instance_nearest`, `global.*`, input, clocks, RNG, alarmes, ativação/desativação, mudanças de room e Draw com mutação. Revisão semântica necessária além de regex. Após integração seletiva da ux, repetir em nova referência.

## Divergências comprovadas
main ainda tem zoom na roda (camera Step:3), colhedora/pedreira e receitas (GUI Create:153–160,247–248), descrição da replantadora de 30 s (250), contratos (game Step:59–60; game Create:202–318), seis pesquisas, 19 marcos (PLAYTEST). Não importar contratos. Main usa índices 16/32 e inventário nativo, o Node usa células de 64 e agregação. Comparar tecnologia, módulos, sprites, UI e alterações no save da ux antes de integrar. A fonte mais recente das mecânicas deve ser congelada em commit de referência após revisão; nenhum comportamento que diverge do aprovado é aceito automaticamente.

## Classificação do backend legado
Reaproveitar conceitos e contratos de autenticação, amizade 10 dígitos, senha, sala, listagem, sessão, revisão cloud, menu; reescrever server/domain/discovery em API normalizada (domain: somente domínio social/lobby; votação e escala de jogo no GML); sync.cjs reescrever como transporte sem jogo; friend_codes.cjs reaproveitar geração criptográfica com índice UNIQUE e retry. Arquivar factory/industry/logistics/power/land/craft/economy/progression/biology/nature/demolition/stats, catálogos derivados e testes correspondentes somente após substituição e migração. Reaproveitar docs de paridade como requisitos, não como prova. Não portar regras adicionais para Node.

## Bloqueios
Clone via git no ambiente local falhou por DNS; conector GitHub permite leitura e commits, não fornece compilação GM. Não rodou validate_project.py nem suíte do servidor original. Sem acesso aos painéis Railway/Supabase, volume, tráfego, quotas e produção não verificados. Nenhuma alteração funcional nem deploy. Fase A completa e auditoria linha a linha das fontes ainda pendentes.

## Adendo vinculante — respostas finais (2026-12-02)

Substitui as decisões anteriores conflitantes. Orçamento máximo de infraestrutura: R$ 0 de custo adicional; desenvolvimento/testes locais; não contratar, ativar planos, criar serviços reais nem publicar. Qualquer limite de plano gratuito impede lançamento/escala, não autoriza cobrança. PostgreSQL no Supabase existente, staging isolado sem acessar dados reais; Supabase Storage privado. Interface de presença/rate limit em memória somente dev, Redis distribuído obrigatório antes de produção. Beta privado com OTP atual do Supabase; SMTP próprio com domínio verificado só antes de lançamento e mediante autorização, sem contornar quotas. Últimas 5 versões anteriores de save, backups diários por 30 dias. Perda de host: 30 segundos de tolerância. Exclusão: remover dados pessoais e anonimizar histórico estritamente necessário em mundos alheios; retenção de backup e exclusão precisam ser validadas.

Compra de ilhas: **individual, sem votação**, tecla M abre a UI; somente um jogador conectado possui o lease exclusivo da loja; demais recebem indicação de indisponibilidade e não abrem UI. Moedas continuam compartilhadas; host valida saldo, posse, adjacência, pré-requisitos e lease e debita de forma atômica. Produção não pausa durante UI. Release ao fechar, desconectar, expirar, entrar em pausa ou ao perder autorização; revalidação no host a cada compra. Remover a entrada anterior de compra pelo inventário quando M estiver ativo para não duplicar caminhos, sem mudar layout do mapa. N fixo multiplica preço de ilha. Voto diário permanece conforme decisões anteriores. Não iniciar alterações dependentes das duas questões pendentes.

**Pendências reais:** (1) política de moderação/proteção de menores para abertura pública (privado sem chat até decisão e testes; não criar novos recursos sociais); (2) pesquisa: versão mais recente da ux contém cartas tecnológicas, não os programas industriais antigos da main. Confirmar se mantém apenas tecnologias diárias ou restaura programas de pesquisa antigos; caso restaurados, confirmar se entregas de materiais e gastos exigem voto, limiar e prazo. Não introduzir pesquisa paga nova nem modificar sua semântica antes da resposta.

## Revisão de diferenças da árvore (segunda passagem)
Referências mantidas: main d2daf3123a89c0e15fb9118e2edc3a3e533ab918; ux b81cef72a462734811da0ff1f07363456551ff0a; native f09dc2a0e57beca021554082090cf919a4cc4fcb. A main contém 797 blobs e a ux 1221; 466 blobs da ux novos/alterados, nenhum caminho da main removido, 87 arquivos GML novos/alterados. A diferença native vs ux é de cinco caminhos (docs/SINGLE_PLAYER_MECHANICS.md, docs/SINGLE_PLAYER_SOURCE_MANIFEST.json, obj_player Create/Step e scr_save). Não é seguro escolher um merge integral como baseline. Integrar seletivamente assets e recursos nativos/registrados e mecânicas, separar menu misto e recusar engine Node.

- ux obj_game/Create:194–304 tech_ready/tech_pick/roll_upgrades/choose_upgrade; não contém research_programs nem contract_choice; expedições 353–372, compras 887–924 e imposto 1162. main possui seis programas industriais e contratos; decidir restauração antes de implementar pesquisa.
- ux obj_draw_GUI/Step:91–104 compra, 319–325 abre via ação no inventário; manter mapa e mudar abertura/fechamento para M e lease da loja; não modificar no commit de auditoria.
- ux scr_settings controles padrão W/A/S/D/Q/E, sem M; preservar demais controles. Tab roster não deve alterar input de produção nem expor identificadores de conta.
- ux obj_draw_GUI/Create contém hotbar_selected=0 e seleção de slot; preservar.
- A busca lexical automatizada `python tools/audit_multiplayer.py` produz caminhos/linhas, categorias e SHA-256 por fonte, inclusive atribuições candidatas em Draw. Heurística, não parser; precisa revisão manual das ocorrências. Testada em fixture de três linhas, não na árvore integral porque o clone local falhou por DNS. Arquivos de referência restantes e .yy ainda exigem inspeção. Nenhuma alteração funcional.
