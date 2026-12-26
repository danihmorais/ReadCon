import { readFile } from 'node:fs/promises';

const catalogs = {};
for (const lang of ['pt', 'en']) {
  const url = new URL('../../lib/l10n/app_' + lang + '.arb', import.meta.url);
  catalogs[lang] = JSON.parse(await readFile(url, 'utf8'));
}

const labels = {
  "Title": "sortTitle",
  "Untitled": "notebookUntitled",
  "Table View": "notebookTableView",
  "Kanban View": "notebookKanbanView",
  "New": "freshLabel",
  "New Record": "notebookNewRecord",
  "New Group": "notebookNewGroup",
  "Calculate": "calculateButton",
  "Group": "notebookGroup",
  "Ungroups": "notebookUngroups",
  "Properties": "notebookProperties",
  "Filter": "notebookFilter",
  "Sort": "notebookSort",
  "Layout": "notebookLayout",
  "Duplicate": "uiDuplicate",
  "Delete": "deleteButton",
  "Move Left": "notebookMoveLeft",
  "Move Right": "notebookMoveRight",
  "Add filter": "notebookAddFilter",
  "Add sort": "notebookAddSort",
  "Group By": "notebookGroupBy",
  "Remove Grouping": "notebookRemoveGrouping",
  "Add filter group": "notebookAddFilterGroup",
  "New sort": "notebookNewSort",
  "New filter": "notebookNewFilter",
  "Add property": "notebookAddProperty",
  "Basic": "basicCard",
  "Headings": "notebookHeadings",
  "List": "editorList",
  "Style": "notebookStyle",
  "Page": "uiPage",
  "Content & Media": "notebookContentMedia",
  "Document Group & Frame": "notebookDocumentGroupFrame",
  "Date": "notebookDate",
  "Database": "notebookDatabase",
  "Actions": "notebookActions",
  "Other Headings": "notebookOtherHeadings",
  "Inline equation": "notebookInlineEquation",
  "New Doc": "notebookNewDoc",
  "Linked Doc": "notebookLinkedDoc",
  "Image": "fieldImage",
  "Attachment": "notebookAttachment",
  "Equation": "notebookEquation",
  "Today": "todayLabel",
  "Tomorrow": "notebookTomorrow",
  "Yesterday": "notebookYesterday",
  "Now": "notebookNow",
  "Todo": "notebookTodo",
  "Move Up": "notebookMoveUp",
  "Move Down": "notebookMoveDown",
  "Copy": "copyCards",
  "Text": "fieldText",
  "Bulleted List": "notebookBulletedList",
  "Numbered List": "notebookNumberedList",
  "To-do List": "notebookToDoList",
  "Code Block": "notebookCodeBlock",
  "Quote": "notebookQuote",
  "Divider": "notebookDivider",
  "Start typing with plain text.": "notebookStartTypingWithPlainText",
  "Create a bulleted list.": "notebookCreateABulletedList",
  "Create a numbered list.": "notebookCreateANumberedList",
  "Add tasks to a to-do list.": "notebookAddTasksToAToDoList",
  "Code snippet with formatting.": "notebookCodeSnippetWithFormatting",
  "Add a blockquote for emphasis.": "notebookAddABlockquoteForEmphasis",
  "Visually separate content.": "notebookVisuallySeparateContent",
  "Create a equation block.": "notebookCreateAEquationBlock",
  "Start a new document.": "notebookStartANewDocument",
  "Link to another document.": "notebookLinkToAnotherDocument",
  "Insert an image.": "notebookInsertAnImage",
  "Add a bookmark for reference.": "notebookAddABookmarkForReference",
  "Attach a file to document.": "notebookAttachAFileToDocument",
  "Embed a YouTube video.": "notebookEmbedAYouTubeVideo",
  "Link to a GitHub repository.": "notebookLinkToAGitHubRepository",
  "Embed a Figma document.": "notebookEmbedAFigmaDocument",
  "Display items in a table format.": "notebookDisplayItemsInATableFormat",
  "Visualize data in a dashboard.": "notebookVisualizeDataInADashboard",
  "Shift this line up.": "notebookShiftThisLineUp",
  "Shift this line down.": "notebookShiftThisLineDown",
  "Copy this line to clipboard.": "notebookCopyThisLineToClipboard",
  "Create a duplicate of this line.": "notebookCreateADuplicateOfThisLine",
  "Remove this line permanently.": "notebookRemoveThisLinePermanently",
  "Heading 1": "notebookHeading1",
  "Headings in the largest font.": "notebookHeadingsInTheLargestFont",
  "Heading 2": "notebookHeading2",
  "Headings in the 2nd font size.": "notebookHeadingsInThe2ndFontSize",
  "Heading 3": "notebookHeading3",
  "Headings in the 3rd font size.": "notebookHeadingsInThe3rdFontSize",
  "Heading 4": "notebookHeading4",
  "Headings in the 4th font size.": "notebookHeadingsInThe4thFontSize",
  "Heading 5": "notebookHeading5",
  "Headings in the 5th font size.": "notebookHeadingsInThe5thFontSize",
  "Heading 6": "notebookHeading6",
  "Headings in the 6th font size.": "notebookHeadingsInThe6thFontSize",
  "Status": "notebookStatus",
  "Task": "uiTask",
  "TODO": "notebookTODO",
  "In Progress": "notebookInProgress",
  "Done": "notebookDone",
  "More": "notebookMore",
  "Write here…": "notebookWriteHere"
};

const keys = new Set();
for (const file of ['editor.js', 'paper.js']) {
  const source = await readFile(new URL(file, import.meta.url), 'utf8');
  for (const match of source.matchAll(/\bt\('([a-zA-Z0-9]+)'\)/g)) keys.add(match[1]);
}

export const notebookMessages = {};
for (const [lang, catalog] of Object.entries(catalogs)) {
  for (const key of [...keys, ...Object.values(labels)]) {
    if (!catalog[key] || typeof catalog[key] !== 'string') throw Error(lang + ': ' + key);
  }
  notebookMessages[lang] = Object.fromEntries([...keys].map(key => [key, catalog[key]]));
}

const choice = source => {
  const key = labels[source];
  if (!key) throw Error(source);
  return '(location.hash === "#en" ? ' + JSON.stringify(catalogs.en[key]) + ' : ' +
    JSON.stringify(catalogs.pt[key]) + ')';
};
const template = source => '${' + choice(source) + '}';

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
        contents = contents.replace("create('Status',", 'create(' + choice('Status') + ',')
          .replace('Task ${i + 1}', template('Task') + ' ${i + 1}');
        for (const key of ['TODO', 'In Progress', 'Done'])
          contents = contents.replace("value: '" + key + "'", 'value: ' + choice(key));
      }
      contents = contents.replace('Calculate ${ArrowDownSmallIcon()}', template('Calculate') + ' ${ArrowDownSmallIcon()}')
        .replace('${views.length - count} More', '${views.length - count} ' + template('More'))
        .replace(/"Type '\/' (to insert|for command)"/g, choice('Write here…'));
      return { contents, loader: 'js' };
    });
  },
};
