# Gate 0 — teste real do GameMaker (Windows)

O roteiro de transporte está em [GATE0_RESULTADO.md](GATE0_RESULTADO.md). Use o projeto de diagnóstico separado. Ele mede o eco entre GML e Node sem abrir mundos ou acessar saves. A escolha do transporte deve ser registrada antes de integrar a arena de movimento ao mundo principal.

## M1 — Arena de movimento por WebSocket

1. Na raiz, inicie o relay com `$env:AUTOMATION0_ENV = 'local'; node online/lab_server.cjs` e deixe a janela aberta.
2. Na IDE, abra `Automation0.yyp`, selecione **Windows VM** e a configuração **MovementLab**. Gere uma build local para teste. A configuração **Default** deixa os argumentos da arena desativados.
3. Inicie duas instâncias dessa build no PowerShell. Execute primeiro `& 'C:\caminho\Automation0.exe' --a0-movement-host`. Copie o código exibido na janela. Execute a segunda com `& 'C:\caminho\Automation0.exe' '--a0-movement-join=CÓDIGO'`, substituindo `CÓDIGO`.
4. Alterne o foco entre as instâncias. Confira se cada jogador controla só seu avatar, se o convidado se move imediatamente na própria janela e se ambos veem o outro se mover. Teste diagonais, borda, soltura das teclas e observe se aparecem saltos ou correções no convidado.
5. Saia do convidado com **Esc** e confirme que o avatar some do host. Repita com um novo código. Feche o host e confira se a sessão do convidado termina.
6. Confirme em uma execução **Default** que o menu solo abre normalmente mesmo com um argumento da arena presente.

Registre runtime, resultado por etapa, erros e percepção de atraso. A configuração de teste usa seed fixa `1`, dois jogadores e um cenário vazio, sem carregar saves. O host simula os avatares e publica posições a 20 Hz. O convidado usa o movimento GML existente para prever seu avatar. O teste da fábrica e a escala de quatro jogadores pertencem aos gates seguintes. [Configurações no GameMaker](https://manual.gamemaker.io/lts/en/Settings/Configurations.htm)
