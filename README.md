# ReadCon

[![Build por tag](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml/badge.svg?event=push)](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml)
[![Release publicada/atualizada](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml/badge.svg?event=release)](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml)
[![Build manual](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml/badge.svg?event=workflow_dispatch)](https://github.com/danihmorais/ReadCon/actions/workflows/release.yml)

Aplicativo Flutter para Android e Windows x64. Website: https://danihmorais.github.io/ReadCon/. O APK universal e o pacote Windows x64 são publicados nas GitHub Releases.

## Recursos

- Biblioteca local, busca de títulos, progresso, meta diária, sequência de dias de leitura e estatísticas.
- Importação e leitura de TXT, Markdown, HTML, EPUB, PDF e CBZ. Converte MOBI, AZW/AZW3, FB2, DOCX, ODT e RTF em EPUB refluível.
- Marca-texto em texto selecionável de livros e EPUB, com quatro cores, notas, persistência, lista de marcações e remoção.
- No PDF, a seleção usa os limites reais dos fragmentos de texto. O ReadCon grava o destaque como conteúdo de imagem no próprio PDF, mantendo a posição quando o arquivo é aberto em outros leitores.
- Inserção de imagens PNG e JPEG em páginas de PDF, com proporção preservada.
- Captura de foto pela câmera, iniciada somente após a ação do usuário, para inserção em PDF; a permissão de microfone é solicitada apenas ao iniciar uma gravação.
- Notas de áudio por página, com gravações AAC de até 90 segundos e 6 MB, reprodução e exclusão. As notas são incluídas na sincronização privada do Google Drive e ficam disponíveis nos dispositivos conectados à mesma conta.
- Paleta de marcação com caneta, marca-texto livre, borracha, seleção, linhas, setas, polilinhas, retângulos, elipses, polígonos, nuvens, notas, chamadas, pins, carimbos e assinaturas desenhadas. As marcações são persistidas e incorporadas ao PDF como imagens; também são exibidas e salvas junto aos outros livros.
- API Dart nativa para criar, consultar, selecionar, copiar e remover marcações, editar conteúdo/autoria/aparência, gerenciar quadras de texto, respostas, flags e camadas. Traços de caneta usam filtragem de pontos e suavização locais.
- Sublinhado, sublinhado ondulado e tachado em trechos selecionados de PDFs; limpeza das marcações de texto da página; hyperlinks anotados e abertos pela ferramenta de seleção.
- Marcadores de página por livro, captura da página visível em PNG, ferramentas de medição com escala calibrável por página (comprimento, perímetro, área e volume).
- A ferramenta de redação remove conteúdo da região da página com o mecanismo nativo e exporta uma nova cópia após confirmação; o livro original da biblioteca não é alterado. Não remove automaticamente outras ocorrências, metadados ou anexos: revise a cópia antes de compartilhá-la. O relatório informa quantos glifos, imagens e caminhos foram removidos ou modificados.
- Pesquisa global de marcações, trechos grifados e notas em todos os livros da biblioteca.
- Sincronização com Google Drive: cópia automática após alterações e sincronização manual, com detecção de conflito entre versões local e remota.
- Preferências visuais persistentes e sincronizadas pelo Google Drive: tema do app (sistema/claro/escuro), fonte e tamanho do leitor, espaçamento, fundos de página, cor de destaque e atalhos reordenáveis da barra.
- Localização inicial em português e inglês para a biblioteca, personalização visual, busca/tradução e controles principais do leitor; os arquivos ARB permitem acrescentar outros idiomas e ampliar as strings traduzidas.
- Busca no livro aceita palavras e expressões; a tradução no dispositivo funciona para uma palavra ou trecho selecionado, com escolha de idioma.
- Escrita livre com S Pen ou caneta compatível, vinculada às páginas para acompanhar rolagem e zoom; em PDF, os traços são incorporados ao arquivo. Toques do dedo viram a página durante a escrita.
- Inserção de texto digitado em um ponto escolhido da página, com persistência e opção de exclusão; no PDF, o texto é incorporado ao arquivo.
- Lista unificada para consultar e excluir marcações, escrita e textos inseridos, atualizando o PDF imediatamente.
- Notas por livro, flashcards criados a partir de trechos e revisão interativa.
- Leitura em voz alta do sistema, velocidade ajustável e temporizador de parada.
- Tradução de trechos selecionados entre os idiomas compatíveis com o ML Kit, processada no dispositivo após o download inicial dos modelos; leitura em voz alta do trecho selecionado, do texto/EPUB ou da página atual do PDF, com velocidade ajustável e temporizador; dicionário inglês online com definições e exemplos; pesquisa de todas as ocorrências com navegação e realce em texto, EPUB e PDF; OCR das páginas CBZ em cinco sistemas de escrita, tema escuro/sépia. Os modelos OCR são disponibilizados pelo Google Play Services e baixados automaticamente, evitando incorporá-los integralmente ao APK.
- Salvar artigos/capítulos por URL para leitura offline e catálogos OPDS com download de aquisições.
- Exportar/restaurar biblioteca, incluindo arquivos, marca-textos, imagens inseridas, traços de caneta, textos digitados, notas, flashcards, progresso e estatísticas.
- Lembrete diário configurável por notificação local do Android.
- Verificação automática de atualizações no GitHub a cada 24 horas, verificação manual, aviso com notas da versão e abertura do download do APK publicado em Releases.


## CI e publicação

A CI em pull requests e alterações na `main` executa `flutter analyze`, `flutter test` e uma compilação de depuração Windows. A publicação compila o APK universal assinado e o pacote Windows x64 quando uma tag `vMAJOR.MINOR.PATCH` é criada, uma Release é publicada/editada ou o workflow é iniciado manualmente pelo GitHub Actions. O pacote Windows é distribuído como `readcon-windows-x64.zip`; extraia o ZIP e execute `readcon.exe` sem separar os arquivos incluídos. O cache do Gradle reduz o tempo de builds Android subsequentes.

## Atualizações pelo GitHub

O aplicativo consulta a Release estável mais recente do repositório. A verificação automática ocorre, no máximo, uma vez a cada 24 horas; também é possível abrir o menu **Cópias, sincronização e atualizações** e escolher **Verificar atualizações**. Quando existe uma versão mais nova, o ReadCon mostra a versão instalada, a versão disponível e as notas. Se a Release tiver um único APK anexado, o botão **Baixar APK** abre o download direto; caso contrário, abre a página da Release.

### Preparar a assinatura dos APKs

O Android só aceita uma atualização sobre uma instalação existente quando o APK novo é assinado com a mesma chave da instalação atual. O workflow de Release usa uma chave persistente guardada nos Secrets do GitHub. Para manter as instalações feitas com o APK de desenvolvimento local, use o mesmo arquivo `.android/debug.keystore` da máquina que gerou o APK instalado.

No PowerShell, gere o conteúdo Base64 da chave:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\.android\debug.keystore"))
```

No repositório, abra **Settings → Secrets and variables → Actions** e cadastre:

| Secret | Valor |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Resultado Base64 do comando acima |
| `ANDROID_KEYSTORE_PASSWORD` | `android` para a chave debug padrão |
| `ANDROID_KEY_ALIAS` | `androiddebugkey` para a chave debug padrão |
| `ANDROID_KEY_PASSWORD` | `android` para a chave debug padrão |

Mantenha a chave privada em local seguro; não a adicione ao Git. Caso a instalação atual tenha sido assinada com outra chave, use essa chave em vez da debug padrão. Se a assinatura não corresponder, será necessário desinstalar a versão anterior antes de instalar a primeira versão assinada com a nova chave.

### Publicar uma versão

Depois de configurar os Secrets, publique uma tag SemVer estável no formato `vMAJOR.MINOR.PATCH`. Exemplo:

```sh
git tag v1.0.1
git push origin v1.0.1
```

A CI já executa a análise estática e os testes antes do merge. O workflow de Release não repete essas verificações: gera o APK com o número de versão e código de versão derivados da tag e publica automaticamente uma GitHub Release com o arquivo `app-release.apk` e notas geradas pelo GitHub. O código de versão é crescente para que o Android reconheça o APK como atualização. O aplicativo consulta essa Release e direciona o usuário ao arquivo publicado.


## Sincronização com Google Drive

No menu **Cópias, sincronização e atualizações**, escolha **Sincronizar Google Drive** e selecione a própria conta Google na tela de autorização exibida pelo Android. A autorização é solicitada na primeira conexão; as próximas sincronizações reutilizam a conta autorizada. Não é necessário informar IDs de cliente, configurar o Google Cloud ou inserir códigos técnicos no ReadCon.

A sincronização utiliza uma pasta privada do aplicativo no Drive. O arquivo de cópia não aparece na listagem comum do Google Drive; ele é acessado pelo ReadCon nos dispositivos que utilizam a mesma conta Google.

As preferências de aparência e idioma também são incluídas nos backups. Ao usar um backup antigo sem esse campo, as preferências atuais são mantidas.

## Limites

- O marca-texto no PDF depende de texto selecionável. PDFs digitalizados sem camada de texto não permitem selecionar e grifar palavras.
- As imagens adicionadas diretamente ao PDF aceitam PNG e JPEG e são posicionadas no centro da página atual.
- As ferramentas usam código Dart e o mecanismo PDF nativo já utilizado pelo app; nenhum export ou módulo WASM do Drawboard é integrado.
- Marcações visuais antigas do tipo tarja continuam sendo apenas visuais. A ferramenta **Redigir com segurança** aplica remoção permanente da região selecionada somente à cópia exportada; revise o PDF resultante, pois outras ocorrências, metadados e anexos não são removidos automaticamente.
- Notas de áudio são incluídas nos backups do Google Drive. Backups antigos sem notas de áudio preservam as notas locais correspondentes durante a restauração.
- A pasta privada do aplicativo é separada dos arquivos comuns do Drive; o backup não aparece na listagem normal de arquivos do usuário.
- O tamanho do backup depende do volume de livros e imagens armazenados na biblioteca.

## Compilar

Requer Flutter instalado. Para Android, configure também Java e Android SDK. Para Windows, use Windows x64, Visual Studio 2022 com a carga de trabalho **Desenvolvimento para desktop com C++**, Windows SDK e o modo de desenvolvedor do Windows (necessário para links simbólicos dos plugins).

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build windows --release
```

O suporte Windows inicial cobre a plataforma e dependências que oferecem implementação Windows. Recursos que dependem de plugins Android, como Google Drive, ML Kit/OCR/tradução, câmera, TTS e algumas operações de PDF, ainda precisam de implementações equivalentes antes de anunciar paridade funcional com Android.

O build Windows exige links simbólicos para os plugins. Se a compilação local informar que eles não estão disponíveis, habilite o **Modo de desenvolvedor** nas configurações do Windows e tente novamente.