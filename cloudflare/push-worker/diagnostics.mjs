// Workflow logs are public. Never forward raw FCM messages or installation IDs.
const hints = new Map([
  ['SENDER_ID_MISMATCH', 'A inscrição pertence a outro remetente. Atualize o PWA e renove as notificações.'],
  ['UNREGISTERED', 'A inscrição não está ativa. Reabra o PWA e renove as notificações.'],
  ['SERVICE_DISABLED', 'Confira se a API Firebase Cloud Messaging está ativada no projeto do Worker.'],
  ['IAM_PERMISSION_DENIED', 'Confira a permissão cloudmessaging.messages.create da conta de serviço no projeto.'],
  ['PERMISSION_DENIED', 'Confira a API do FCM, o projeto e as permissões da conta de serviço.'],
  ['INVALID_ARGUMENT', 'Confira o formato da mensagem e a inscrição registrada no FCM.'],
  ['NOT_FOUND', 'Confira o projeto de destino e a inscrição.'],
  ['UNAUTHENTICATED', 'Verifique a credencial do Worker.'],
  ['THIRD_PARTY_AUTH_ERROR', 'Confira as credenciais Web Push do projeto.'],
  ['QUOTA_EXCEEDED', 'Aguarde antes de repetir o teste.'],
  ['RESOURCE_EXHAUSTED', 'Verifique as cotas do projeto.'],
  ['INTERNAL', 'Falha interna do FCM. Tente novamente mais tarde.'],
  ['UNAVAILABLE', 'FCM indisponível. Tente novamente mais tarde.'],
  ['REDIRECT', 'O endpoint do FCM tentou redirecionar a solicitação.']
])

export function diagnostic(status, error) {
  const details = Array.isArray(error?.details) ? error.details : []
  const codes = [...details.map(d => d?.errorCode), ...details.map(d => d?.reason), error?.status]
  const code = status >= 300 && status < 400 ? 'REDIRECT' : codes.find(c => hints.has(c))
  return {status, code:code ?? 'UNKNOWN'}
}

export function describeFailure({status, code}) {
  if (!Number.isInteger(status) || status < 300 || status > 599) return 'Falha na validação do FCM.'
  if (!hints.has(code)) return 'FCM HTTP ' + status + ' sem código reconhecido.'
  return 'FCM HTTP ' + status + ' (' + code + '). ' + hints.get(code)
}
