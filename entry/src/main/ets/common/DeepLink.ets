import { app, DiscoveryParams } from './AppState';
import { push, Routes, navStack } from './Nav';
import { v1 } from '../api/Api';

/** ProjectDeepLink: fetchProject(param:) (v1) first; the page opens only when it loads (errors are demoted). */
export function openProjectLink(param: string): void {
  v1('/v1/projects/' + encodeURIComponent(param)).then(() => {
    navStack.clear(false);
    push(Routes.project, param);
  }).catch(() => {
  });
}

/** Navigation.deepLinkMatch for the routes a logged-out user can reach (ksr://www.kickstarter.com/...). */
export function handleDeepLink(uri: string): boolean {
  const m = uri.match(/^[a-z0-9+.-]+:\/\/[^/]*(\/[^?#]*)?(\?[^#]*)?/i);
  if (!m) {
    return false;
  }
  const path = (m[1] ?? '/').replace(/\/+$/, '') || '/';
  let r: RegExpMatchArray | null = path.match(/^\/projects\/([^/]+)\/([^/]+)(\/(description|faqs|comments|posts|pledge))?$/);
  if (r) {
    openProjectLink(r[2]);
    return true;
  }
  r = path.match(/^\/projects\/([^/]+)\/([^/]+)\/posts\/([^/]+)(\/comments)?$/);
  if (r) {
    openProjectLink(r[2]);
    return true;
  }
  if (path === '/search') {
    navStack.clear(false);
    app.selectedTab = 2;
    return true;
  }
  if (path === '/activity') {
    navStack.clear(false);
    app.selectedTab = 1;
    return true;
  }
  if (path === '/discover' || path === '/discover/advanced' || path.startsWith('/discover/categories/')) {
    navStack.clear(false);
    app.selectedTab = 0;
    if (/[?&]staff_picks=true/.test(m[2] ?? '')) {
      const p = DiscoveryParams.defaults();
      p.staffPicks = true;
      app.exploreParams = p;
    }
    return true;
  }
  return false;
}
