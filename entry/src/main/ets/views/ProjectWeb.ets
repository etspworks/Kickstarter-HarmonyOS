import { webview } from '@kit.ArkWeb';
import { NavBar } from '../components/NavBar';
import { S, abilityContext } from '../common/Res';
import { push, Routes } from '../common/Nav';
import { app } from '../common/AppState';
import { v1, userAgent, defaultHeaders } from '../api/Api';
import { openSupportMail } from './Help';

export class ProjectWebParam {
  mode: 'updates' | 'creator' = 'updates';
  projectUrl: string = '';
  /** ProjectCreatorViewController.isPresentedFromVideoFeed: Close instead of back. */
  presented: boolean = false;

  constructor(mode: 'updates' | 'creator', projectUrl: string, presented: boolean = false) {
    this.mode = mode;
    this.projectUrl = projectUrl;
    this.presented = presented;
  }
}

@Builder
export function ProjectWebBuilder(name: string, param: Object) {
  ProjectWebPage({ p: param as ProjectWebParam })
}

function path(url: string): string {
  const m = url.match(/^https?:\/\/[^/]+(\/[^?#]*)/);
  return m ? m[1] : '';
}

/** ProjectUpdatesViewController and ProjectCreatorViewController: web pages with intercepted links. */
@ComponentV2
struct ProjectWebPage {
  @Param p: ProjectWebParam = new ProjectWebParam('updates', '');
  @Local loading: boolean = true;
  private controller: webview.WebviewController = new webview.WebviewController();
  private firstLoad: boolean = true;

  startUrl(): string {
    return this.p.projectUrl.replace(/\/$/, '') + (this.p.mode === 'updates' ? '/posts' : '/creator_bio');
  }

  /** decidePolicy(forNavigationAction:) */
  intercept(url: string, isMain: boolean, hasGesture: boolean): boolean {
    if (!isMain) {
      return false;
    }
    if (this.firstLoad) {
      this.firstLoad = false;
      return false;
    }
    if (!hasGesture) {
      return false;
    }
    const pth = path(url);
    if (url.startsWith('mailto:')) {
      openSupportMailTo(this.getUIContext(), url);
      return true;
    }
    if (url.startsWith('tel:')) {
      abilityContext().startAbility({ uri: url, action: 'ohos.want.action.dial' }).catch(() => {
      });
      return true;
    }
    if (this.p.mode === 'updates') {
      if (/^\/projects\/[^/]+\/[^/]+\/posts\/?$/.test(pth)) {
        return false;
      }
      const m = pth.match(/^\/projects\/([^/]+\/[^/]+)\/posts\/(\d+)(\/comments)?/);
      if (m) {
        // fetchUpdate (v1) then the update page / its comments. UpdateViewController is a web view of the post, so
        // when v1 cannot answer (the open-source build's placeholder keys) the post opens in the in-app browser.
        v1('/v1/projects/' + m[1] + '/updates/' + m[2]).catch(() => {
          push(Routes.web, url);
        });
        return true;
      }
      push(Routes.web, url);
      return true;
    }
    if (/\/messages\/new/.test(pth)) {
      if (!app.loggedIn) {
        push(Routes.loginTout, 'messageCreator');
      }
      return true;
    }
    push(Routes.web, url);
    return true;
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({
          title: this.p.mode === 'updates' ? S('project.menu.buttons.updates') :
          S('project.subpages.menu.buttons.creator'),
          showBack: !this.p.presented,
          closeTitle: this.p.presented ? S('general.navigation.buttons.close') : ''
        })
        Stack() {
          Web({ src: '', controller: this.controller })
            .javaScriptAccess(true)
            .onControllerAttached(() => {
              // AppEnvironment.apiService.preparedRequest(forURL:) with the app's user agent.
              this.controller.setCustomUserAgent(userAgent() + ' Mobile');
              const h = defaultHeaders();
              const headers: webview.WebHeader[] = Object.keys(h).filter((k: string) => k !== 'User-Agent')
                .map((k: string): webview.WebHeader => ({ headerKey: k, headerValue: h[k] } as webview.WebHeader));
              this.controller.loadUrl(this.startUrl(), headers);
            })
            .domStorageAccess(true)
            .onLoadIntercept((e: OnLoadInterceptEvent) => {
              return this.intercept(e.data.getRequestUrl(), e.data.isMainFrame(), e.data.isRequestGesture());
            })
            .onPageBegin(() => {
              this.loading = true;
            })
            .onPageEnd(() => {
              this.loading = false;
            })
          if (this.loading) {
            LoadingProgress().width(36).height(36).color($r('app.color.kds_legacy_ksr_support_400'))
          }
        }
        .layoutWeight(1)
      }
    }
    .hideTitleBar(true)
  }
}

function openSupportMailTo(ui: UIContext, url: string): void {
  abilityContext().startAbility({ uri: url, action: 'ohos.want.action.sendToData' }).catch(() => {
    ui.showAlertDialog({
      title: S('support_email.noemail.title'),
      message: S('support_email.noemail.message'),
      autoCancel: false,
      buttons: [{ value: S('general.alert.buttons.ok'), action: () => {
      } }]
    });
  });
}
