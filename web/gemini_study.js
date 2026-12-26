window.readconStudy = async ({root, node, t, language, materials, initial, back}) => {
  const pt = language === 'pt';
  const button = (label, onclick, primary = false) =>
    node('button', label, {type:'button', onclick, className:primary ? 'primary' : ''});
  const main = node('main', [], {className:'studio'});
  const result = node('div');
  const status = node('p', '', {role:'status'});
  const source = node('select', [node('option', t('Colar texto ou abrir arquivo','Paste text or open file'), {value:''})]);
  materials.forEach((item, i) => source.add(new Option(item.name, String(i))));
  const text = node('textarea', null, {
    rows:5, maxLength:1000000,
    placeholder:t('Cole aqui o conteúdo que quer estudar…','Paste your study material here…'),
  });
  const upload = node('input', null, {type:'file', multiple:true, accept:'.txt,.md,.csv,audio/*,image/*'});
  let files = [], urls = [], generation = 0, sourceVersion = 0, speaking = false;
  function stop() {
    if (speaking) window.speechSynthesis?.cancel();
    speaking = false;
    result.querySelector('audio')?.pause();
    urls.forEach(url => URL.revokeObjectURL(url));
    urls = [];
  }
  function clear() {
    generation++;
    stop();
    result.replaceChildren();
    status.textContent = '';
  }
  function url(file) {
    const value = URL.createObjectURL(file);
    urls.push(value);
    return value;
  }
  window.addEventListener('pagehide', stop, {once:true});
  const onVisibility = () => { if (document.hidden && speaking) clear(); };
  document.addEventListener('visibilitychange', onVisibility);
  const lines = () => text.value.split(/\n+|(?<=[.!?])\s+/u)
    .map(s => s.replace(/^\s*#+\s*/, '').trim()).filter(Boolean);
  const words = s => s.match(/[\p{L}]{4,}|\d+(?:[,.]\d+)?%?/gu) || [];
  const key = s => s.toLocaleLowerCase(language);
  const skip = new Set('para pelo pela pelos pelas como mais entre esse essa será sobre seus suas quando qual esta este pode também uma porque todos todas caso deve ainda onde that this from with which their have'.split(' '));
  const terms = s => words(s).filter(word => !skip.has(key(word)));
  function focus() {
    result.tabIndex = -1;
    result.focus({preventScroll:true});
    result.scrollIntoView({block:'nearest'});
  }
  function activities() {
    const parts = lines();
    if (parts.length) return parts;
    status.textContent = t('Escolha um material do ReadCon ou cole um trecho de estudo.','Select material or paste some study text.');
    text.focus();
    return [];
  }
  function questions() {
    clear();
    const parts = activities();
    if (!parts.length) return;
    const pool = [...new Map(terms(parts.slice(0, 60).join(' ').slice(0, 12000)).map(word => [key(word), word])).values()];
    const quiz = [];
    for (const sentence of parts) {
      const tokens = terms(sentence);
      if (tokens.length < 2 || sentence.length < 14) continue;
      const answer = tokens.sort((a,b) => b.length - a.length)[0];
      const normalized = key(sentence);
      const distractors = pool.filter(w => key(w) !== key(answer) && !normalized.includes(key(w)));
      const choices = [answer];
      while (distractors.length && choices.length < 4) choices.push(distractors.splice(Math.floor(Math.random() * distractors.length), 1)[0]);
      for (let i = choices.length - 1; i > 0; i--) {
        const j = Math.floor(Math.random() * (i+1));
        [choices[i], choices[j]] = [choices[j], choices[i]];
      }
      quiz.push({sentence, answer, choices});
      if (quiz.length === 20) break;
    }
    if (!quiz.length) {
      status.textContent = t('Inclua pelo menos uma frase completa para gerar uma questão.','Include a full sentence to make a question.');
      return;
    }
    let score = 0, index = 0;
    function show() {
      const card = node('article');
      result.replaceChildren(card);
      if (index === quiz.length) {
        card.append(node('h2', t('Acertos','Correct') + ' · ' + score + '/' + quiz.length),
          button(t('Tentar de novo','Try again'),questions));
        return;
      }
      const {sentence, answer, choices} = quiz[index];
      card.append(node('small', t('Complete o trecho','Complete the sentence') + ' · ' + (index + 1) + '/' + quiz.length),
        node('h2', sentence.replace(/[\p{L}]+|\d+(?:[,.]\d+)?%?/gu, word => key(word) === key(answer) ? '_____' : word)));
      function check(value) {
        const correct = key(value.trim()) === key(answer);
        if (correct) score++;
        for (const control of card.querySelectorAll('button,input')) {
          control.disabled = true;
          if (control.textContent === answer) control.dataset.correct = 'true';
          else if (control.textContent === value) control.dataset.correct = 'false';
        }
        card.append(node('strong', correct ? t('Resposta correta!','Correct!') : t('Resposta correta: ','Correct answer: ') + answer, {role:'status'}),
          node('p',sentence), button(index + 1 === quiz.length ? t('Ver resultado','See score') : t('Próxima','Next'), () => { index++; show(); focus(); }, true));
      }
      if (choices.length > 1) {
        for (const word of choices) card.append(button(word, () => check(word)));
      } else {
        const field = node('input',null,{placeholder:t('Sua resposta','Your answer')});
        card.append(field,button(t('Conferir','Check'),() => check(field.value)));
      }
    }
    show();
    focus();
  }
  function map() {
    clear();
    const parts = activities();
    if (!parts.length) return;
    const tree = node('div',[],{className:'branches'});
    const counts = new Map();
    for (const sentence of parts) {
      for (const w of new Set(terms(sentence).map(key))) counts.set(w, (counts.get(w) || 0) + 1);
    }
    const branches = new Map();
    for (const sentence of parts) {
      const subject = terms(sentence).sort((a,b) => counts.get(key(b)) - counts.get(key(a)))[0] || t('Outros','Other');
      const group = key(subject);
      if (!branches.has(group)) branches.set(group, {subject, sentences:[]});
      branches.get(group).sentences.push(sentence);
    }
    for (const {subject,sentences} of branches.values()) {
      const branch = node('details',[node('summary',subject + ' · ' + sentences.length)], {open:tree.childElementCount < 3});
      function populate() {
        if (!branch.open || branch.children.length > 1) return;
        for (const sentence of sentences) branch.append(node('p',sentence));
      }
      branch.ontoggle = populate;
      populate();
      tree.append(branch);
    }
    result.append(node('h2', materials[source.value]?.name || t('Mapa mental','Mind map')),tree);
    focus();
  }
  function listen() {
    clear();
    const audio = files.find(f => f.type.startsWith('audio/'));
    if (audio) {
      const player = node('audio',null,{src:url(audio), controls:true});
      player.onerror = () => { status.textContent = t('Formato de áudio incompatível.','Unsupported audio format.'); };
      result.append(node('h2',audio.name),player);
      focus();
      return;
    }
    const queue = activities().flatMap(line => line.match(/.{1,135}(?:\s+|$)|.{1,135}/gu) || []);
    if (!queue.length) return;
    if (!window.speechSynthesis) {
      status.textContent = t('Voz indisponível. Abra um áudio do aparelho.','Voice unavailable. Open an audio file.');
      return;
    }
    let i = 0;
    const session = generation;
    const excerpt = node('p');
    const play = button(t('Pausar','Pause'), () => {
      if (speechSynthesis.paused) {
        speechSynthesis.resume();
        play.textContent = t('Pausar','Pause');
      } else {
        speechSynthesis.pause();
        play.textContent = t('Continuar','Resume');
      }
    });
    function next() {
      if (generation !== session || !speaking) return;
      if (i === queue.length) {
        speaking = false;
        result.replaceChildren(button(t('Ouvir novamente','Listen again'), listen));
        return;
      }
      excerpt.textContent = queue[i++];
      const voice = new SpeechSynthesisUtterance(excerpt.textContent);
      voice.lang = pt ? 'pt-BR' : 'en-US';
      voice.onend = next;
      voice.onerror = () => {
        if (generation !== session || !speaking) return;
        clear();
        status.textContent = t('Não foi possível reproduzir a voz.','Unable to play voice.');
      };
      speechSynthesis.speak(voice);
    }
    speaking = true;
    result.append(node('nav',[play,button(t('Parar','Stop'),clear)]),excerpt);
    next();
    focus();
  }
  function comics() {
    clear();
    const pages = files.filter(file => file.type.startsWith('image/')).sort((a,b) => a.name.localeCompare(b.name, language, {numeric:true}));
    if (pages.length) {
      let page = 0;
      function draw() {
        stop();
        const prev = button(t('Anterior','Previous'),() => {page--; draw();});
        const next = button(t('Próxima','Next'),() => {page++; draw();});
        prev.disabled = !page;
        next.disabled = page === pages.length-1;
        result.replaceChildren(node('nav',[prev,node('strong',(page+1)+' / '+pages.length),next]),
          node('img', null, {src:url(pages[page]), alt:pages[page].name}));
      }
      draw();
    } else {
      const parts = activities();
      if (!parts.length) return;
      const strip = node('div',[],{className:'comics'});
      let index = 0;
      const more = button(t('Ler mais','Read more'), show);
      function show() {
        for (const sentence of parts.slice(index,index+8)) {
          strip.append(node('figure',[
            node('blockquote',sentence),
            node('figcaption',[node('span',null,{className:'face'}), index % 2 ? 'Caio' : 'Lia']),
          ]));
          index++;
        }
        more.hidden = index >= parts.length;
      }
      show();
      result.append(strip,more);
    }
    focus();
  }
  async function load(item) {
    clear();
    const token = ++sourceVersion;
    files = item ? item.file ? [item.file] : [] : [...upload.files];
    text.value = item?.text || '';
    const file = files[0];
    if (!file) return;
    if (file.type.startsWith('audio/')) return listen();
    if (file.type.startsWith('image/')) return comics();
    if (files.some(f => !/\.(txt|md|csv)$/i.test(f.name)) || files.reduce((sum,f) => sum + f.size, 0) > 1000000) {
      status.textContent = t('Use um texto de até 1 MB, áudio ou imagens. Para PDFs, escolha os realces do leitor.','Use up to 1 MB of text, audio or images. For PDFs choose reader highlights.');
      return;
    }
    try {
      const value = (await Promise.all(files.map(f => f.text()))).join('\n');
      if (token === sourceVersion) {
        clear();
        text.value = value;
      }
    } catch {
      if (token === sourceVersion) status.textContent = t('Falha ao abrir o arquivo.','Could not open file.');
    }
  }
  source.onchange = () => { upload.value = ''; load(materials[source.value]); };
  upload.onchange = () => { source.value = ''; load(); };
  text.oninput = () => { sourceVersion++; source.value = ''; clear(); files = []; upload.value = ''; };
  main.append(node('header', [node('h1',t('Estudar no ReadCon','Study in ReadCon')),
    button(t('Voltar ao Notebook','Back to Notebook'), () => {
      sourceVersion++;
      clear();
      window.removeEventListener('pagehide', stop);
      document.removeEventListener('visibilitychange', onVisibility);
      back();
    })]),
    node('p', t('Use anotações e realces, cole um texto ou abra arquivos. As atividades são feitas neste aparelho.','Use notes and highlights, paste text or open files. Activities run on this device.')),
    node('label',[t('Meu material','My material'),source]),
    node('label',[t('Texto, áudio ou imagens dos quadrinhos','Text, audio or comic images'),upload]),
    text, node('nav',[
      button(t('Resolver questões','Practice questions'),questions,true),
      button(t('Mapa mental','Mind map'),map),
      button(t('Ouvir áudio','Listen'),listen),
      button(t('Quadrinhos','Comics'),comics),
    ]),status,result);
  root.replaceChildren(main);
  if (initial) {
    source.value = String(materials.indexOf(initial));
    await load(initial);
  }
};
