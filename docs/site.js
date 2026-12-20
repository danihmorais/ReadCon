const controls = document.querySelectorAll('.switch button')
for (const button of controls) {
  button.addEventListener('click', () => {
    for (const item of controls) {
      item.setAttribute('aria-pressed', String(item === button))
      document.getElementById(item.getAttribute('aria-controls')).hidden = item !== button
    }
  })
}

const reveal = document.querySelector('#cards button')
const answer = document.querySelector('#cards p')
answer.id = 'answer'
reveal.setAttribute('aria-controls', answer.id)
reveal.setAttribute('aria-expanded', 'false')
reveal.addEventListener('click', () => {
  answer.hidden = !answer.hidden
  reveal.setAttribute('aria-expanded', String(!answer.hidden))
  reveal.textContent = answer.hidden ? 'Mostrar resposta' : 'Ocultar resposta'
})

const choices = document.querySelectorAll('.options button')
const feedback = document.querySelector('#question [role=status]')
for (const choice of choices) {
  choice.addEventListener('click', () => {
    for (const item of choices) item.setAttribute('aria-pressed', String(item === choice))
    const result = choice === choices[1] ? 'Acertou!' : 'O item está errado.'
    feedback.textContent = result + ' A crase é obrigatória. Compare com “enviou o pedido ao setor”.'
  })
}

const copy = document.getElementById('copy')
const request = document.getElementById('request')
copy.addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(request.textContent)
    copy.nextElementSibling.textContent = 'Pedido copiado.'
  } catch {
    window.getSelection().selectAllChildren(request)
    copy.nextElementSibling.textContent = 'Use a opção Copiar do dispositivo.'
  }
})
