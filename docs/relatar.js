const form = document.querySelector('#report')
const description = form.elements.description
const attachment = form.elements.attachment
const clearImage = document.querySelector('#clear-image')
const submit = form.querySelector('[type=submit]')
const statusText = form.querySelector('[role=status]')

submit.disabled = false
attachment.addEventListener('change', () => {
  clearImage.hidden = !attachment.files.length
})

clearImage.addEventListener('click', () => {
  attachment.value = ''
  clearImage.hidden = true
  attachment.focus()
})

form.addEventListener('input', () => {
  statusText.textContent = ''
})

form.addEventListener('submit', async event => {
  event.preventDefault()
  if (submit.disabled) return
  const text = description.value.trim()
  if (text.length < 10 || text.length > 4000) {
    statusText.textContent = 'Escreva de 10 a 4.000 caracteres na descrição.'
    description.focus()
    return
  }
  const image = attachment.files[0]
  if (image && (!image.size || image.size > 7 * 1024 * 1024 || !['image/png', 'image/jpeg', 'image/webp'].includes(image.type))) {
    statusText.textContent = 'Escolha uma imagem PNG, JPEG ou WebP de até 7 MB.'
    attachment.focus()
    return
  }

  const body = new FormData(form)
  body.set('description', text)
  body.set('platform', 'Site')
  body.set('appVersion', 'Site')
  body.set('website', '')
  if (!image) body.delete('attachment')
  for (const control of form.elements) control.disabled = true
  statusText.textContent = 'Enviando…'
  const controller = new AbortController()
  const timer = setTimeout(() => controller.abort(), 30000)
  try {
    const response = await fetch(form.action, { method: 'POST', body, signal: controller.signal })
    const result = response.ok ? await response.json() : null
    if (response.status === 429) {
      statusText.textContent = 'Muitos envios. Aguarde um minuto e tente novamente.'
    } else if ([413, 415].includes(response.status)) {
      statusText.textContent = 'Imagem recusada. Troque a captura de tela ou remova o anexo.'
    } else if (result?.success === true && result.attachmentFailed) {
      statusText.textContent = 'Relato enviado, mas a captura não foi anexada. Os dados foram mantidos. Enviar novamente criará outro relato.'
    } else if (result?.success === true) {
      form.reset()
      clearImage.hidden = true
      statusText.textContent = 'Relato enviado. Obrigado por ajudar a melhorar o ReadCon!'
    } else {
      statusText.textContent = 'Não foi possível enviar. Tente novamente mais tarde.'
    }
  } catch {
    statusText.textContent = 'Não foi possível confirmar o envio. Verifique sua conexão.'
  } finally {
    clearTimeout(timer)
    for (const control of form.elements) control.disabled = false
  }
})
