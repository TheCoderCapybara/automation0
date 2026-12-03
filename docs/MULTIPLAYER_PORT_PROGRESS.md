# Execução do porte — primeira base integrada
Referências: main d2daf3123a89c0e15fb9118e2edc3a3e533ab918; ux b81cef72a462734811da0ff1f07363456551ff0a; anterior multiplayer-port 055c2fced030169eb22cbe105ef8cb0a9368aff7.
Decisões finais: privado por padrão, sem chat, bloqueio/denúncia/suspensão pelo operador, proteção de menores; manter somente tecnologias diárias, não restaurar contratos/programas antigos. R$0, sem publicação ou contratação. 
Integração: 412 blobs de recursos/código nativo e ferramentas da ux (exclui backend Node, package/railway, docs legados e automações de deploy); alterações locais nos caminhos listados abaixo. Isso é baseline experimental, não prova de auditoria semântica exaustiva.
- Room1 e objetos mais recentes, sprites/recursos registrados, módulos, expedições, tecnologias, manutenção, hotbar, estatísticas, replantio.
- Loja de ilhas por M (local): fecha inventário/mão, posicionamento e ferramenta; retira botão duplicado. Exclusividade remota ainda não implementada.
- Índices de mundo em obj_game.world_index; Room1 cria obj_game antes da caixa de venda e spawners; GUI criado antes do obj_game, getters consultam somente quando mundo existe. Registro/remoção de portas e footprints apontam ao controlador.
- Corrige refund das máquinas retiradas conforme receita histórica main: colhedora 12 plank/8 stone/2 iron_plate; pedreira 12 plank/10 stone/3 iron_plate.
- Entrada de movimento normalizada: mesma física e animação originais extraídas em método do ator. Apenas local por padrão, nenhuma conexão criada.
- Menu online legado preservado como fonte de integração, mas ações HTTP bloqueadas e entrada/host desativados; não envia OTP, não usa produção, não apaga arquivo de sessão por mismatch. Salas e saves legados permanecem nas branches anteriores; não foram migrados.
Limites: revisão estática de mudanças direcionadas; compilação GML, testes reais, auditoria de todos os eventos e índices ainda pendentes. Não alterar saves de produção; testar em cópias. Não afirmar paridade nem que a fase B acabou. 
Próximo trabalho dependente: separar save de mundo/contexto; substituir referências globais; IDs de rede e leases; integração de API/relay local; replicação, inventários, votação, persistência, testes.

## Segunda etapa: contexto de save e inventário
- `save_capture_personal(player, gui)` captura os slots, mão, hotbar, crafting e avatar explicitamente. `save_capture_world` não escreve disco; `save_game` mantém a mesma escrita e formato local. `save_apply_avatar` e `save_apply_inventory` restauram somente o ator/destinatário, na mesma ordem anterior de restauração do mundo. Referências retornadas precisam de serialização imediata; não constituem protocolo de delta. IDs estáveis e estado em trânsito ainda não incluídos.
- `scr_add_to_inventory` e `scr_refund_item` recebem GUI opcional; chamadas antigas continuam selecionando o único GUI local. Não há ainda seleção remota de destinatário nem contexto de construção por conta. Não confundir com inventário multiplayer concluído.
- Remove acesso HTTP legado do menu experimental e desativa também a entrada de contas em configurações. Dados de produção intocados. Runtime GML não validado.
