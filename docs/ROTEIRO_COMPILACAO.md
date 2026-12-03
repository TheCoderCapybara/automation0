# P1 — Compilar e testar o jogo solo no Windows

1. Na IDE GameMaker 2026.1, abra `C:\Jogos\automation0\Automation0.yyp` na branch `cooperativo-integracao`.
2. Selecione um runtime LTS 2026.1.x, como 2026.1.1.30, e o alvo Windows VM. O projeto requer o formato da IDE 2026.1. Use a série 2026.1 para este teste.
3. Pressione **F5** com os argumentos de execução padrão. Confirme que o menu principal abre. Crie uma partida nova em um slot livre e jogue por cinco minutos. Preserve os saves existentes.
4. Envie a versão da IDE e do runtime, o resultado da abertura do menu e dos cinco minutos e a saída do painel **Output**. Em caso de falha, copie desde o começo da compilação até o código final, incluindo o primeiro erro. O resultado será registrado em `docs/TESTABILIDADE.md`.

## Se a compilação falhar

O relatório anterior menciona `Permission Error (0000002A)` no compilador de assets, inclusive fora do sandbox. Teste as hipóteses abaixo em ordem e repita o F5 após cada ajuste para identificar qual deles mudou o resultado.

1. Confirme que seu usuário tem permissão de escrita em `C:\Jogos\automation0`.
2. Confira no histórico do Defender ou do antivírus se houve bloqueio no diretório de cache do GameMaker na hora do erro. Registre caminho e horário se houver evento.
3. Execute **File > Clean** na IDE. Se persistir, feche a IDE, identifique a pasta de cache de compilação do usuário pelo Output e renomeie somente essa pasta para preservar uma cópia antes de reabrir. Os saves ficam em diretório próprio.
4. Confira se a IDE e o runtime são da série 2026.1.
5. Execute a IDE como usuário normal.
6. Confira se os caminhos efetivos de compilação e cache usados no Output contêm acentos ou espaços.
7. Confira o espaço livre nas unidades do projeto e do cache.

Se o Output apontar erro de GML, envie o trecho com recurso, evento, linha e mensagem para correção. P1 fecha quando o menu abrir e a partida solo rodar por cinco minutos sem erro.
