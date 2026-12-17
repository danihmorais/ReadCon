(() => {
  const requiredScopes = ["Files.ReadWrite"];
  let clientPromise;

  function initializeClient(clientId) {
    if (!clientId || !clientId.trim()) {
      throw new Error("MICROSOFT_OAUTH_WEB_CLIENT_ID is not configured.");
    }
    if (!window.msal || !window.msal.PublicClientApplication) {
      throw new Error("Microsoft Authentication Library did not load.");
    }
    if (!clientPromise) {
      const redirectUri = new URL(".", window.location.href).href.split("#")[0];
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

  window.readConOneDriveAcquireToken = async (clientId, interactiveAuth) => {
    const client = await initializeClient(clientId);
    let account = client.getAllAccounts()[0];

    if (!account) {
      if (!interactiveAuth) {
        throw new Error("READCON_ONEDRIVE_LOGIN_REQUIRED");
      }
      const login = await client.loginPopup({
        scopes: requiredScopes,
        prompt: "select_account",
      });
      account = login.account;
      if (login.accessToken) return login.accessToken;
    }

    try {
      const result = await client.acquireTokenSilent({
        account,
        scopes: requiredScopes,
      });
      return result.accessToken;
    } catch (error) {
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