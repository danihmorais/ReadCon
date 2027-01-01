# Biblioteca, Flashcards e Cadernos

Nas três abas, o título usa 22 px e a busca vem logo abaixo. Na Biblioteca, a meta diária fica sob a contagem de livros. Em telas com menos de 600 px de largura, as estatísticas continuam no menu porque a barra compacta não tem o atalho.

## Leitor

Use o ícone de ajustes para abrir a aparência de leitura. O botão de tamanho mantém os comandos de aumentar e diminuir. O menu de três pontos fica por último.

No modo caneta, use dois dedos para ampliar ou reduzir a área visível e as setas para trocar de página. O zoom é visual e não muda a posição das anotações no documento. Toque nos três pontos com o dedo para sair do modo. Abra o menu com a caneta para acessar os demais comandos.

Em **Voz e velocidade**, escolha uma voz local e salve. Para obter outras vozes, instale-as nas opções de fala ou acessibilidade do sistema e toque em **Atualizar vozes**. Só aparecem as vozes locais que o navegador disponibiliza. Se a voz salva estiver indisponível, o navegador escolhe a voz para o idioma do texto.

## Flashcards

Use **Nova pasta** na listagem ou **Nova subpasta** dentro de uma pasta. Digite a frente e o verso diretamente nos campos do cartão. Para formatar uma palavra, selecione o trecho, expanda as ferramentas do campo e escolha a formatação.

## Verificação em dispositivo

- Compare a altura dos títulos e das buscas nas três abas com o mesmo tamanho de janela.
- Com uma caneta ativa, teste as setas, a pinça e os atalhos em PDF, texto e CBZ. Confira se o dedo não muda a ferramenta nem vira a página ao deslizar.
- Em uma janela estreita, abra o seletor do tipo de cartão e confira a largura do menu. Formate parte da pergunta, escreva a resposta e reabra o cartão.

## Último aberto e atalhos do leitor

A Biblioteca salva neste dispositivo a última opção escolhida em **Ordenar por** e a reaplica ao reabrir o ReadCon. Na primeira utilização, vale a ordem de importação. Os favoritos continuam no início da lista.

Em **Biblioteca → Ordenar por → Último aberto**, o livro aberto mais recentemente aparece primeiro, mesmo sem mudança de página. O histórico acompanha o backup e a sincronização. Para cada livro, o aplicativo mantém a abertura mais recente dos dispositivos. A ordem anterior é preservada até que haja datas de abertura reais. Livros sem histórico aparecem depois, na ordem de importação. A ordenação respeita a pasta, a busca e os filtros ativos.

As barras da Biblioteca, de Flashcards, de Cadernos e do leitor exibem, nesta ordem, atualização, nuvem, café e avisos. O café aparece quando o apoio está configurado. Os três pontinhos reúnem Modo leitura e Modo caneta (ou Desativar toque), com caixas de seleção independentes, além de estatísticas, tema e divisão de tela quando disponível. Em telas estreitas, o menu também inclui aparência, pesquisa e marcações salvas.

## Bloqueio do aplicativo

Na PWA, abra **Tema do aplicativo → Bloqueio do aplicativo**. Escolha e confirme uma senha de pelo menos oito caracteres. O ReadCon pedirá o desbloqueio ao iniciar e quando a página voltar do segundo plano. Use **Bloquear agora** para testar sem fechar o livro.

Para alterar a senha ou remover o bloqueio, informe a senha atual. Guarde-a em um gerenciador de senhas. Não há recuperação por e-mail. A proteção é local ao perfil do navegador e à origem da instalação. Não acompanha o backup e não criptografa a biblioteca. Limpar dados do site pode apagar tanto a proteção quanto seus livros.

Em HTTPS, dispositivos com autenticador de plataforma e suporte à extensão PRF do WebAuthn podem habilitar o desbloqueio pelo dispositivo. O sistema escolhe entre digital, reconhecimento facial ou código. Se a verificação falhar ou for cancelada, use a senha do ReadCon. Desativar essa opção desvincula a credencial do app. A chave de acesso pode permanecer no gerenciador do sistema.

A senha é verificada localmente com PBKDF2-HMAC-SHA-256, 600.000 iterações e salt aleatório de 16 bytes. O app guarda apenas os verificadores, os salts e o identificador da credencial. A proteção serve para evitar acesso casual à interface. Quem controla o navegador ou altera seu armazenamento pode removê-la.

Quando o navegador entrega as teclas ao leitor, **Volume +** ou **Page Down** avança e **Volume −** ou **Page Up** volta uma página ou dupla. No iPad, vale a função que o sistema atribui ao botão na orientação atual. O leitor não inverte os comandos novamente. O iPadOS pode reservar os botões físicos para o volume, mesmo com o PWA instalado. Nesse caso, use os controles na tela ou Page Down e Page Up em um teclado externo. Durante a leitura em voz alta, a reprodução de notas ou a gravação, os botões de volume ficam livres para o áudio.

