const lines = document.querySelector('.pages g')
for (let i = 0; i < 40; i++) {
  const path = document.createElementNS('http://www.w3.org/2000/svg', 'path')
  path.setAttribute('d', `M-10 ${410 + i * 6} C340 ${820 - i * 6} 550 ${440 + i * 8} 865 ${485 + i * 4} S1250 ${375 + i * 7} 1450 ${70 + i * 10}`)
  lines.append(path)
}

const hero = document.querySelector('.hero')
const art = document.querySelector('.art')
const motion = matchMedia('(prefers-reduced-motion: no-preference) and (hover: hover)')
hero.addEventListener('pointermove', event => {
  if (!motion.matches || event.pointerType !== 'mouse') return
  const box = hero.getBoundingClientRect()
  art.style.setProperty('--x', (0.5 - (event.clientY - box.top) / box.height) * 14 + 'deg')
  art.style.setProperty('--y', ((event.clientX - box.left) / box.width - 0.5) * 18 + 'deg')
})
hero.addEventListener('pointerleave', () => {
  art.style.removeProperty('--x')
  art.style.removeProperty('--y')
})

const endpoint = 'https://readcon-drive.daniel-assis-morais.workers.dev/ratings'
const schema = document.querySelector('script[type="application/ld+json"]')
const app = JSON.parse(schema.textContent)
const average = document.querySelector('#average')
const feedback = document.querySelector('#feedback')
const field = document.querySelector('.rating fieldset')
const vote = document.querySelector('#vote')
const removeVote = document.querySelector('#remove')
const key = 'readcon.rating.v1'

const retry = document.querySelector('#retry')
const radios = [...field.querySelectorAll('input')]
let reading
let saving = false

function renderRating(count, score) {
  if (count) {
    app.aggregateRating = { '@type': 'AggregateRating', ratingValue: score, ratingCount: count }
    average.textContent = score.toLocaleString('pt-BR', { minimumFractionDigits: 1 }) + ' de 5 · ' +
      count.toLocaleString('pt-BR') + (count === 1 ? ' avaliação' : ' avaliações')
  } else {
    delete app.aggregateRating
    average.textContent = count === 0 ? 'Ainda não há avaliações.' : 'Avaliações indisponíveis no momento.'
  }
  retry.hidden = count !== null
  schema.firstChild.data = JSON.stringify(app)
}

async function requestRatings(controller, body) {
  const timeout = setTimeout(() => controller.abort(), 10000)
  try {
    const response = await fetch(endpoint, {
      signal: controller.signal,
      credentials: 'omit',
      referrerPolicy: 'no-referrer',
      ...(body ? { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) } : { priority: 'low' })
    })
    if (!response.ok) throw new Error(String(response.status))
    const { count, average: score } = await response.json()
    if (!Number.isSafeInteger(count) || count < 0 ||
        (count === 0 ? score !== null : !Number.isFinite(score) || score < 1 || score > 5)) throw new Error()
    if (!controller.signal.aborted) renderRating(count, score)
  } finally {
    clearTimeout(timeout)
  }
}

async function loadRatings() {
  if (saving || window.self !== window.top) return
  reading?.abort()
  const controller = new AbortController()
  reading = controller
  retry.disabled = true
  try {
    await requestRatings(controller)
  } catch {
    if (reading === controller) renderRating(null)
  } finally {
    if (reading === controller) {
      reading = null
      retry.disabled = false
    }
  }
}

function storedVote() {
  const raw = localStorage.getItem(key)
  if (!raw) return null
  try {
    const saved = JSON.parse(raw)
    if (typeof saved?.token === 'string' && /^[a-f0-9]{64}$/.test(saved.token)) return saved
  } catch {}
  return null
}

function highlight(stars) {
  for (const radio of radios) radio.parentElement.classList.toggle('selected', Number(radio.value) <= stars)
}

function restoreVote() {
  try {
    const saved = storedVote()
    for (const radio of radios) radio.checked = Number(radio.value) === saved?.stars
    highlight(saved?.stars)
    vote.textContent = saved?.stars ? 'Atualizar nota' : 'Enviar nota'
    vote.disabled = true
    removeVote.hidden = !saved?.stars
    field.disabled = false
  } catch {
    field.disabled = true
    feedback.textContent = 'Permita o armazenamento no navegador para avaliar.'
  }
}

async function saveVote(stars) {
  if (saving) return
  saving = true
  reading?.abort()
  reading = null
  retry.disabled = true
  field.disabled = true
  feedback.textContent = 'Salvando…'
  try {
    let token = storedVote()?.token
    if (!token) {
      if (!stars) throw new Error()
      token = Array.from(crypto.getRandomValues(new Uint8Array(32)), n => n.toString(16).padStart(2, '0')).join('')
      localStorage.setItem(key, JSON.stringify({ token }))
    }
    await requestRatings(new AbortController(), { token, stars })
    if (stars) localStorage.setItem(key, JSON.stringify({ token, stars }))
    else localStorage.removeItem(key)
    restoreVote()
    feedback.textContent = stars ? 'Nota salva. Obrigado por avaliar!' : 'Nota excluída.'
    radios.find(radio => radio.checked)?.focus({ preventScroll: true })
    if (!stars) radios[0].focus({ preventScroll: true })
  } catch (error) {
    field.disabled = false
    feedback.textContent = error.message === '429'
      ? 'Muitos envios. Aguarde um minuto e tente novamente.'
      : 'Não foi possível confirmar. Verifique a conexão e o armazenamento do navegador e tente novamente.'
  } finally {
    retry.disabled = false
    saving = false
  }
}

field.addEventListener('change', event => {
  highlight(Number(event.target.value))
  feedback.textContent = ''
  vote.disabled = false
})
vote.addEventListener('click', () => saveVote(Number(field.querySelector(':checked').value)))
removeVote.addEventListener('click', () => saveVote(null))
retry.addEventListener('click', loadRatings)
window.addEventListener('storage', event => {
  if (!saving && (event.key === key || event.key === null)) {
    restoreVote()
    loadRatings()
  }
})
window.addEventListener('pageshow', event => {
  if (event.persisted) {
    restoreVote()
    loadRatings()
  }
})
restoreVote()
if (document.readyState === 'complete') loadRatings()
else window.addEventListener('load', loadRatings, { once: true })
