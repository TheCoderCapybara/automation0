# Auditoria de paridade cooperativa

Objetivo: compartilhar a experiência do single-player, mantendo servidor autoritativo, inventário pessoal, máquinas e economia comuns, votação e reconexão. A versão 2 é aplicada às novas salas; mundos legados não são convertidos.

| Revisão | Referência local | Integração cooperativa | Verificação |
| --- | --- | --- | --- |
| 1. Mundo | Arquipélago procedural, terreno e recursos | Park–Miller, setores por seed, compra, pontes, colisão, coleta por golpes, kit inicial | test_world |
| 2. Fabricação | Catálogo GML, dependências, tempos e fila | Receitas com dependências, reserva de insumos, cancelamento, fila individual persistente | test_craft |
| 3. Indústria | Serraria, receitas industriais e esteiras | Combustível, máquinas, sete tipos de logística, direção, buffers, junções e receitas alternativas | test_industry, test_logistics, test_power |
| 4. Economia | Imposto, preços, escolhas diárias, recursos finitos | Economia compartilhada, votação, tecnologias, especializações, jazidas e extratores | test_progression, test_parity |
| 5. Cliente e rede | HUD, sprites, câmera, inventário, progresso | HUD adaptado, orientação visual, cache de terreno por revisão, confirmação idempotente, reconexão | test_sync, test_network_parity |

## Divergências ainda abertas

- O motor local GML e o motor Node continuam separados: a migração não é uma execução literal do mesmo código.
- Grade cooperativa de 64 px, em vez da grade local de 32 px; posicionamento e dimensões ainda precisam de testes comparativos.
- Inventário cooperativo por tipo (limite por item), não as 80 pilhas locais com drag-and-drop; interface das máquinas e controles ainda adaptados.
- Automação biológica, papéis completos dos macacos, manutenção, durabilidade, conquistas, expedições, replantio e todos os desbloqueios locais não estão integralmente portados.
- Coleta entrega ao inventário; não reproduz toda a física dos itens soltos.
- Comparação visual e temporal quadro a quadro, compilação GameMaker e sessão real de 1–4 clientes com Railway/SQLite ainda exigem execução no ambiente do projeto.
- O acesso remoto permanece privado; não habilitar publicação aberta sem revisão específica de segurança.

## Regressão

Executar `node online/test_all.cjs`. Criar uma sala nova para validar a versão 2. Verificar login persistente, reconexão, compra de ilha compartilhada, fila de fabricação pessoal, transferência entre esteiras, consumo de combustível, escolha diária e continuação após reinício. Aguardar o deploy do servidor antes de usar o cliente atualizado.
