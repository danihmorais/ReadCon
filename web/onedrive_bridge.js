(() => {
  const requiredScopes = ["Files.ReadWrite.AppFolder"];
  let clientPromise;
  let forceRefresh = false;
  const bridge = createDriveBridge(true);
  window.readConOneDriveAcquireToken = bridge.acquire;
  window.readConForgetOneDriveToken = token => {
    forceRefresh = true;
    return bridge.forget(token);
  };
  window.readConDisconnectOneDrive = async clientId => {
    await bridge.disconnect(clientId);
    if (!window.msal && window.readConAssets) {
      await window.readConAssets.microsoft().catch(() => {});
    }
    if (window.msal?.PublicClientApplication) {
      const client = await initializeClient(clientId);
      await client.clearCache();
    }
  };

  function initializeClient(clientId) {
    if (!clientId || !clientId.trim()) {
      throw new Error("MICROSOFT_OAUTH_WEB_CLIENT_ID is not configured.");
    }
    if (!window.msal || !window.msal.PublicClientApplication) {
      throw new Error("Microsoft Authentication Library did not load.");
    }
    if (!clientPromise) {
      const redirectUri = new URL(".", document.baseURI || window.location.href).href.split("#")[0];
      const client = new window.msal.PublicClientApplication({
        auth: {
          clientId: clientId.trim(),
          authority: "https://login.microsoftonline.com/common",
          redirectUri,
        },
        cache: {
          cacheLocation: "sessionStorage",
        },
      });
      clientPromise = client.initialize().then(async () => {
        await client.handleRedirectPromise();
        return client;
      });
    }
    return clientPromise;
  }

  window.readConMsalToken = async (clientId, interactiveAuth) => {
    if (!window.msal) await window.readConAssets.microsoft();
    const client = await initializeClient(clientId);
    const accounts = client.getAllAccounts();
    let account = client.getActiveAccount() ?? (accounts.length === 1 ? accounts[0] : null);

    if (!account) {
      if (!interactiveAuth) {
        throw new Error("READCON_ONEDRIVE_LOGIN_REQUIRED");
      }
      const login = await client.loginPopup({
        scopes: requiredScopes,
        prompt: "select_account",
      });
      account = login.account;
      client.setActiveAccount(account);
      if (login.accessToken) return login.accessToken;
    }

    try {
      const result = await client.acquireTokenSilent({
        account,
        forceRefresh,
        scopes: requiredScopes,
      });
      forceRefresh = false;
      return result.accessToken;
    } catch (error) {
      if (!(error instanceof window.msal.InteractionRequiredAuthError)) throw error;
      if (!interactiveAuth) {
        throw new Error("READCON_ONEDRIVE_AUTH_REQUIRED");
      }
      const result = await client.acquireTokenPopup({
        account,
        scopes: requiredScopes,
      });
      return result.accessToken;
    }
  };
})();