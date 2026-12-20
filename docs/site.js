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
