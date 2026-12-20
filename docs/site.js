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

async function refreshRatings(body) {
  const controller = new AbortController()
  const timeout = setTimeout(() => controller.abort(), 10000)
  try {
    const response = await fetch(endpoint, {
      signal: controller.signal,
      credentials: 'omit',
      referrerPolicy: 'no-referrer',
      ...(body && { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) })
    })
    if (!response.ok) throw new Error(String(response.status))
    const { count, average: score } = await response.json()
    if (!Number.isSafeInteger(count) || count < 0 ||
        (count && (!Number.isFinite(score) || score < 1 || score > 5))) throw new Error()
    average.textContent = count
      ? score.toLocaleString('pt-BR', { minimumFractionDigits: 1 }) + ' de 5 · ' + count.toLocaleString('pt-BR') + (count === 1 ? ' avaliação' : ' avaliações')
      : 'Ainda não há avaliações.'
    if (count) app.aggregateRating = { '@type': 'AggregateRating', ratingValue: score, ratingCount: count }
    else delete app.aggregateRating
    schema.firstChild.data = JSON.stringify(app)
  } finally {
    clearTimeout(timeout)
  }
}

function restoreVote() {
  const saved = JSON.parse(localStorage.getItem(key))
  for (const radio of field.querySelectorAll('input')) radio.checked = Number(radio.value) === saved?.stars
  vote.textContent = saved?.stars ? 'Atualizar nota' : 'Enviar nota'
  vote.disabled = true
  removeVote.hidden = !saved?.token
}

async function saveVote(stars) {
  field.disabled = true
  feedback.textContent = 'Salvando…'
  try {
    let token = JSON.parse(localStorage.getItem(key))?.token
    if (!token) {
      if (!stars) throw new Error()
      token = Array.from(crypto.getRandomValues(new Uint8Array(32)), n => n.toString(16).padStart(2, '0')).join('')
      localStorage.setItem(key, JSON.stringify({ token }))
    }
    await refreshRatings({ token, stars })
    if (stars) localStorage.setItem(key, JSON.stringify({ token, stars }))
    else localStorage.removeItem(key)
    restoreVote()
    feedback.textContent = stars ? 'Nota salva. Obrigado por avaliar!' : 'Nota excluída.'
  } catch (error) {
    feedback.textContent = error.message === '429'
      ? 'Muitos envios. Aguarde um minuto e tente novamente.'
      : 'Não foi possível confirmar. Verifique a conexão e o armazenamento do navegador e tente novamente.'
  } finally {
    field.disabled = false
  }
}

field.addEventListener('change', () => { vote.disabled = false })
vote.addEventListener('click', () => saveVote(Number(field.querySelector(':checked').value)))
removeVote.addEventListener('click', () => saveVote(null))
window.addEventListener('storage', event => {
  if (event.key === key || event.key === null) restoreVote()
})
refreshRatings().catch(() => {
  average.textContent = 'Avaliações indisponíveis no momento.'
}).finally(() => {
  try {
    restoreVote()
    field.disabled = false
  } catch {
    feedback.textContent = 'Permita o armazenamento no navegador para avaliar.'
  }
})
