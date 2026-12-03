# Auditoria quantitativa de economia e progressão

Fonte: `node tools/audit_economy.cjs`. Extração estática e fórmula fiscal pura GML adaptada; nenhum playtest, tempo de produção real ou receita líquida foi medido. Sem alterações de regras.

## Impostos sem melhorias (moedas)

| Dia | Minutos ativos acumulados | Livre | Clássico | Indústria |
|---:|---:|---:|---:|---:|
| 1 | 2 | 5 | 15 | 25 |
| 5 | 10 | 25 | 90 | 170 |
| 10 | 20 | 75 | 540 | 1810 |
| 20 | 40 | 505 | 5400 | 13000 |
| 30 | 60 | 1750 | 13400 | 28000 |
| 45 | 90 | 5500 | 25400 | 50500 |
| 60 | 120 | 9250 | 37400 | 73000 |
| 90 | 180 | 16750 | 61400 | 118000 |
| 135 | 270 | 28000 | 97400 | 185500 |
| 270 | 540 | 61750 | 205400 | 388000 |

Cada dia dura 120 s ativos; pausas e escolhas não estão incluídas. No clássico, dia 10 exige 270 moedas/min; dia 20, 2700/min; dia 60, 18700/min. Soma até dia 60: 900795. O desconto fiscal máximo de 40% sofre arredondamento para múltiplos de 5. São requisitos de arrecadação, não metas de tempo obrigatório de jogo.

## Cadeia tecnológica

| Tecnologia | Escolhas mínimas, incluindo ela e pré-requisitos transitivos |
|---|---:|
| mining | 1 |
| animals | 1 |
| plants | 1 |
| small_ores | 1 |
| mechanics | 2 |
| ceramics | 2 |
| monkey_logistics | 2 |
| farming | 2 |
| automation1 | 3 |
| steelwork | 3 |
| husbandry | 3 |
| food_processing | 3 |
| logistics2 | 4 |
| power | 4 |
| electronics | 4 |
| monkey_tools | 4 |
| chemistry | 5 |
| computing | 5 |
| textile | 5 |
| optics | 6 |
| lightweight | 6 |
| modules | 6 |
| monkey_industry | 6 |
| electric_industry | 7 |
| industrial_logistics | 7 |
| monkey_mastery | 7 |
| electricity2 | 8 |
| solar | 8 |
| advanced_comp | 8 |
| precision | 10 |
| advanced_electronics | 11 |
| processing | 14 |
| express | 17 |

Todas as 33 tecnologias têm grafo acíclico e dependências conhecidas. Escolhas mínimas são limite inferior, não previsão de sorteio ou desbloqueio; perfil, oferta diária e disponibilidade podem atrasar. Uma escolha por dia impede que a logística expressa seja imediata.

## Módulos

| Módulo | Bônus nominal | Custo direto a preços de venda | Valor venda | Tempo receita (s) |
|---|---:|---:|---:|---:|
| capacity_module | 25% | 109 | 123 | 8 |
| capacity_module_2 | 50% | 263 | 400 | 12 |
| capacity_module_3 | 75% | 758 | 1000 | 16 |
| capacity_module_4 | 100% | 2354 | 2640 | 20 |
| speed_module | 25% | 149 | 180 | 8 |
| speed_module_2 | 50% | 320 | 400 | 12 |
| speed_module_3 | 75% | 758 | 1000 | 16 |
| speed_module_4 | 100% | 2354 | 2640 | 20 |
| efficiency_module | 25% | 146 | 180 | 8 |
| efficiency_module_2 | 50% | 320 | 400 | 12 |
| efficiency_module_3 | 75% | 758 | 1000 | 16 |
| efficiency_module_4 | 100% | 2354 | 2640 | 20 |

O custo direto cresce por nível; o bônus aumenta em 25 pontos percentuais. O retorno marginal depende da máquina e do gargalo, não apenas do preço do módulo. A fórmula de velocidade e eficiência contém multiplicadores locais/especializações/níveis legados. Não alterar slot único ou bônus aprovados.

## Receitas e margens

105 industriais e 54 manuais extraídas. Margem bruta = receita de venda do lote − valor de venda dos insumos. Não é lucro líquido (combustível, energia, investimento, esperas, transporte, fontes e bônus não foram considerados). Sete receitas têm margem bruta negativa e duas zero. Equipamentos e reciclagem têm utilidade própria e não precisam ser rentáveis ao vender diretamente.

| Máquina | Produto | Insumos (valor) | Venda lote | Margem bruta |
|---|---|---:|---:|---:|
| montadora_logistica | esteira | 3 | 2 | -1 |
| montadora_logistica | esteira_direita | 2 | 2 | 0 |
| montadora_logistica | esteira_esquerda | 2 | 2 | 0 |
| montadora_logistica | repair_kit | 4 | 3 | -1 |
| montadora_logistica | bridge | 5 | 3 | -2 |
| montadora_logistica | esteira_rapida | 32 | 12 | -20 |
| montadora_logistica | esteira_expressa | 207 | 105 | -102 |
| serraria | plank | 4 | 2 | -2 |
| fundicao | bar_iron | 14 | 10 | -4 |

## Próximos ensaios controlados (não implementados)

Comparar curvas atuais em três perfis, com a mesma seed, vendas, materiais, gastos e tecnologia; medir primeiro ciclo de automação, cobertura fiscal, capital ocioso e minutos de tarefa manual. Avaliar se a taxa penaliza descoberta ou impõe desafio produtivo. Comparar alternativa de aviso contextual no HUD existente, redução inicial e redução de degraus, mantendo a regra original até evidência. Preservar pausa/salvamento e ausência de pressão artificial. Não criar novos menus ou atalhos.

Os dados detalhados por receita podem ser reproduzidos com o script. Nenhum preço ou tempo de jogo foi modificado.
