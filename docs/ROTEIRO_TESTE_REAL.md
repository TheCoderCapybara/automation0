# Gate 0 — teste real do GameMaker (Windows)

Use o projeto original `C:\Jogos\automation0`, sem criar outro projeto. Preserve seus saves existentes; o diagnóstico não usa dados de autenticação, não inicia partida cooperativa e não exige Brevo. Antes de atualizar, confira `git status` e preserve mudanças locais.

1. Execute `python tools/run_checks.py` na raiz. Se qualquer teste falhar, não avance.
2. Em PowerShell, execute `$env:AUTOMATION0_ENV="local"` e `node online/lab_server.cjs`. Mantenha a janela aberta. Não altere o bind nem a porta padrão 8788.
3. Abra `Automation0.yyp` no GameMaker. Pressione F5 sem argumentos: compile e confira menu, mundo single-player, save e reload. Anote versão IDE/runtime e qualquer erro. O menu cooperativo continua desabilitado.
4. Gere um executável Windows de desenvolvimento **local** com o GameMaker, sem publicar. Execute-o com argumento `--a0-net-probe` (ex.: `& "C:\caminho\Automation0.exe" --a0-net-probe`). Alternativamente, configure o mesmo argumento de execução no IDE se sua versão oferecer essa opção. Não use a build de distribuição. O menu principal aciona duas requisições de eco (1 KiB e 16.000 caracteres) somente com esse argumento.
5. Consulte o log de debug ou `automation0_net_probe.txt` na área de saves/sandbox do jogo. Resultado esperado: `GATE0 HTTP: PASSOU`. Confirme que a data do arquivo corresponde a esta execução; resultado antigo não vale. Se o servidor estiver desligado, nova execução deve informar FALHOU após timeout/erro.
6. Feche o jogo e encerre o processo Node com Ctrl+C. O modo normal sem argumento não inicia o teste.

Registre versão de runtime, compilação, resultado de cada caso e mensagem do log. Um sucesso comprova apenas HTTP de ida e volta entre GML e Node local, não uma partida. Só após esse gate, implementar alimentação e aplicação de INPUT/STATE do host GML (M1). A replicação de entidades, comandos de inventário, votação e saves vêm depois. Não é necessário criar outro diretório de projeto para os próximos updates.
