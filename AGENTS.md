# Regras do projeto Automation0

- Sempre partir do último commit de main e preservar o estilo GML existente.
- Cada tipo de item deve possuir um recurso de sprite exclusivo, inclusive intermediários, combustível, construções e drops. Não reutilizar sprites de outros tipos como placeholder; criar um sprite dedicado e registrar no projeto.
- Blocos minerais brutos devem ter sprites independentes, mas aparência indistinguível até o processamento, para preservar o minério oculto.
- Usar sprites nativos no mundo e ajustar ícones proporcionalmente aos slots.
- Não modificar os sprites do personagem (`spr_player`, `spr_player_running*`) nem `spr_sell_box`, inclusive PNGs, camadas, frames e metadados .yy.
- Manter a interface simples: evitar atalhos novos, sobreposição de painéis e botões, e complexidade desnecessária fora da progressão de automação do fim de jogo.
