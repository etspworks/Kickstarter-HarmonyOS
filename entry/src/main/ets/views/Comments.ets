import { S } from '../common/Res';
import { T, grid } from '../common/Styles';
import { push, Routes, navStack } from '../common/Nav';
import { mediumDateShortTime } from '../common/Format';
import { NavBar } from '../components/NavBar';
import { Comment, fetchProjectComments, fetchCommentReplies } from '../api/Comments';

/** The author badge: never shrinks, so a long author name is cut short instead. */
@Builder
function badgeView(c: Comment) {
  if (c.badge === 'creator' || c.badge === 'collaborator') {
    Text(c.badge === 'creator' ? S('Creator') : S('Collaborator'))
      .attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_Tags_Success_foreground')))
      .backgroundColor($r('app.color.kds_legacy_Tags_Success_background'))
      .padding({ left: 6, right: 6, top: 2, bottom: 2 }).borderRadius(6).flexShrink(0)
  } else if (c.badge === 'superbacker') {
    Text(S('Superbacker').toUpperCase())
      .attributeModifier(T(10, FontWeight.Bold, $r('app.color.kds_legacy_ksr_celebrate_500')))
      .maxLines(1).flexShrink(0)
  } else if (c.badge === 'you') {
    Text(S('update.comments.you'))
      .attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_trust_700')))
      .backgroundColor($r('app.color.kds_legacy_ksr_trust_100'))
      .padding(6).borderRadius(6).flexShrink(0)
  }
}

/** CommentCell / RootCommentCell */
@ComponentV2
export struct CommentRow {
  @Param comment: Comment = new Comment();
  @Param showViewReplies: boolean = true;
  @Param isReply: boolean = false;

