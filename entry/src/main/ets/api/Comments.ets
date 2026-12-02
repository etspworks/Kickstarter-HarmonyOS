import { graphQL } from './Api';
import { J } from '../common/Json';
import { parseDate } from '../common/Format';

export class Comment {
  id: string = '';
  authorId: string = '';
  authorName: string = '';
  authorImageUrl: string = '';
  authorIsCreator: boolean = false;
  authorIsBlocked: boolean = false;
  badges: string[] = [];
  body: string = '';
  createdAt: number = 0;
  deleted: boolean = false;
  removedPerGuidelines: boolean = false;
  replyCount: number = 0;
  parentId?: string;

  static from(n: J): Comment {
    const c = new Comment();
    c.id = n.str('id');
    const a = n.obj('author');
    c.authorId = a.str('id');
    c.authorName = a.str('name');
    c.authorImageUrl = a.str('imageUrl');
    c.authorIsCreator = a.bool('isCreator');
    c.authorIsBlocked = a.bool('isBlocked');
    c.badges = n.strArr('authorBadges').map((b: string) => b.toLowerCase());
    c.body = n.str('body');
    c.createdAt = parseDate(n.optNum('createdAt') ?? n.optStr('createdAt'));
    c.deleted = n.bool('deleted');
    c.removedPerGuidelines = n.bool('removedPerGuidelines');
    c.replyCount = n.obj('replies').num('totalCount');
    c.parentId = n.optStr('parentId');
    return c;
  }

  /** Comment.AuthorBadge priority used by the cell. */
  get badge(): string {
    const order = ['you', 'creator', 'collaborator', 'superbacker', 'backer'];
    for (let i = 0; i < order.length; i++) {
      if (this.badges.indexOf(order[i]) >= 0) {
        return order[i];
      }
    }
    return '';
  }
}

export class CommentsPage {
  comments: Comment[] = [];
  cursor?: string;
  totalCount: number = 0;
}

export async function fetchProjectComments(slug: string, cursor?: string): Promise<CommentsPage> {
  const v: Record<string, Object> = { 'slug': slug };
  if (cursor) {
    v['cursor'] = cursor;
  }
  const data = await graphQL('query', 'FetchProjectComments', v);
  const c = data.obj('project').obj('comments');
  const page = new CommentsPage();
  page.comments = c.arr('edges').map((e: J) => Comment.from(e.obj('node')));
  page.totalCount = c.num('totalCount');
  const info = c.obj('pageInfo');
  page.cursor = info.bool('hasNextPage') ? info.optStr('endCursor') : undefined;
  return page;
}

export class RepliesPage {
  root?: Comment;
  replies: Comment[] = [];
  cursor?: string;
  totalCount: number = 0;
}

export async function fetchCommentReplies(id: string, cursor?: string): Promise<RepliesPage> {
  const v: Record<string, Object> = { 'commentId': id, 'limit': 7 };
  if (cursor) {
    v['cursor'] = cursor;
  }
  const data = await graphQL('query', 'FetchCommentReplies', v);
  const c = data.obj('comment');
  const page = new RepliesPage();
  page.root = Comment.from(c);
  const r = c.obj('replies');
  page.replies = r.arr('edges').map((e: J) => Comment.from(e.obj('node')));
  page.totalCount = r.num('totalCount');
  const info = r.obj('pageInfo');
  page.cursor = info.bool('hasPreviousPage') ? info.optStr('startCursor') : undefined;
  return page;
}
