window.startGemini = ({language, account, dark}, service) => {
  document.documentElement.lang = language;
  document.documentElement.classList.toggle('dark', dark);
  const t = (pt, en) => language === 'pt' ? pt : en;
  const root = document.querySelector('#app');
  const alert = document.querySelector('[role=alert]');
  let notebook, filter = '', search = '', items = [], poll;
  const errors = {
    config: t('Login Google indisponível. Confira a configuração e a conexão.', 'Check Google login configuration and connectivity.'),
    permission: t('Autorize o acesso ao Notebook.', 'Please grant Notebook access.'),
    popup_failed_to_open: t('Permita pop-ups e tente novamente.', 'Allow pop-ups and retry.'),
    popup_closed: t('Login cancelado.', 'Sign-in cancelled.'),
    account: t('Conta diferente da vinculada. Use Trocar conta.', 'Account mismatch. Use Switch account.'),
    save: t('Não foi possível salvar o vínculo.', 'Could not save account link.'),
    400: t('Confira o conteúdo, o formato e os limites da fonte.', 'Check source content, format and limits.'),
    401: t('Sessão expirada. Conecte novamente.', 'Session expired. Reconnect.'),
    403: t('Acesso negado. Verifique a API, as permissões e se a conta é pessoal.', 'Check API enablement, permissions and personal account eligibility.'),
    404: t('Item indisponível. No primeiro uso, entre no site do Gemini Notebook.', 'Item unavailable. Sign in on the Gemini Notebook site before first use.'),
    429: t('Limite atingido. Tente mais tarde.', 'Rate limit reached. Try later.'),
    size: t('O limite é 200 MiB por arquivo ou 1 MB por texto.', 'Limit of 200 MiB per file or 1 MB per text.'),
  };
  function node(tag, value, props = {}) {
    const el = Object.assign(document.createElement(tag), props);
    if (Array.isArray(value)) el.append(...value);
    else if (value != null) el.textContent = value;
    return el;
  }
  async function run(task) {
    if (root.inert) return;
    root.inert = true;
    root.setAttribute('aria-busy', 'true');
    alert.textContent = '';
    try {
      await task();
    } catch (e) {
      if (e.message === '401') {
        const form = root.querySelector('form');
        if (!form) render();
        else if (!form.querySelector('[data-reconnect]')) {
          const reconnect = button(t('Reconectar', 'Reconnect'), async () => {
            await service.login(false);
            reconnect.remove();
          });
          reconnect.dataset.reconnect = 'true';
          form.prepend(reconnect);
        }
      }
      alert.textContent = errors[e.message] || t('Não foi possível concluir. Verifique sua conexão e tente novamente.', 'Unable to finish. Check your connection and retry.');
      window.scrollTo(0, 0);
    } finally {
      root.inert = false;
      root.removeAttribute('aria-busy');
    }
  }
  const button = (label, action, primary = false) => node('button', label, {
    type: 'button', className: primary ? 'primary' : '', onclick: () => run(action),
  });
  const open = () => {
    const url = new URL('https://notebook.google.com/');
    if (notebook) url.pathname = '/notebook/' + notebook.name.split('/')[1];
    if (service.email()) url.searchParams.set('authuser', service.email());
    return node('a', t('Abrir no Google ↗', 'Open in Google ↗'), {href: url.href, target: '_blank', rel: 'noopener noreferrer'});
  };
  const localSources = new Map();
  function studyButton(source) {
    const label = source ? t('Estudar esta fonte','Study this source') : t('Estudar no ReadCon','Study in ReadCon');
    return button(label, async () => {
      clearTimeout(poll);
      const materials = await service.materials?.() || [];
      for (const item of [...items].reverse()) {
        if (localSources.has(item.name)) materials.unshift(localSources.get(item.name));
      }
      window.readconStudy({root, node, t, language, materials, initial: localSources.get(source?.name), back: render});
    }, !source);
  }
  const title = item => item.displayName || item.originalUrl || t('Sem título', 'Untitled');
  const date = item => item.createTime ? new Date(item.createTime).toLocaleDateString(language) : '';
  const path = () => notebook ? notebook.name + '/sources' : 'notebooks';
  async function load(target = notebook, owner = filter) {
    const kind = target ? 'sources' : 'notebooks';
    const base = target ? target.name + '/sources' : kind;
    const params = new URLSearchParams({pageSize: 100});
    if (!target && owner) params.set('filter', 'notebook.is_owner = ' + owner);
    const rows = [];
    for (;;) {
      const page = await service.api(base + '?' + params);
      rows.push(...(page[kind] || []));
      if (!page.nextPageToken) break;
      params.set('pageToken', page.nextPageToken);
    }
    if (target !== notebook || owner !== filter) search = '';
    notebook = target;
    filter = owner;
    items = rows;
    render();
  }
  function edit(rename = false) {
    const form = node('form');
    const name = node('input', null, {required: true, maxLength: 500, value: rename ? notebook.displayName : '', pattern: '.*\\S.*'});
    form.append(node('label', [t('Nome do notebook', 'Notebook name'), name]));
    finish(form, async () => {
      const saved = await service.api(rename ? notebook.name + '?updateMask=displayName' : 'notebooks',
        rename ? 'PATCH' : 'POST', {displayName: name.value.trim()});
      if (!rename) items = [];
      notebook = saved;
      search = '';
      render();
    });
    requestAnimationFrame(() => name.focus());
  }
  function finish(form, action) {
    form.append(node('nav', [node('button', t('Salvar', 'Save'), {className:'primary'}),
      button(t('Cancelar', 'Cancel'), render)]));
    form.onsubmit = e => { e.preventDefault(); run(action); };
    clearTimeout(poll);
    root.querySelector('main').replaceChildren(form);
  }
  function sourceForm() {
    const email = service.email();
    if (!email) throw Error('401');
    const type = node('select', [
      node('option', 'Web / YouTube', {value:'url'}),
      node('option', t('Texto', 'Text'), {value:'plain'}),
      node('option', 'Markdown', {value:'markdown'}),
      node('option', t('Arquivo', 'File'), {value:'file'}),
    ]);
    const name = node('input', null, {maxLength:500});
    const input = node('div');
    const fields = new Map();
    let field;
    type.onchange = () => {
      const key = ['plain', 'markdown'].includes(type.value) ? 'text' : type.value;
      field = fields.get(key) ?? (type.value === 'url' ? node('input', null, {type:'url', pattern:'https://.+', placeholder:'https://…'})
        : type.value === 'file' ? node('input', null, {type:'file'})
        : node('textarea', null, {rows:7}));
      fields.set(key, field);
      field.required = true;
      field.setAttribute('aria-label', t('Conteúdo', 'Content'));
      input.replaceChildren(field);
    };
    type.onchange();
    const form = node('form', [
      node('label', [t('Tipo de fonte', 'Source type'), type]),
      node('label', [t('Título opcional', 'Optional title'), name]), input,
      node('small', t('A fonte será enviada ao Gemini Notebook de ', 'Source will be sent to Gemini Notebook for ') + email),
    ]);
    finish(form, async () => {
      const data = {};
      if (name.value.trim()) data.displayName = name.value.trim();
      let saved;
      if (type.value === 'file') {
        const file = field.files[0];
        if (file.size > 200 * 1024 * 1024) throw Error('size');
        data.displayName ||= file.name;
        const boundary = 'readcon_' + crypto.randomUUID();
        const mime = file.type || ({epub:'application/epub+zip', md:'text/markdown', pdf:'application/pdf',
          txt:'text/plain', csv:'text/csv'})[file.name.split('.').pop().toLowerCase()] || 'application/octet-stream';
        const body = new Blob([
          '--' + boundary + '\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n',
          JSON.stringify({source:data}), '\r\n--' + boundary + '\r\nContent-Type: ' + mime + '\r\n\r\n',
          file, '\r\n--' + boundary + '--\r\n',
        ], {type:'multipart/related; boundary=' + boundary});
        saved = await service.api(path() + ':upload?uploadType=multipart', 'POST', body);
      } else {
        if (type.value === 'url') data.webContent = {url:field.value.trim()};
        else {
          if (new Blob([field.value]).size > 1000000) throw Error('size');
          data.textContent = {content:field.value};
          data.mimeType = 'text/' + type.value;
        }
        saved = await service.api(path(), 'POST', data);
      }
      search = '';
      const item = saved.source ?? saved;
      if (data.textContent) localSources.set(item.name, {name:title(item), text:data.textContent.content});
      if (type.value === 'file') localSources.set(item.name, {name:title(item), file:field.files[0]});
      items.unshift(item);
      render();
    });
  }
  function render() {
    clearTimeout(poll);
    root.replaceChildren();
    const login = button(account ? t('Reconectar', 'Reconnect') : t('Conectar conta Google', 'Connect Google account'), async () => {
      await service.login(false);
      if (service.email()) { render(); await load(null); }
    }, true);
    const controls = node('nav');
    if (account) controls.append(
      button(t('Trocar conta', 'Switch account'), async () => {
        await service.login(true);
        localSources.clear();
        if (service.email()) { render(); await load(null); }
      }),
      button(t('Desvincular', 'Unlink'), service.unlink),
    );
    if (!service.email()) {
      notebook = null;
      items = [];
      root.append(node('section', [
        node('h1', 'Notebook'),
        node('p', t('Resolva questões, explore mapas mentais, ouça áudios e leia quadrinhos com seus materiais.', 'Practice questions, explore mind maps, listen and read comics using your materials.')),
        studyButton(),
        node('h2', 'Gemini Notebook'),
        node('p', t('Use uma conta Google pessoal. Ela pode ser diferente da conta que sincroniza o ReadCon.', 'Use a personal Google account. It may differ from your ReadCon sync account.')),
        node('p', t('O ReadCon sincroniza o identificador da conta. Autorize o acesso em cada aparelho.', 'ReadCon syncs the account ID. Authorize access on each device.')),
        login, controls, open(),
      ]));
      return;
    }
    root.append(node('header', [node('h1', 'Gemini Notebook'), node('details', [node('summary', service.email()), controls])]));
    const main = node('main');
    root.append(main, node('footer', [open(), node('small', t('Chat, Estúdio, compartilhamento e exclusão ficam no Google.', 'Chat, Studio, sharing and deletion are available on Google.'))]));
    const nav = node('nav');
    if (notebook) {
      nav.append(button(t('← Voltar', '← Back'), () => load(null)), button(t('Renomear', 'Rename'), () => edit(true)));
      main.append(node('h2', title(notebook)));
    } else {
      const select = node('select', [
        node('option', t('Todos os notebooks', 'All notebooks'), {value:''}),
        node('option', t('Meus notebooks', 'My notebooks'), {value:'true'}),
        node('option', t('Compartilhados comigo', 'Shared with me'), {value:'false'}),
      ]);
      select.value = filter;
      select.setAttribute('aria-label', t('Propriedade', 'Ownership'));
      select.onchange = () => run(async () => {
        const next = select.value;
        select.value = filter;
        await load(null, next);
      });
      main.append(select);
    }
    nav.append(studyButton(), button(t('Atualizar', 'Refresh'), () => load()), notebook
      ? button(t('Adicionar fonte', 'Add source'), sourceForm, true)
      : button(t('Novo notebook', 'New notebook'), () => edit(), true));
    const grid = node('div', [], {className:'grid'});
    const query = node('input', null, {type:'search', placeholder: notebook ? t('Buscar fontes', 'Search sources') : t('Buscar notebooks', 'Search notebooks'), value:search});
    main.append(nav, query, grid);
    const status = {ACTIVE:t('Pronta','Ready'), PROCESSING:t('Processando','Processing'), FAILED:t('Falhou','Failed'), DELETING:t('Excluindo','Deleting')};
    function draw() {
      grid.replaceChildren();
      for (const item of items) {
        if (!title(item).toLowerCase().includes(search.toLowerCase())) continue;
        const card = node('article');
        if (notebook) {
          card.append(node('strong', title(item)), node('small', [status[item.state],item.mimeType,date(item)].filter(Boolean).join(' · ')));
          if (localSources.has(item.name)) card.append(studyButton(item));
          if (item.error?.message) card.append(node('p', item.error.message));
          if (/^https:\/\//i.test(item.originalUrl)) card.append(node('a', t('Ver original ↗','View original ↗'), {href:item.originalUrl, target:'_blank', rel:'noopener noreferrer'}));
        } else {
          card.append(button(title(item), async () => load(await service.api(item.name))), node('small',date(item)));
        }
        grid.append(card);
      }
      if (!grid.childElementCount) grid.append(node('p', search ? t('Nenhum resultado.', 'No results.') : notebook ? t('Adicione a primeira fonte.', 'Add your first source.') : t('Nenhum notebook aqui.', 'No notebooks here.')));
    }
    query.oninput = () => { search = query.value; draw(); };
    draw();
    const pending = items.filter(item => item.state === 'PROCESSING');
    function check() {
      if (!pending.length || !grid.isConnected) return;
      poll = setTimeout(async () => {
        if (!grid.isConnected) return;
        if (root.inert) return check();
        const next = pending.shift();
        try {
          const updated = await service.api(next.name);
          if (!grid.isConnected) return;
          Object.assign(next, updated);
          if (next.state === 'PROCESSING') pending.push(next);
          draw();
        } catch (error) {
          if (!grid.isConnected) return;
          if (error.message === '401') {
            if (!root.inert) render();
            alert.textContent = errors[401];
            return;
          }
          alert.textContent = t('Use Atualizar para consultar a fonte.', 'Refresh to check the source.');
          if (error.message === '429') return;
        }
        check();
      }, 4000);
    }
    if (notebook) check();
  }
  render();
  if (service.email()) run(() => load(null));
};
