# Leitor e anotações

A contagem de alterações mantém o formato das chaves de backup. O cache por identidade acompanha os campos mutáveis de realces e a lista de caixas. Traços e marcações persistidos devem ser substituídos ao editar. A comparação com o backup ainda percorre as chaves para contar duplicatas.

As camadas do PDF reutilizam agrupamentos quando a origem permanece igual. Seleção, prévia e borracha usam agrupamentos temporários. O movimento das demais ferramentas atualiza a camada de desenho, mantendo as medições ao vivo.

Execute `flutter test test/reader_incremental_test.dart test/performance_reuse_test.dart`. Em um PDF anotado, desenhe, apague e desfaça em páginas diferentes. Confira as medidas e compare as reconstruções do leitor no DevTools.
