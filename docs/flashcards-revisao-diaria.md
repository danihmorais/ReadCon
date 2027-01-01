# Revisão diária de flashcards

O dia começa à meia-noite local, como nas estatísticas. Um cartão de um dia respondido às 22h fica disponível na manhã seguinte. O ReadCon mantém a data e hora originais do agendador para os cálculos e o histórico. Etapas de minutos continuam a vencer no horário exato.

Em Agendamento, o SM-2 permite definir o intervalo máximo de 1 a 36500 dias por baralho. O padrão é 365. A alteração vale para as próximas respostas, sem reescrever agendamentos existentes. O FSRS conserva os próprios intervalos.

Cada baralho oferece até 20 novos por dia por padrão. Com limite personalizado, o valor limita tanto o total da sessão individual quanto a quantidade diária de novos. O histórico da primeira resposta determina o consumo da cota. Repetições não consomem outra vaga. O estudo combinado respeita a cota de cada baralho. Revisões vencidas têm prioridade sobre novos e o corte da fila individual preserva as mais antigas.

A retomada recupera os erros de sessões salvas nesta versão. Os registros antigos continuam legíveis, mas não contêm a lista de erros. Consultar detalhes ou estatísticas interrompe a contagem do tempo da resposta.

## Verificação

Execute `flutter test test/daily_review_test.dart test/srs_test.dart test/platform_test.dart`. No PWA, pause após errar um cartão, reabra a sessão e confira a lista de erros ao terminar. Com o cronômetro visível, abra as estatísticas e volte após um minuto. Confira se o tempo mostrado exclui a consulta. Exporte em CSV e TSV e importe no Anki com HTML habilitado. Verifique comparações como `x<y e y>z`, quebras de linha e negrito.
