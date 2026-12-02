/**
 * Server configuration (KsApi ServerConfig + Secrets).
 * The source's `Frameworks/native-secrets/ios/Secrets.swift` ships placeholders for the v1 API.
 */
export class Secrets {
  // Set this yourself: the Kickstarter v1 API endpoint host (Secrets.Api.Endpoint.production).
  static readonly apiEndpoint: string = 'api.com';
  // Set this yourself: the Kickstarter API client id (Secrets.Api.Client.production).
  static readonly apiClientId: string = 'deadbeef';
  // Set this yourself: HTTP basic auth of the API (Secrets.BasicHTTPAuth), if your server needs it.
  static readonly basicAuthUser: string = 'usr';
  static readonly basicAuthPassword: string = 'pswd';
  static readonly webEndpoint: string = 'www.kickstarter.com';
  // Set this yourself: support e-mail for field reports (Secrets.fieldReportEmail).
  static readonly fieldReportEmail: string = 'hello@email.com';
}

export const apiBaseUrl: string = 'https://' + Secrets.apiEndpoint;
export const webBaseUrl: string = 'https://' + Secrets.webEndpoint;
export const graphQLEndpointUrl: string = webBaseUrl + '/graph';
export const appBundleId: string = 'com.kickstarter.kickstarter.debug';
export const buildVersion: string = '1';
export const appName: string = 'Kickstarter';
