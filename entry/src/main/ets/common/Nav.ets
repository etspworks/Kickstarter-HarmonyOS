/** The app's single navigation stack (UINavigationController pushes and modal presentations). */
export const navStack: NavPathStack = new NavPathStack();

export class Routes {
  static readonly loginTout = 'LoginTout';
  static readonly login = 'Login';
  static readonly resetPassword = 'ResetPassword';
  static readonly helpWeb = 'HelpWeb';
  static readonly webLogin = 'WebLogin';
  static readonly betaTools = 'BetaTools';
  static readonly project = 'Project';
  static readonly creator = 'Creator';
  static readonly comments = 'Comments';
  static readonly updates = 'Updates';
  static readonly rewards = 'Rewards';
  static readonly web = 'Web';
  static readonly replies = 'Replies';
  static readonly bonusSupport = 'BonusSupport';
  static readonly checkout = 'Checkout';
  static readonly videoFeed = 'VideoFeed';
}

export function push(name: string, param?: Object): void {
  navStack.pushPathByName(name, param, true);
}
