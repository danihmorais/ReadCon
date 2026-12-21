import { readFile } from 'node:fs/promises';

const labels = {
  Title: 'Título', Untitled: 'Sem título', 'Table View': 'Tabela', 'Kanban View': 'Kanban',
  New: 'Novo', 'New Record': 'Novo registro', 'New Group': 'Novo grupo', Calculate: 'Calcular',
  Group: 'Grupo', Ungroups: 'Sem grupo', Properties: 'Propriedades', Filter: 'Filtrar',
  Sort: 'Ordenar', Layout: 'Disposição', Duplicate: 'Duplicar', Delete: 'Excluir',
  'Move Left': 'Mover para a esquerda', 'Move Right': 'Mover para a direita',
  'Add filter': 'Adicionar filtro', 'Add sort': 'Adicionar ordenação', 'Group By': 'Agrupar por',
  'Remove Grouping': 'Remover agrupamento', 'Add filter group': 'Adicionar grupo de filtros',
  'New sort': 'Nova ordenação', 'New filter': 'Novo filtro', 'Add property': 'Adicionar propriedade',
  Basic: 'Básico', Headings: 'Títulos', List: 'Lista', Style: 'Estilo', Page: 'Página',
  'Content & Media': 'Conteúdo e mídia', 'Document Group & Frame': 'Grupos e quadros',
  Date: 'Data', Database: 'Dados', Actions: 'Ações', 'Other Headings': 'Outros títulos',
  'Inline equation': 'Equação no texto', 'New Doc': 'Novo documento', 'Linked Doc': 'Documento vinculado',
  'Image': 'Imagem', Attachment: 'Anexo', Equation: 'Equação', Today: 'Hoje', Tomorrow: 'Amanhã',
  Yesterday: 'Ontem', Now: 'Agora', Todo: 'Tarefa', 'Move Up': 'Mover para cima',
  'Move Down': 'Mover para baixo', Copy: 'Copiar', Text: 'Texto', 'Bulleted List': 'Lista com marcadores',
  'Numbered List': 'Lista numerada', 'To-do List': 'Lista de tarefas', 'Code Block': 'Bloco de código',
  Quote: 'Citação', Divider: 'Divisória', 'Start typing with plain text.': 'Escreva um texto simples.',
  'Create a bulleted list.': 'Crie uma lista com marcadores.', 'Create a numbered list.': 'Crie uma lista numerada.',
  'Add tasks to a to-do list.': 'Adicione tarefas à lista.', 'Code snippet with formatting.': 'Código com formatação.',
  'Add a blockquote for emphasis.': 'Destaque uma citação.', 'Visually separate content.': 'Separe as seções.',
  'Create a equation block.': 'Insira uma equação.', 'Start a new document.': 'Crie outro documento.',
  'Link to another document.': 'Crie um vínculo com outro documento.', 'Insert an image.': 'Insira uma imagem.',
  'Add a bookmark for reference.': 'Salve um link de referência.', 'Attach a file to document.': 'Anexe um arquivo.',
  'Embed a YouTube video.': 'Insira um vídeo do YouTube.', 'Link to a GitHub repository.': 'Vincule um repositório do GitHub.',
  'Embed a Figma document.': 'Insira um arquivo do Figma.', 'Display items in a table format.': 'Organize os itens em uma tabela.',
  'Visualize data in a dashboard.': 'Organize dados em colunas.', 'Shift this line up.': 'Mova esta linha para cima.',
  'Shift this line down.': 'Mova esta linha para baixo.', 'Copy this line to clipboard.': 'Copie esta linha.',
  'Create a duplicate of this line.': 'Duplique esta linha.', 'Remove this line permanently.': 'Exclua esta linha.',
};
for (const [index, size] of ['largest', '2nd', '3rd', '4th', '5th', '6th'].entries()) {
  labels['Heading ' + (index + 1)] = 'Título ' + (index + 1);
  labels['Headings in the ' + size + (index ? ' font size.' : ' font.')] = 'Título de nível ' + (index + 1) + '.';
}

const choice = (en, pt = labels[en]) =>
  '(location.hash === "#en" ? ' + JSON.stringify(en) + ' : ' + JSON.stringify(pt) + ')';
const template = (en, pt) => '${' + choice(en, pt) + '}';

export const editorLabels = {
  name: 'readcon-editor-labels',
  setup(build) {
    const filter = /@blocksuite\/(data-view\/dist|blocks\/dist\/(database-block|_common\/configs\/text-conversion|root-block\/(widgets\/slash-menu\/config|edgeless\/components\/auto-complete\/utils))).*\.js$/;
    build.onLoad({ filter }, async ({ path }) => {
      let contents = await readFile(path, 'utf8');
      contents = contents.replace(/\b(name|defaultName|groupName|description|placeholder|text): '([^'\n]+)'/g,
        (original, prop, text) => Object.hasOwn(labels, text) ? prop + ': ' + choice(text) : original);
      contents = contents.replace(/>(Untitled|New Record|New Group|New|Group|Ungroups)</g,
        (_, text) => '>' + template(text) + '<');
      if (path.endsWith('/database-block/data-source.js')) {
        // BlockSuite 0.19 disables editing on every mobile database.
        // Respect the document permission on touch devices too.
        const permission = /this\._model\.doc\.readonly \|\|\s*(?:\/\/[^\n]*\s*)?IS_MOBILE/;
        if (!permission.test(contents)) throw Error('Review BlockSuite database permissions');
        contents = contents.replace(permission, 'this._model.doc.readonly');
        // Keep the initial view in the same undo step as the new database.
        // Subsequent user-created views still get their own history entry.
        const addView = /(viewDataAdd\(viewData\) \{\s*)this\._model\.doc\.captureSync\(\);/;
        if (!addView.test(contents)) throw Error('Review BlockSuite database history');
        contents = contents.replace(addView, '$1if (this._model.views.length) this._model.doc.captureSync();');
        contents = contents.replace("create('Status',", 'create(' + choice('Status', 'Situação') + ',')
          .replace('Task ${i + 1}', template('Task', 'Tarefa') + ' ${i + 1}');
        for (const [key, text] of Object.entries({ TODO: 'A fazer', 'In Progress': 'Em andamento', Done: 'Concluída' }))
          contents = contents.replace("value: '" + key + "'", 'value: ' + choice(key, text));
      }
      contents = contents.replace('Calculate ${ArrowDownSmallIcon()}', template('Calculate') + ' ${ArrowDownSmallIcon()}')
        .replace('${views.length - count} More', '${views.length - count} ' + template('More', 'a mais'))
        .replace(/"Type '\/' (to insert|for command)"/g, choice('Write here…', 'Escreva aqui…'));
      return { contents, loader: 'js' };
    });
  },
};
