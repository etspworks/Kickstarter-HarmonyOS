import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { http } from '@kit.NetworkKit';
import { authentication } from '@kit.AccountKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { webBaseUrl, Secrets } from './Config';
import { v1, ApiError } from './Api';
import { S, abilityContext } from '../common/Res';

/** OAuth.redirectScheme */
export const OAUTH_REDIRECT_SCHEME = 'ksrauth2';
/** FacebookAppID of the source's Info.plist. */
// Set this yourself: the Facebook app id registered for the HarmonyOS app (FacebookAppID).
export const FACEBOOK_APP_ID = '69103156693';

function base64Url(bytes: Uint8Array): string {
  const b = new util.Base64Helper().encodeToStringSync(bytes);
  return b.replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

/** PKCE.createCodeVerifier(byteLength: 32) */
export function createCodeVerifier(): string {
  const rand = cryptoFramework.createRandom();
  const data = rand.generateRandomSync(32);
  return base64Url(data.data);
}

/** PKCE.createCodeChallenge(fromVerifier:) — S256 */
export function createCodeChallenge(verifier: string): string {
  const md = cryptoFramework.createMd('SHA256');
  md.updateSync({ data: new util.TextEncoder().encodeInto(verifier) });
  return base64Url(md.digestSync().data);
}

/** OAuth.authorizationURL(withCodeChallenge:) */
export function oauthAuthorizationUrl(challenge: string): string {
  return webBaseUrl + '/oauth/authorizations/new?redirect_uri=' + OAUTH_REDIRECT_SCHEME +
    '&response_type=code&scope=email&client_id=' + encodeURIComponent(Secrets.apiClientId) +
    '&code_challenge_method=S256&code_challenge=' + encodeURIComponent(challenge);
}

export type OAuthResult = 'loggedIn' | 'canceled' | string;

/** OAuth.handleRedirect: exchange the code (v1) for a token. Returns 'loggedIn', 'canceled' or the error message. */
export async function handleOAuthRedirect(url: string, verifier: string): Promise<OAuthResult> {
  if (/[?&]canceled=true/.test(url)) {
    return 'canceled';
  }
  const m = url.match(/[?&]code=([^&#]+)/);
  if (!m) {
    return S('Something_went_wrong_please_try_again');
  }
  try {
    await v1('/v1/oauth/authorizations/exchange', http.RequestMethod.POST,
      { 'code': decodeURIComponent(m[1]), 'code_verifier': verifier });
    return 'loggedIn';
  } catch (e) {
    const err = e as ApiError;
    return err.errorMessages && err.errorMessages.length > 0 ? err.errorMessages[0] :
    S('login.errors.unable_to_log_in');
  }
}

/** The Facebook login dialog on the web (the source uses the Facebook SDK's web login). */
export function facebookLoginUrl(): string {
  return 'https://m.facebook.com/v18.0/dialog/oauth?client_id=' + FACEBOOK_APP_ID +
    '&redirect_uri=' + encodeURIComponent('fb' + FACEBOOK_APP_ID + '://authorize/') +
    '&response_type=token&scope=' + encodeURIComponent('public_profile,email,user_friends');
}

/**
 * Sign in with Apple -> Sign in with HUAWEI ID (Account Kit). Resolves with the authorization code,
 * undefined when the user canceled; rejects with the error message.
 * Set this yourself: Account Kit needs the app's client_id (module.json5 metadata) and the Kickstarter
 * backend must accept HUAWEI ID authorization codes (the source sends Apple's to signInWithApple).
 */
export async function huaweiIdAuthorize(): Promise<string | undefined> {
  const req = new authentication.HuaweiIDProvider().createAuthorizationWithHuaweiIDRequest();
  req.scopes = ['profile'];
  req.permissions = ['serviceauthcode'];
  req.forceAuthorization = true;
  req.state = util.generateRandomUUID();
  try {
    hilog.warn(0x0000, 'Auth', 'huawei id request');
    const controller = new authentication.AuthenticationController(abilityContext());
    const resp = await controller.executeRequest(req) as authentication.AuthorizationWithHuaweiIDResponse;
    return resp.data?.authorizationCode ?? '';
  } catch (e) {
    const err = e as BusinessError;
    hilog.warn(0x0000, 'Auth', 'huawei id failed %{public}d %{public}s', err.code, err.message);
    // 1001502012: the user canceled (ASAuthorizationError.canceled -> no alert).
    if (err.code === 1001502012) {
      return undefined;
    }
    throw new Error(err.message ?? String(err.code));
  }
}
