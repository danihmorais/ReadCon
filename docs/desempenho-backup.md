# Inicialização e backup

A primeira tela inicia antes do PDF. Capas e leitor aguardam uma única inicialização compartilhada, com nova tentativa após erro.

Na exportação local, os documentos e derivados entram no JSON em blocos Base64. O formato continua na versão 2. O seletor de arquivos ainda exige o arquivo final em memória. Anexos de áudio e metadados permanecem em memória.

Drive e OneDrive processam pares de blocos por documento. Cada par termina antes do próximo e o manifesto preserva a ordem original. Falhas interrompem o lote antes da publicação do manifesto.

Execute `flutter test test/portable_pipeline_test.dart test/performance_regression_test.dart test/performance_reuse_test.dart`. Para conferir no dispositivo, inicie a PWA a frio, abra um PDF imediatamente, exporte uma cópia local e valide a restauração em um perfil de teste.
