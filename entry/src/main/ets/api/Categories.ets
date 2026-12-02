import { graphQL } from './Api';
import { Category } from '../common/AppState';
import { J } from '../common/Json';

export function toCategory(o: J): Category {
  const c = new Category();
  c.id = o.str('id');
  c.name = o.str('name');
  c.analyticsName = o.str('analyticsName');
  c.totalProjectCount = o.num('totalProjectCount');
  const parent = o.obj('parentCategory');
  if (!parent.isNull) {
    c.parentId = parent.str('id');
    c.parentName = parent.str('name');
  } else if (o.has('parentId')) {
    c.parentId = o.str('parentId');
  }
  return c;
}

/** FetchCategoriesUseCase: rootCategories via GraphQL FetchRootCategories. */
export async function fetchRootCategories(): Promise<Category[]> {
  const data = await graphQL('query', 'FetchRootCategories', new Object());
  return data.arr('rootCategories').map((r: J) => {
    const c = toCategory(r);
    c.parentId = undefined;
    c.subcategories = r.at('subcategories').arr('nodes').map((s: J) => {
      const sc = toCategory(s);
      if (!sc.parentId) {
        sc.parentId = c.id;
      }
      sc.parentName = c.name;
      return sc;
    });
    return c;
  });
}
