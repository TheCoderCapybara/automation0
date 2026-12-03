# Revisão incremental do beta privado

Base 944f88fcb99eb8eb93081b3486c469dcdd1ba4c0. R$0, sem deploy. Domínio local de salas privadas, códigos de amizade de dez dígitos, solicitação/aceite, convites de 5 minutos, sala com lease de 1h renovável, máximo 4 jogadores, bloqueio, denúncia categorizada e suspensão por operador. Sem chat ou diretório público. Bloqueio separa jogadores (host remove alvo, caso contrário o bloqueador sai). Decisões de TTL provisórias.

19 asserções executadas na classe em runtime JavaScript isolado. Testes Node registrados, não executados no Node; RNG não testado neste ambiente. Não é uma API ou integração GML. Antes de exposição: autenticação, autorização do operador, quotas e rate limits, persistência transacional, revogação de tickets, relay, proteção de menores, retenção e backups. Estado local pode crescer sem limites; não expor à internet.

Auditoria SQL 001: permite visibilidade pública, não inclui convites nem restrição de presença única; nome vazio permitido e controle Unicode incompleto; faltam transações e políticas operacionais. Nenhuma alteração no Supabase. Também faltam sincronização de gameplay, reconexão, lease da loja M, inventário individual, voto diário, compilação e testes GameMaker com dois clientes. Não declarar online jogável. Manter somente tecnologias diárias recentes.