  build() {
    Column({ space: grid(2) }) {
      Row({ space: grid(2) }) {
        Image(this.comment.authorImageUrl).width(grid(7)).height(grid(7)).borderRadius(grid(7) / 2)
          .objectFit(ImageFit.Cover).backgroundColor($r('app.color.kds_legacy_ksr_support_100'))
        Column({ space: 4 }) {
          Row({ space: 8 }) {
            Text(this.comment.authorName)
              .attributeModifier(T(16, FontWeight.Medium, $r('app.color.kds_legacy_ksr_support_700')))
              .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
            badgeView(this.comment)
          }
          // Bounded by the column: without a width the Row grows with a long name and pushes the badge off screen.
          .width('100%')
          .alignItems(this.comment.badge === 'superbacker' ? VerticalAlign.Top : VerticalAlign.Center)
          Text(mediumDateShortTime(this.comment.createdAt))
            .attributeModifier(T(13, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')

      if (this.comment.deleted || this.comment.removedPerGuidelines) {
        Text(this.comment.removedPerGuidelines ?
        S('This_comment_has_been_removed_by_Kickstarter', undefined, undefined, 'This comment has been removed by Kickstarter.') :
        S('Comment_deleted', undefined, undefined, 'This comment has been deleted by the author.'))
          .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
          .fontStyle(FontStyle.Italic)
      } else {
        Text(this.comment.body).attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_700')))
          .width('100%')
          .copyOption(CopyOptions.LocalDevice)
      }
      if (this.showViewReplies && this.comment.replyCount > 0) {
        Row() {
          Text(S('View_replies')).attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
          Blank()
          Image($r('app.media.img_right_diagonal')).width(7).height(12).fillColor($r('app.color.kds_legacy_ksr_support_700'))
            .objectFit(ImageFit.Contain)
        }
        .width('100%')
        .height(grid(7))
        .padding({ left: grid(2), right: grid(2) })
        .border({ width: 1, color: $r('app.color.kds_legacy_ksr_support_300') })
        .accessibilityText(S('View_replies'))
        .onClick(() => push(Routes.replies, this.comment.id))
      }
    }
    .padding({ left: this.isReply ? grid(4) + grid(2) : grid(2), right: grid(2), top: grid(2), bottom: grid(3) })
    .width('100%')
  }
}

@Builder
export function CommentsBuilder(name: string, param: Object) {
  CommentsPageView({ slug: param as string })
}

/** CommentsViewController */
@ComponentV2
struct CommentsPageView {
  @Param slug: string = '';
  @Local comments: Comment[] = [];
  @Local loading: boolean = true;
  @Local refreshing: boolean = false;
  @Local error: boolean = false;
  @Local pageError: boolean = false;
  @Local loaded: boolean = false;
  private cursor?: string;
  private loadingMore: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    this.error = false;
    this.loading = !this.refreshing;
    try {
      const page = await fetchProjectComments(this.slug);
      this.comments = page.comments;
      this.cursor = page.cursor;
    } catch (e) {
      this.error = true;
      this.comments = [];
    }
    this.loaded = true;
    this.loading = false;
    this.refreshing = false;
  }

  async more(): Promise<void> {
    if (!this.cursor || this.loadingMore) {
      return;
    }
    this.loadingMore = true;
    this.pageError = false;
    try {
      const page = await fetchProjectComments(this.slug, this.cursor);
      this.comments = this.comments.concat(page.comments);
      this.cursor = page.cursor;
    } catch (e) {
      this.pageError = true;
    }
    this.loadingMore = false;
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: S('project.menu.buttons.comments'), showBack: true })
        Refresh({ refreshing: $$this.refreshing }) {
          List() {
            if (this.error) {
              ListItem() {
                Text(S('Something_went_wrong_pull_to_refresh'))
                  .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                  .textAlign(TextAlign.Center).width('100%').padding(grid(4))
              }
            } else if (this.loaded && this.comments.length === 0) {
              ListItem() {
                Text(S('No_comments_yet'))
                  .attributeModifier(T(16, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                  .textAlign(TextAlign.Center).width('100%').padding(grid(4))
              }
            }
            ForEach(this.comments, (c: Comment) => {
              ListItem() {
                CommentRow({ comment: c })
              }
            }, (c: Comment) => c.id)
            if (this.pageError) {
              ListItem() {
                Text(S('Couldnt_load_more_comments_Tap_to_retry'))
                  .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                  .textAlign(TextAlign.Center).width('100%').padding(grid(3))
                  .onClick(() => this.more())
              }
            }
            if (this.loading || (this.cursor !== undefined && !this.pageError)) {
              ListItem() {
                LoadingProgress().width(30).height(30).color($r('app.color.kds_legacy_ksr_support_400'))
              }.width('100%').height(60)
            }
          }
          .divider({ strokeWidth: 1, color: $r('app.color.kds_legacy_ksr_support_300') })
          .width('100%')
          .height('100%')
          .scrollBar(BarState.Off)
          .onReachEnd(() => this.more())
        }
        .onRefreshing(() => this.load())
        .layoutWeight(1)
      }
      .backgroundColor($r('app.color.kds_legacy_ksr_white'))
    }
    .hideTitleBar(true)
  }
}

@Builder
export function RepliesBuilder(name: string, param: Object) {
  RepliesPageView({ commentId: param as string })
}

/** CommentRepliesViewController */
@ComponentV2
struct RepliesPageView {
  @Param commentId: string = '';
  @Local root?: Comment = undefined;
  @Local replies: Comment[] = [];
  @Local loading: boolean = true;
  @Local error: boolean = false;
  @Local remaining: number = 0;
  private cursor?: string;

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    this.error = false;
    try {
      const page = await fetchCommentReplies(this.commentId, this.cursor);
      this.root = page.root;
      this.replies = page.replies.concat(this.replies);
      this.cursor = page.cursor;
      this.remaining = page.totalCount - this.replies.length;
    } catch (e) {
      this.error = true;
    }
    this.loading = false;
  }

  build() {
    NavDestination() {
      Column() {
        NavBar({ title: S('Replies'), showBack: true })
        List() {
          if (this.root) {
            ListItem() {
              CommentRow({ comment: this.root, showViewReplies: false })
            }
            .border({ width: { bottom: 1 }, color: $r('app.color.kds_legacy_ksr_support_300') })
          }
          if (this.cursor !== undefined && !this.loading) {
            ListItem() {
              Text(S('View_more_replies')).attributeModifier(T(14, FontWeight.Medium, $r('app.color.kds_legacy_ksr_create_700')))
                .padding(grid(2)).width('100%')
                .onClick(() => this.load())
            }
          }
          if (this.error) {
            ListItem() {
              Text(S('Couldnt_load_more_comments_Tap_to_retry'))
                .attributeModifier(T(14, FontWeight.Regular, $r('app.color.kds_legacy_ksr_support_400')))
                .textAlign(TextAlign.Center).width('100%').padding(grid(3))
                .onClick(() => this.load())
            }
          }
          if (this.loading) {
            ListItem() {
              LoadingProgress().width(30).height(30).color($r('app.color.kds_legacy_ksr_support_400'))
            }.width('100%').height(60)
          }
          ForEach(this.replies, (c: Comment) => {
            ListItem() {
              CommentRow({ comment: c, showViewReplies: false, isReply: true })
            }
          }, (c: Comment) => c.id)
        }
        
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .backgroundColor($r('app.color.kds_legacy_ksr_white'))
    }
    .hideTitleBar(true)
  }
}
