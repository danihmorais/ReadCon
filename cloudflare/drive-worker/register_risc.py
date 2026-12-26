"""Run in Google Cloud Shell after publishing the Worker. Requires no key file."""
import argparse
import base64
import hashlib
import json
import re
import secrets
import subprocess
from urllib.error import HTTPError
from urllib.request import Request, urlopen

ENDPOINT = 'https://readcon-drive.daniel-assis-morais.workers.dev/risc'
API = 'https://risc.googleapis.com/v1beta/stream'
ROOT = 'https://schemas.openid.net/secevent/'
CONFIG = {
    'delivery': {'delivery_method': ROOT + 'risc/delivery-method/push', 'url': ENDPOINT},
    'events_requested': [
        ROOT + 'risc/event-type/' + name for name in
        ('verification', 'account-disabled', 'sessions-revoked', 'account-credential-change-required')
    ] + [ROOT + 'oauth/event-type/' + name for name in ('tokens-revoked', 'token-revoked')],
}


def api(url, token, data=None, allow_missing=False):
    request = Request(url, headers={'Authorization': 'Bearer ' + token,
                                    'Content-Type': 'application/json'},
                      data=None if data is None else json.dumps(data).encode())
    try:
        with urlopen(request, timeout=30) as response:
            return json.loads(response.read() or b'{}')
    except HTTPError as error:
        if allow_missing and error.code == 404:
            return None
        raise SystemExit(f'Erro HTTP {error.code} em {url}. Confira o projeto, as APIs e as permissões.') from None


def register(project, endpoint=ENDPOINT, mode='register'):
    if not re.fullmatch(r"https://[a-zA-Z0-9.-]+/risc", endpoint):
        raise SystemExit("Use a URL HTTPS do Worker com o caminho /risc.")
    config = dict(CONFIG, delivery=dict(CONFIG["delivery"], url=endpoint))
    if not re.fullmatch(r'[a-z][a-z0-9-]{4,28}[a-z0-9]', project):
        raise SystemExit('Informe o ID do projeto Google Cloud.')
    account = f'readcon-risc@{project}.iam.gserviceaccount.com'
    user = subprocess.check_output(['gcloud', 'auth', 'print-access-token'], text=True).strip()
    access = 'readwrite' if mode == 'register' else 'readonly'
    scopes = ['configuration.' + access, 'status.' + access]
    if mode != 'check':
        scopes.append('verify')
    token = api('https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/'
                + account + ':generateAccessToken', user, {
                    'lifetime': '600s',
                    'scope': ['https://www.googleapis.com/auth/risc.' + scope
                              for scope in scopes]
                })['accessToken']
    current = api(API, token, allow_missing=True)
    if current:
        if current.get('delivery', {}).get('url') != endpoint:
            raise SystemExit('Já existe outro receptor. Configuração preservada.')
        if set(current.get('events_requested', [])) - set(CONFIG['events_requested']):
            raise SystemExit('Há eventos adicionais. Configuração preservada.')
    if mode == 'register':
        api(API + ':update', token, config)
        if api(API + '/status', token).get('status') != 'enabled':
            api(API + '/status:update', token, {'status': 'enabled'})
    else:
        if not current:
            raise SystemExit('O projeto ainda não tem um fluxo RISC.')
        if current.get('delivery', {}).get('delivery_method') != config['delivery']['delivery_method']:
            raise SystemExit('Método de entrega diferente do esperado. Configuração preservada.')
        missing = set(config['events_requested']) - set(current.get('events_requested', []))
        if missing:
            raise SystemExit('Eventos ausentes no fluxo RISC — ' + ', '.join(sorted(missing)))
    if api(API + '/status', token).get('status') != 'enabled':
        raise SystemExit('O Google não confirmou a ativação do fluxo.')
    if mode == 'check':
        print(f'Fluxo habilitado em {endpoint} com os seis eventos esperados.')
        return
    state = secrets.token_urlsafe(24)
    api(API + ':verify', token, {'state': state})
    digest = base64.b64encode(hashlib.sha256(state.encode()).digest()).decode()
    print('Fluxo habilitado. Teste solicitado. Confirme a entrega no D1 readcon-drive com a consulta abaixo.')
    print(f"SELECT received FROM risc_receipts WHERE verification='{digest}';")


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('project')
    parser.add_argument('endpoint', nargs='?', default=ENDPOINT)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument('--check', dest='mode', action='store_const', const='check')
    modes.add_argument('--verify', dest='mode', action='store_const', const='verify')
    parser.set_defaults(mode='register')
    args = parser.parse_args()
    register(args.project, args.endpoint, args.mode)