No **Modo leitura**, as barras somem após dois segundos sem contato. Com as barras ocultas, arraste para avançar, voltar ou rolar o documento sem reduzir a área de leitura. Um toque simples volta a exibir os controles. Ao selecionar texto em um PDF ou livro, a barra inferior de ações aparece automaticamente e fica disponível enquanto houver seleção. Se as barras estavam ocultas, as ações aparecem sobre a página, sem mudar o tamanho do conteúdo. Toque fora da seleção para dispensá-la. Virar a página limpa a seleção temporária e as alças, sem apagar marcações salvas. Em duas páginas, a seleção é limpa ao mudar de dupla.

Em PDFs, as duas alças de seleção acompanham o trecho quando as barras somem ou reaparecem. Para conferir em uma tela sensível ao toque, selecione uma palavra com as barras visíveis e aguarde dois segundos. Repita com as barras ocultas e toque para mostrar os controles. Nos dois casos, arraste cada alça e confira se a seleção começa e termina nos caracteres indicados. Repita com zoom e com duas páginas.

Os títulos automáticos das notas de áudio acompanham o idioma do aplicativo na lista, na busca de marcações e nas ações de renomear e excluir. A troca de idioma mantém o nome gravado no backup. Para notas antigas sem número de sequência, o leitor reconhece o formato dos títulos automáticos em português e inglês.

Se o navegador falhar ao enviar um pedido ao processo de leitura de EPUB ou CBZ, o leitor tenta abrir o arquivo diretamente. Ao exportar PDFs, páginas com recorte vazio ou rotação inválida geram uma mensagem no idioma do aplicativo.

Com **Duas páginas lado a lado**, o modo horizontal avança um par por vez. Na **Rolagem vertical contínua**, os pares ficam um abaixo do outro. O modo automático preserva a direção padrão de cada formato.

Ao selecionar uma palavra, o texto e a lupa de **Pesquisar com…** acompanham o fundo do leitor. A lista de provedores acompanha o tema do aplicativo.

## Preferências que acompanham a biblioteca

A ordem dos livros, a ordem dos baralhos, a cor do realce de texto e a velocidade da leitura em voz alta acompanham o backup local e a sincronização pelo Google Drive ou OneDrive. Ao alterar uma dessas opções, o ReadCon marca a biblioteca como modificada para a próxima sincronização. A restauração de uma cópia antiga mantém as preferências locais ausentes na cópia. Valores inválidos são ignorados individualmente.

O **Modo leitura** fica salvo para os próximos livros e acompanha a sincronização. Ao reabrir o leitor, as barras ficam visíveis por dois segundos antes de se ocultarem.

Cada baralho guarda a ordem da lista de cartões, a coluna da grade e o sentido da ordenação. As escolhas acompanham o baralho no backup e na sincronização.

A voz instalada, o bloqueio por senha ou biometria, os avisos locais, a vibração, o bloqueio de toque e as permissões do navegador permanecem locais.

## Contraste e idioma

O leitor usa o fundo da página como referência para o controle de navegação, a porcentagem lida, o contador de busca, as instruções de seleção e os atalhos. As cores de realce têm contorno. A estrela dos favoritos e a caixa de seleção do filtro usam cores diferentes nos temas claro e escuro.

Os títulos de seções de sincronização e transferência, os nomes de algoritmos, a ordenação alfabética, os rótulos do Gemini e os exemplos de endereço vêm dos catálogos de tradução. Identificadores de armazenamento e formatos de arquivo continuam compatíveis com versões anteriores.

O editor de Flashcards acompanha as cores do tema. Em Cadernos, o realce amarelo usa texto escuro, as amostras de cor e espessura têm contorno na cor do texto e o tempo restante dos avisos segue o idioma selecionado.

## Ferramentas do leitor

- Ao desfazer uma exclusão, a seleção permanece no objeto escolhido depois da exclusão. Para conferir, apague a primeira de duas linhas, selecione a segunda e toque em **Desfazer**. Uma troca de cor deve afetar somente a segunda linha.
- Com o toque bloqueado no modo caneta, **Mover página** fica oculto no menu e nos favoritos. Use as setas para navegar. A ferramenta reaparece ao liberar o toque.
- O **Ponteiro laser** acompanha a ponta e desaparece ao soltar, sem gravar um traço no documento.
- Na **Seleção retangular**, arraste pelo menos quatro pixels lógicos em cada eixo. Um toque, uma linha ou um deslocamento menor limpa a seleção anterior.
- Ao medir volume, a prévia mostra a **Área da base** em unidades quadradas. Depois de informar a profundidade, confira o volume em unidades cúbicas.
