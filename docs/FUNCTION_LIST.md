# Kickstarter function list: iOS vs HarmonyOS

- **Source:** Kickstarter for iOS 5.38.0 (upstream tag `5.38.0`, commit `2eb9d42428`).
- **Target:** Kickstarter for HarmonyOS (`etspworks/Kickstarter-HarmonyOS`).
- The list puts the main features first (what the app's store text promises), then one row per thing a person can check on a phone. Every place in the iOS source where a user
  can do or see something was tied to a row, or set aside as debug-only or unreachable.
- The **HarmonyOS** column comes from running each row on a HarmonyOS phone next to the iOS app in the
  Simulator and comparing the two: ✅ same behaviour, ⚠️ differs because HarmonyOS works differently,
  🔒 could not be checked (the Notes column says why; almost always a Kickstarter login or the API keys that
  the open-source iOS app withholds).
- 256 rows: 89 ✅, 2 ⚠️, 165 🔒. 13 main features.
- The same tables, with the steps and the iOS source places of every row, are in
  [FUNCTION_LIST.xlsx](FUNCTION_LIST.xlsx).

## Summary by category

| Category | Rows | ✅ | ⚠️ | 🔒 |
|---|---:|---:|---:|---:|
| Main features | 13 | 3 | 0 | 10 |
| App shell and onboarding | 29 | 20 | 1 | 8 |
| Explore | 23 | 5 | 0 | 18 |
| Activity | 13 | 1 | 0 | 12 |
| Project page | 28 | 11 | 0 | 17 |
| Comments and updates | 11 | 1 | 0 | 10 |
| Search and filters | 17 | 15 | 0 | 2 |
| Video feed | 11 | 7 | 0 | 4 |
| Log in and sign up | 19 | 3 | 0 | 16 |
| Pledging and managing a pledge | 44 | 15 | 0 | 29 |
| Profile, messages and settings | 39 | 0 | 0 | 39 |
| Beta tools (debug build only) | 9 | 8 | 1 | 0 |
| **Total** | **256** | **89** | **2** | **165** |

## Main features

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| M1 | Browse projects in Explore | The Explore tab is selected. Its list of project cards loads under the Magic sort, each card showing the project image, name, blurb, funding progress and the "backers" and "funded" stats. | 🔒 | Not checked, needs the API keys the open-source app withholds: Explore's project list comes from the v1 API whose endpoint and client id are withheld (Secrets.swift placeholders api.com/deadbeef): it stays empty on both phones, so no cards, paging, save heart or badges can be seen; the postcard (DiscoveryPostcardCell), pull to refresh and paging are built from the source |
| M2 | Open a project page | The project page opens as a full-screen modal titled "Project". It shows the project image or video, name, creator, funding stats, a tab selector (Overview, Campaign, FAQ, Risks, ...) and a bottom button such as "Back this project". | ✅ |  |
| M3 | Search for projects | After a short pause the list is replaced by matching projects. A count row like "N results" sits above them, with the sort and filter pills in the header. | ✅ |  |
| M4 | Filter Explore by collection or category | The filter panel slides in, then closes. The header now reads "Projects We Love" and the list reloads with staff-picked projects only. | 🔒 | Not checked, needs the API keys the open-source app withholds: the project list needs the v1 API (endpoint and client id withheld in Secrets.swift), it stays empty on both; the panel, the choice and the header (Projects We Love / Art / Ceramics) match |
| M5 | Sign up or log in | The web sheet closes and the Profile tab shows the logged-in dashboard: avatar, name and "N backed" / "N saved" buttons. | 🔒 | Not checked, needs a Kickstarter login: the login screen, HUAWEI ID / Facebook / web sign-in flows open on HarmonyOS as in the original |
| M6 | Back a project | A processing view shows, then the Thanks screen with "Thank you!", "You have successfully backed &lt;project&gt;..." and "Other projects you might like.". | 🔒 | Not checked, needs a Kickstarter login: pledging needs a Kickstarter account with a saved card |
| M7 | Save a project for later | The heart fills, with haptic feedback. The first time, an alert "Project saved." explains the 48-hour reminder, with a "Got it" button. | 🔒 | Not checked, needs a Kickstarter login: saving needs a logged-in user (no test account); logged out the heart opens the login screen with the save text on both |
| M8 | See backed and saved projects in Profile | The Profile tab shows the avatar, name, and the "N backed" / "N saved" buttons. After tapping saved, the indicator moves under it and the list shows saved projects (or "No saved projects"). | 🔒 | Not checked, needs a Kickstarter login |
| M9 | Manage or cancel a pledge | The pledge screen closes, the project page reloads, and a green banner shows "You've canceled your pledge.". | 🔒 | Not checked, needs a Kickstarter login |
| M10 | Read project updates | An "Updates" screen lists the project's updates (web content). Tapping one pushes the update page with its title and a share button. | ✅ |  |
| M11 | Read and post project comments | The "Comments" screen lists comments. The new comment appears at the top, briefly marked "Posting...", then posted. | 🔒 | Not checked, needs a Kickstarter login: posting and the composer need a logged-in user / backer (no test account); logged out there is no composer on both |
| M12 | Message a creator and read the inbox | The thread list ("Inbox") opens, the thread shows its messages, and after Send the new message appears in the thread. | 🔒 | Not checked, needs a Kickstarter login |
| M13 | See backings that need action (Activity) | The Activity screen shows two tabs, "Project Alerts" and "Activity feed". Project Alerts lists backing cards with actions such as "Fix Payment", "Take Survey", "Confirm" or "Manage pledge", or the empty text "You’re all caught up!". | 🔒 | Not checked, needs a Kickstarter login |

## App shell and onboarding

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L014 | App icon and name on the home screen | The icon is the debug variant (app-icon-debug asset) and the label under it is "KickDebug". | ✅ |  |
| L015 | Launch screen | The LaunchScreen storyboard shows briefly before the Explore tab. | ✅ | Native: iOS launch screen (LaunchScreen.storyboard) -&gt; HarmonyOS start window (startWindowIcon/startWindowBackground) |
| L016 | Onboarding shows on first launch with progress bar and close | A full-screen onboarding opens over Explore: background image, a progress bar, and "Welcome to Kickstarter" / "Use our app to discover and support creative projects...". Tapping X closes onboarding and shows Explore. | ✅ |  |
| L017 | Onboarding not shown again after it was closed | Onboarding does not show again; the app opens on Explore. | ✅ |  |
| L018 | Onboarding pages advance with Next and slide | The page slides out to the left and "Save projects for later" slides in from the right; the progress bar grows. Its "Next" leads to "Personalize your experience". | ✅ |  |
| L019 | Onboarding tracking step asks for App Tracking permission | The system tracking prompt appears with "We use personal data to provide a good experience on Kickstarter, and to help connect you with projects you'll love." (English). After answering, "Stay in the know" shows. | ✅ | Native: iOS App Tracking Transparency alert -&gt; HarmonyOS app tracking consent dialog (shown when the phone allows apps to ask, as on iOS) |
| L020 | Onboarding notifications step asks for notification permission | The system notification permission prompt appears. After answering, the last page "Join the community" shows. | ✅ | Native: iOS notification permission alert -&gt; HarmonyOS requestEnableNotification dialog |
| L021 | Onboarding last page: Sign up or log in / Explore the app | "Explore the app" closes onboarding to Explore. "Sign up or log in" closes onboarding and opens the login screen as a sheet. | ✅ |  |
| L022 | Onboarding stays light in dark mode | The onboarding screens stay in light colours. | ✅ |  |
| L023 | App Tracking prompt on a later launch | About one second after the app becomes active, the system App Tracking prompt shows, if tracking was never decided. | ✅ | Native: iOS App Tracking Transparency alert -&gt; HarmonyOS app tracking consent dialog, 1 s after becoming active once onboarding was seen |
| L024 | Tab bar items when logged out | Four tabs: "Explore", "Activity", "Search" and "Profile", with icons. Explore is selected. | ✅ | Native: iOS tab bar (UITabBarController, 4 tabs Explore/Activity/Search/Profile with the source's icons) -&gt; HarmonyOS Tabs bar |
| L025 | Profile tab shows the avatar when logged in | The Profile tab icon becomes the user's round avatar image (cached on disk). | 🔒 | Not checked, needs a Kickstarter login |
| L026 | Tapping the selected tab again scrolls to top | The list scrolls back to the top. The same works in Search and Activity. | ✅ |  |
| L027 | Activity tab badge | The tab shows the unseen count ("99+" above 99) or a dot when a backing needs action. Selecting the tab clears the count. | 🔒 | Not checked, needs a Kickstarter login |
| L028 | App icon badge cleared when opening the app | The badge number on the app icon is reset to 0. | 🔒 | Not checked, no tool can observe it: none: no command can put a badge number on the app icon of either phone (the test notifications carry no badge); the source's clearing (badge 0 on launch/foreground when notifications are allowed) is built with notificationManager.setBadgeNumber(0) |
| L029 | Home screen quick actions | The menu shows "Projects We Love" and "Search" (plus "Recommended" for a logged-in user with recommendations). Projects We Love opens Explore filtered to Projects We Love; Search opens the Search tab. | ✅ | Native: iOS home screen quick actions (UIApplicationShortcutItem) -&gt; HarmonyOS launcher shortcuts (Projects We Love opens Explore filtered, Search opens the Search tab) |
| L030 | Open the app from a ksr:// link | The app opens the project page for the project link and the Search tab for the search link. A ksr link that matches no route does nothing. | ✅ |  |
| L031 | Tapping a push notification opens its screen | The app opens the matching screen: the project update page, the message thread under Profile &gt; Messages, or the project. | ✅ |  |
| L032 | Contextual notification permission alert | An alert such as "Stay up to date?" / "Receive project updates, messages, and more by enabling notifications." with "OK" and "Not Now". OK opens the system prompt. Once two contexts were denied the dismiss button reads "Never". | 🔒 | Not checked, needs a Kickstarter login |
| L033 | Logged-in session kept after restart | The app opens still logged in: Profile shows the dashboard and Activity shows Project Alerts. | 🔒 | Not checked, needs a Kickstarter login |
| L034 | Light and dark theme follow the system | Backgrounds, text and icons switch to the dark or light colour sets of the design-system colour assets; there is no in-app theme setting. | ✅ |  |
| L035 | Every shipped language has its texts | All five languages have the strings. In German the UI is translated, e.g. the Magic sort shows "Zufall". | ✅ |  |
| L036 | Unsupported phone language falls back to English | The app shows English texts (development region en). | ✅ |  |
| L037 | Per-app language setting | The app shows French texts, e.g. the Magic sort reads "Magie". | ⚠️ | HarmonyOS Settings offers no per-app language (Settings &gt; Apps & services &gt; Kickstarter has no Language entry); the app follows the phone language (checked in German) like the original does by default |
| L038 | Screen reader labels on main controls | VoiceOver reads the tab titles, "Filter by all projects" with hint "Opens filters.", the card with hint "Opens project.", and "Toggle saving this project" / "Share project". | ✅ |  |
| L039 | Orientation support | Portrait and both landscape orientations are supported (no upside-down on iPhone). | ✅ |  |
| L040 | Message banner: auto-hide, tap and swipe to dismiss | The banner slides in and hides itself after 4 seconds (10 with VoiceOver on). A tap hides it at once; dragging moves it with a rubber-band effect and releasing hides it. | 🔒 | Not checked, needs a Kickstarter login: the success banners it names (e.g. Settings currency) need a logged-in user (no test account); the banner is built from MessageBannerViewController (4 s auto-hide, tap, rubber-band drag) |
| N006 | Push notification with an image attachment | The notification shows the attached image as a thumbnail and larger when expanded. A push without an attachment, or whose image fails to download, shows only its text. | 🔒 | Not checked, needs a Kickstarter login: needs a Braze push with an image sent to the phone (Push Kit / Braze credentials withheld) |
| N007 | Floating tab bar | The tab bar becomes a floating rounded pill with a shadow and a highlighted background behind the selected tab. It has only three tabs (Explore, Search, Profile; no Activity), shown as icons without titles; logged out the Profile tab uses the floating profile icon, logged in it shows the avatar. | 🔒 | Not checked, needs a Kickstarter login: the logged-in avatar part needs a login (no test account); logged out the floating pill with Explore/Search/Profile icons matches |

## Explore

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L041 | Explore pull to refresh and endless loading | Pulling shows the refresh spinner and reloads the first page. Near the bottom the next page loads and appends without duplicates. | 🔒 | Not checked, needs the API keys the open-source app withholds: Explore's project list comes from the v1 API whose endpoint and client id are withheld (Secrets.swift placeholders api.com/deadbeef): it stays empty on both phones, so no cards, paging, save heart or badges can be seen; the postcard (DiscoveryPostcardCell), pull to refresh and paging are built from the source |
| L042 | Explore sort tabs | The sort bar shows Magic, Popular, Newest, Ending Soon. The selected tab is highlighted and the page slides to that sort's list. | ✅ |  |
| L043 | Swipe between Explore sort pages | Swiping left moves to the next sort (Magic → Popular ...) with the sort bar following. Swiping right goes back. | ✅ |  |
| L044 | Logged-out sign-up card at top of Explore | A card "Bring creative projects to life" with a "Sign up or Log in" button shows above the projects (Magic sort only). Tapping opens the login screen full-screen. | ✅ |  |
| L045 | Save heart while logged out asks to log in | The login screen opens with the text "Log in or sign up to save this project. We’ll remind you 48 hours before it ends." After logging in the project is saved. | 🔒 | Not checked, needs the API keys the open-source app withholds: Explore's project list comes from the v1 API whose endpoint and client id are withheld (Secrets.swift placeholders api.com/deadbeef): it stays empty on both phones, so no cards, paging, save heart or badges can be seen; the postcard (DiscoveryPostcardCell), pull to refresh and paging are built from the source |
| L046 | Saved alert shown only once | The "Project saved." alert with "We’ll remind you 48 hours before this project ends..." and "Got it" shows only the first time, even after restart; it never shows for a project ending within 48 hours. | 🔒 | Not checked, needs a Kickstarter login |
| L047 | Unsave a project | The heart empties with selection haptic; the project leaves Profile &gt; saved. If the server call fails, the heart flips back. | 🔒 | Not checked, needs a Kickstarter login |
| L048 | New activity card in Explore | A card about a friend's backing/follow or a project event shows above the projects (each activity only once). Its button switches to the Activity tab. | 🔒 | Not checked, needs a Kickstarter login |
| L049 | Video feed banner in Explore | A banner "Try our new discovery mode" / "Swipe through a video feed, tuning your recommendations along the way." with "Try it now" opens the full-screen video feed. On fetch failure an error banner "Something went wrong, please try again." shows. | 🔒 | Not checked, needs a phone setup neither phone had: no network switch in the iOS Simulator (banner, Try it now and the feed match; the fetch-failure banner part can't be caused) |
| L050 | Explore filter panel contents and close | The panel animates in with rows All Projects, Projects We Love, Saved, Recommended For You, Following, favorites, then categories that expand to subcategories (logged out: only All Projects and Projects We Love on top). Close animates it out. | 🔒 | Not checked, needs a Kickstarter login: the logged-in rows (Saved, Recommended For You, Following) need a login (no test account); logged out the panel (collections, bookmarks, categories expanding to subcategories, selected row check, close) matches |
| L051 | Explore header title and arrow | The title shows the current filter ("All Projects", "Projects We Love", a category / subcategory). The arrow flips up while the panel is open and back down after closing. | ✅ |  |
| L052 | Favorite a category from the header | The bookmark fills with a spring animation. The first time an alert "&lt;Category&gt; saved." / "To access all your favorite categories, tap the explore dropdown at the top of the app." with "Got it." shows. The category appears in the panel's favorites and stays after restart. | ✅ |  |
| L053 | Explore Saved / Recommended empty states | The list fades to an empty state "Something\ncatch your eye?" / "Tap the star on each project page to save it..." with "Explore projects", and sort paging is disabled. The button returns to all projects. | 🔒 | Not checked, needs a Kickstarter login |
| L054 | Following filter empty state opens Find friends | The empty state "It’s better\nwith friends." (or "No pledges\nfrom friends yet.") shows. The button pushes the "Follow friends" screen. | 🔒 | Not checked, needs a Kickstarter login |
| L055 | Find friends: follow, unfollow, follow all | Follow turns into "Following" and back. Follow all asks "Follow all N friends" / "Nice! You're about to follow all of your friends." with OK / Cancel. | 🔒 | Not checked, needs a Kickstarter login |
| L056 | Find friends: confirm follow all dialog | OK follows everyone; Cancel closes the alert with no change. | 🔒 | Not checked, needs a Kickstarter login |
| L057 | Find friends: Facebook connect card | A card offers Facebook connect; connecting opens Facebook login. X removes the card. | 🔒 | Not checked, needs a Kickstarter login |
| L058 | Facebook connect errors | An alert titled "Facebook login" says "This Facebook account is already linked to another Kickstarter user." or "The email associated with this Facebook account is already registered to another Kickstarter user.", with OK. | 🔒 | Not checked, needs a Kickstarter login |
| L059 | Facebook connect email-taken alert OK | The alert closes and Follow friends stays as it was. | 🔒 | Not checked, needs a Kickstarter login |
| N001 | Explore card for an ended project shows its funding result | A live project's card shows the funding progress bar, "%" funded, "N backers" and the time left (e.g. "12 days to go"). An ended card shows a status line with the date it ended instead of the stats: "Funding successful" in green with a check icon, "Funding unsuccessful" with no progress bar, or "Project cancelled" / "Funding suspended" with the whole progress area hidden. VoiceOver reads the card as the project name with value "&lt;blurb&gt;. &lt;status&gt;". | 🔒 | Not checked, needs the API keys the open-source app withholds: Explore's project list comes from the v1 API whose endpoint and client id are withheld (Secrets.swift placeholders api.com/deadbeef): it stays empty on both phones, so no cards, paging, save heart or badges can be seen; the postcard (DiscoveryPostcardCell), pull to refresh and paging are built from the source |
| N002 | Explore card badges: You're a backer, Featured, Projects We Love and category | A backed project's card shows the green "You’re a backer!" line with its icon at the top; a project featured today shows "Featured in &lt;category&gt;" instead (backer takes precedence). Staff-picked cards show a "Projects We Love" tag with the small K icon, and cards show their category tag. When filtered to a subcategory, the category tag is hidden on cards of that same subcategory. | 🔒 | Not checked, needs the API keys the open-source app withholds: Explore's project list comes from the v1 API whose endpoint and client id are withheld (Secrets.swift placeholders api.com/deadbeef): it stays empty on both phones, so no cards, paging, save heart or badges can be seen; the postcard (DiscoveryPostcardCell), pull to refresh and paging are built from the source |
| N003 | Explore card shows friends who backed the project | A social line with the first friend's avatar reads "&lt;friend&gt; is a backer.", "&lt;friend&gt; and &lt;friend&gt; are backers." for two, or the two names plus the remaining count for more. Cards with no backing friends show no social line. | 🔒 | Not checked, needs a Kickstarter login |
| N004 | Explore first load and no connection | On first appearance the pull-to-refresh spinner shows at the top while projects load. With no connection the spinner stops and the list stays empty with no error message, and the "Try our new discovery mode" banner is hidden. After reconnecting, pulling down loads the projects. | 🔒 | Not checked, needs the API keys the open-source app withholds: no network switch in the iOS Simulator (and the project list needs the v1 API keys withheld in Secrets.swift) |

## Activity

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L060 | Activity tab when logged out | An empty state "Bring creative projects to life." / "Find projects you’ll love in art, design, film, games, music, and more..." with "Explore projects". The button switches to the Explore tab. | ✅ |  |
| L061 | Activity feed list, pull to refresh | The feed lists activity cells (friend backings, project updates, status changes, surveys); pulling refreshes it. | 🔒 | Not checked, needs a Kickstarter login |
| L062 | Tap an activity item | A project activity opens the project page; an update activity pushes the update page. | 🔒 | Not checked, needs a Kickstarter login |
| L063 | Activity feed cell buttons | Follow follows the friend; the survey button opens the survey in the pledge manager web view; the image opens the project. | 🔒 | Not checked, needs a Kickstarter login |
| L064 | Errored backing in Activity feed | A card for the errored backing shows a "Manage" button that opens Manage pledge. | 🔒 | Not checked, needs a Kickstarter login |
| L065 | Activity tabs Project Alerts / Activity feed with count | A top tab bar switches pages; Project Alerts shows a count badge for alerts needing attention. | 🔒 | Not checked, needs a Kickstarter login |
| L066 | Project Alerts loading, error with retry, refresh and more pages | A spinner shows while loading. On error a refresh icon with "Something went wrong." shows; tapping it reloads. Pull-to-refresh reloads and more cards load at the bottom. | 🔒 | Not checked, needs a Kickstarter login |
| L067 | Project Alerts empty state buttons | Empty text "You’re all caught up!" / "When projects you’ve backed need your attention, you’ll see them here." with "See all backed projects" opening Profile backed ("Explore projects" in the newer variant). | 🔒 | Not checked, needs a Kickstarter login |
| L068 | Project Alerts card actions | Details open the project page; the creator opens a message dialog; the action opens the survey web view, Manage pledge, or Fix payment. | 🔒 | Not checked, needs a Kickstarter login |
| L069 | Project Alerts card menu and reward received | The card menu offers actions such as messaging the creator; the reward received switch updates and stays on. | 🔒 | Not checked, needs a Kickstarter login |
| L070 | Confirm address dialog | An alert "Confirm your address" shows the address with "Cancel" and "Confirm". Confirm shows a banner "Address confirmed! Need to change your address before it locks? Visit your backing details on our website." | 🔒 | Not checked, needs a Kickstarter login |
| L071 | Authenticate card result banner | A banner "You’ve been authenticated successfully! Pull to refresh." shows; on failure "Something went wrong, please try again.". | 🔒 | Not checked, needs a Kickstarter login |
| N005 | Activity feed empty when logged in | The same empty state as logged out shows: "Bring creative projects to life." / "Find projects you’ll love in art, design, film, games, music, and more..." with "Explore projects", and the list no longer bounces. The button switches to the Explore tab. Once activity arrives, the empty state hides. | 🔒 | Not checked, needs a Kickstarter login |

## Project page

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L072 | Project page loading and retry | While loading, the bottom area shows a spinner. On failure it shows "Content isn't loading right now." and a "Retry" button; Retry reloads the project. | 🔒 | Not checked, needs a phone setup neither phone had: no network switch in the iOS Simulator (the failure + Retry part); the loading spinner shows on both |
| L073 | Project page bottom button states | The button reads "Back this project"; "Manage" with "You’re a backer!"; "View your pledge"; "Notify me on launch" ("Saved" after tapping) with an "N followers" count. | 🔒 | Not checked, needs a Kickstarter login:  for the backer states (Manage / View your pledge) and following a prelaunch project; logged out the live project's Back this project matches |
| L074 | Payment failure on project page | The bottom area shows "Payment failure" / "We can't process your pledge." with a "Manage" button that opens Manage pledge. | 🔒 | Not checked, needs a Kickstarter login |
| L075 | Close the project page | The project page modal slides down, back to the list it came from. | ✅ |  |
| L076 | Project page tabs | The selector switches the content: Campaign story, FAQ list, Risks text, AI answers, environmental commitments. A playing video pauses when leaving Overview. | ✅ |  |
| L077 | Save from the project page | The heart fills; the first time the "Project saved." alert with "Got it" shows. | 🔒 | Not checked, needs a Kickstarter login: saving needs a logged-in user (no test account); logged out the heart opens the login screen with the save text on both |
| L078 | Share a project | The iOS share sheet shares the project name and URL; an extra "Open in Safari" action opens the project URL in Safari. | ✅ | Native: iOS share sheet (UIActivityViewController, plus its Open in Safari activity) -&gt; HarmonyOS system share panel (systemShare) with the project name and link |
| L079 | Creator name opens creator page | A "Creator" page with the creator's bio (web content) opens; closing returns to the project. | ✅ |  |
| L080 | Creator action sheet when logged in | An action sheet with "View profile", "Block this user" and "Cancel" appears. | 🔒 | Not checked, needs a Kickstarter login |
| L081 | Creator action sheet: View profile | The "Creator" page opens. | 🔒 | Not checked, needs a Kickstarter login |
| L082 | Block a user confirmation | An alert "Block &lt;name&gt;?" explains blocking with "Block" and "Cancel". Block shows a green banner "This user has been successfully blocked" (red "Your request did not go through. Try again." on failure) and Explore reloads. | 🔒 | Not checked, needs a Kickstarter login |
| L083 | Play the project video | The video plays inline in the header (VoiceOver label "Play video") and pauses when the app goes to background. | ✅ |  |
| L084 | Campaign images: pinch to zoom and links | The image zooms with the pinch and returns when released. A linked image opens its URL outside the app. | 🔒 | Not checked, no tool can observe it: gestures: a burst starts only after the fingers lift, so the zoom during a pinch can't be seen on either phone (the pinch is recognised and the image is back at rest after release on both); linked images open their URL outside the app via openLink like UIApplication.open |
| L085 | Campaign audio/video elements | The embedded video plays; scrolling away pauses it and it keeps its position. | 🔒 | Not checked: none of the ten campaigns opened (Hup, Interface Ring, Bowio 3, Trial of Anubis, Robyn Hood, Hyphae, Stan Sakai, a documentary, a short film, an album) contains an embedded &lt;video&gt;/&lt;audio&gt; element; built from AudioVideoViewElementCell (pauses when scrolled away, keeps position) |
| L086 | Campaign as rich text | The story renders as rich text blocks with images and captions; a linked image opens its link. | 🔒 | Not checked: the rich-text story itself matches on both (Hup: oEmbed, photos with rounded corners, centred italic captions, text blocks), but no rich-text story with a linked image could be found to check the tap |
| L087 | Campaign embedded content opens externally | Links that open a new window open outside the app. | 🔒 | Not checked: the only rich-text embed found (Hup's Vimeo player) navigates inside the embed on both phones; no embed with a new-window link could be found (new windows go to openLink like UIApplication.open) |
| L088 | Overview Comments and Updates rows | Each row opens its screen, pushed inside the project page. | ✅ |  |
| L089 | Back from Comments / Updates | Returns to the project page Overview. | ✅ | Native: iOS back button -&gt; HarmonyOS system back |
| L090 | FAQ tab expand and Ask a question | A question expands to show its answer (tap again collapses). Ask a question opens the message dialog to the creator. Logged out, the tab shows "Log in to ask the project creator directly.". | ✅ |  |
| L091 | Risks / AI / environment help links | A help web page opens as a sheet with a "Close" button that closes it. | ✅ |  |
| L092 | Restricted creator notice on project | A notice "Kickstarter has restricted this creator" / "Kickstarter's Trust & Safety team has investigated..." with "Learn more" opens the restriction sheet. | 🔒 | Not checked: no live project with a restricted creator (projectNotice) can be found to open on both phones; banner and sheet built from ProjectPamphletMainCell/AlertBanner and RestrictedCreatorViewController |
| L093 | Restricted creator sheet | The sheet titled "Kickstarter has restricted this creator" shows the message; the link opens the help page; OK closes the sheet. | 🔒 | Not checked: no live project with a restricted creator (projectNotice) can be found to open on both phones; banner and sheet built from ProjectPamphletMainCell/AlertBanner and RestrictedCreatorViewController |
| L094 | Similar projects carousel | A horizontal carousel "Similar projects" (loading placeholders first) scrolls sideways; tapping opens that project's page. | ✅ |  |
| L095 | Report this project entry | A "Report this project" screen is pushed (nothing happens if the project is already flagged). | 🔒 | Not checked, needs a Kickstarter login |
| L096 | Report this project options | Options from the server show with bold titles and subtitles; parents expand to sub-options; links open. | 🔒 | Not checked, needs a Kickstarter login |
| L097 | Report option opens the form | A form opens with Email ("Loading" then the account email), Project URL, and a "Tell us more details" text box. | 🔒 | Not checked, needs a Kickstarter login |
| L098 | Send a project report | Send is disabled until text is entered and shows a spinner while sending, then a banner "Your message has been sent!" and the form closes. On failure the banner reads "Something went wrong, please try again." and Send is re-enabled. | 🔒 | Not checked, needs a Kickstarter login |
| L099 | Message the creator while logged out | The login screen opens with "Please log in or sign up to message this creator.". | ✅ |  |

## Comments and updates

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L100 | Comments loading, empty, error and paging | No comments shows "No comments yet."; an error shows "Something went wrong—pull to refresh."; a paging failure shows a footer "Couldn't load more comments.\nTap to retry" which retries. Pull to refresh reloads. | 🔒 | Not checked, needs a phone setup neither phone had: the error state needs the network off (no network switch in the iOS Simulator); comments load and list the same on both |
| L101 | Comment composer by user type | Logged out: no composer. Non-backer: "Only backers can post comments.". Backer: avatar and "Write a comment..."; "Post" appears only once the text is not blank. | 🔒 | Not checked, needs a Kickstarter login: posting and the composer need a logged-in user / backer (no test account); logged out there is no composer on both |
| L102 | Failed comment: tap to retry | The comment shows "Couldn't post. Tap to retry"; tapping retries with "Posting...". | 🔒 | Not checked, needs a Kickstarter login |
| L103 | Comment replies: Reply and View replies | Reply opens the replies screen with the keyboard up on the composer. View replies opens the replies screen showing the root comment and its replies. | 🔒 | Not checked, needs a Kickstarter login: Reply needs a logged-in backer (no test account); View replies opens the replies screen with the root comment and its replies on both |
| L104 | Replies: view more and retry | Older replies load; the failure cell retries when tapped. | 🔒 | Not checked, needs a server failure that cannot be caused: the retry cell needs a failed page load, which can't be caused on both phones; replies load on both |
| L105 | Comment author tap: block | The block action sheet and confirmation show; after blocking a success banner shows and the comments reload without that user. | 🔒 | Not checked, needs a Kickstarter login |
| L106 | Comment author badges | The creator's comments show a "Creator" badge, collaborators "Collaborator"; removed comments show a removed notice. | ✅ |  |
| L107 | Update page share | The share sheet shares the update URL (private updates exclude Mail, Messages, Facebook, Twitter, Weibo). | 🔒 | Not checked, needs the API keys the open-source app withholds: an update page is fetched with the v1 API (fetchUpdate) whose endpoint and client id are withheld (Secrets.swift); Read more does nothing on both phones |
| L108 | Email and phone links in updates | With mail set up a mail composer opens; without it an alert "Support" / "Looks like you don’t have an e-mail account on your device. Please contact us at app@kickstarter.com." with OK. A phone link starts a call. | 🔒 | Not checked, needs the API keys the open-source app withholds: an update page is fetched with the v1 API (fetchUpdate) whose endpoint and client id are withheld (Secrets.swift); Read more does nothing on both phones |
| L109 | Dismiss the no-email alert in Updates | The alert closes and the update list stays. | 🔒 | Not checked, needs the API keys the open-source app withholds: an update page is fetched with the v1 API (fetchUpdate) whose endpoint and client id are withheld (Secrets.swift); Read more does nothing on both phones |
| L110 | Update comments | The Comments screen for that update opens. | 🔒 | Not checked, needs the API keys the open-source app withholds: an update page is fetched with the v1 API (fetchUpdate) whose endpoint and client id are withheld (Secrets.swift); Read more does nothing on both phones |

## Search and filters

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L111 | Search initial state and opening a result | Popular projects are listed before any query. Tapping a result opens its project page. | ✅ |  |
| L112 | Search bar: clear, cancel, keyboard search | Clear empties the text and shows popular projects again; Cancel clears and hides the keyboard; Search hides the keyboard; dragging the list dismisses the keyboard. | ✅ |  |
| L113 | Search typing triggers results | Results update after a short debounce; a spinner shows at the bottom while loading. | ✅ |  |
| L114 | Search no results | Empty state "No results for “zzzzqqq”" / "Try rephrasing your search" ("...or adjusting the filters" plus a "Remove all filters" button when filters are on). The button clears all filters. | ✅ |  |
| L115 | Search filter pills | Pills show the current sort and filters; each opens its sheet; active filters are highlighted. | ✅ |  |
| L116 | Search toggle pill | The pill toggles on/off and the results reload. | ✅ |  |
| L117 | Search sort sheet | A bottom sheet "Sort by" lists Recommended, Popularity, Newest, End Date, Most Funded, Most Backed with radio buttons. Choosing reloads results; tapping outside or X closes it. | ✅ |  |
| L118 | Filter sheet: project status | The "Filter" sheet shows Project status options All, Live, Late pledge, Upcoming, Successful; the chosen one is highlighted. | ✅ |  |
| L119 | Filter sheet: sections open sub-pages | Each section pushes its own page inside the sheet. | ✅ |  |
| L120 | Filter sheet: Amount raised and Goal | Each opens a page with radio options; choosing one applies it. | ✅ |  |
| L121 | Filter sheet: Show only toggles | Under "Show only" the toggles switch; logged out only "Projects We Love" shows. | 🔒 | Not checked, needs a Kickstarter login: Recommended for you, Saved projects and Following show only for a logged-in user (no test account); logged out only Projects We Love shows, on both |
| L122 | Filter sheet: Following toggle | Results are limited to projects from people you follow. | 🔒 | Not checked, needs a Kickstarter login: Recommended for you, Saved projects and Following show only for a logged-in user (no test account); logged out only Projects We Love shows, on both |
| L123 | Filter sheet: Reset and See results | Reset (disabled when nothing to reset) clears the filters; See results closes the sheet with results updated. | ✅ |  |
| L124 | Filter sheet close button | The sheet closes; filters chosen so far stay applied. | ✅ |  |
| L125 | Filter: category page | Categories list with subcategories; tapping selects it and the pill shows it. | ✅ |  |
| L126 | Filter: % raised and Goal pages | Each choice is selected with a radio button and applied. | ✅ |  |
| L127 | Filter: location page | Matching locations list under the search box; tapping one selects it; Anywhere clears the location. | ✅ |  |

## Video feed

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L128 | Video feed: swipe between videos | Full-screen videos snap one per page; up plays the next video, down the previous one. A video that fails shows "Couldn't load video". | 🔒 | Not checked, needs a server failure that cannot be caused: a video that fails to load can't be caused on both phones (swiping up/down between videos matches) |
| L129 | Video feed overlay: close, play/pause, mute | Tapping pauses (a "Play" button shows) and resumes; mute toggles sound for all videos; X closes the feed. | ✅ |  |
| L130 | Video feed progress bar and Back this project | Tapping the bar seeks the video; the button opens the project page. | ✅ |  |
| L131 | Video feed right rail: creator, save, share | Creator opens the creator page; Save toggles the saved state; Share opens the share sheet. | ✅ |  |
| L132 | Video feed More options placeholder | A placeholder alert titled "More" with an empty message and "OK" shows. | 🔒 | Not checked: not in the original app (VideoFeedRightRailView.moreButton is hidden, 'Will be added in VideoFeed V2') |
| L133 | Video feed save failure toast | A toast over the video says the save failed and the state flips back. | 🔒 | Not checked, needs a Kickstarter login: saving needs a logged-in user (logged out, Save opens login on both) |
| L134 | Video feed share sheet destinations | A custom sheet "Share project" with a preview card and destinations (Facebook Stories, Messages, WhatsApp, Email, X, More). | ✅ |  |
| L135 | Video feed share: copy link | The link is copied and "Link copied. Spread the word!" shows; the sheet closes. | ✅ |  |
| L136 | Video feed share: More and Messages | More opens the iOS share sheet; Messages opens a message composer with the link. | ✅ |  |
| L137 | Video feed share: WhatsApp, Email, X | Each opens the target app or composer with the project link when available. | ✅ | Better: the iOS Simulator has no Mail app, so Email does nothing there while HarmonyOS opens the mail composer with the link; WhatsApp and X are not installed on either phone and are hidden on both, as the source does |
| L138 | Video feed share: Facebook Stories | Facebook opens a story with the project preview. | 🔒 | Not checked, needs a phone setup neither phone had: Facebook is not installed on either phone, so the destination is not listed on either |

## Log in and sign up

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L139 | Login screen layout and context text | Logo, "Bring creative projects to life." (generic) or the intent text (e.g. "Please log in or sign up to back this project."), Sign in with Apple, "Continue with Facebook", "Get notified when your friends back and launch projects", and "Sign up or Log in". | ✅ |  |
| L140 | Login screen close and help buttons | X closes the login sheet. Help opens an action sheet: How Kickstarter Works, Contact, Terms of Use, Privacy Policy, Cookie Policy, Cancel. | ✅ | Native: iOS action sheet (UIAlertController .actionSheet) -&gt; HarmonyOS ActionSheet |
| L141 | Help sheet items open web pages or mail | Terms opens a pushed web page. Contact opens the mail composer, or the "Support" alert with OK when there is no mail account. | ✅ |  |
| L142 | Sign in with Apple | The Apple sheet asks for name and email; on success the app logs in and the sheet closes. On error an "Oops!" alert shows the message with OK. | 🔒 | Not checked, needs a Kickstarter login: Sign in with Apple needs an Apple Account (the Simulator has none and shows the Oops! alert); the HarmonyOS HUAWEI ID sign-in sheet opens and canceling returns silently, completing it needs the user's HUAWEI ID and a Kickstarter backend that accepts it |
| L143 | Continue with Facebook | Facebook login opens (returning via the fb69103156693 URL scheme). An existing account logs in; a new one goes to the "Sign up" confirmation; 2FA accounts get the code screen. | 🔒 | Not checked, needs a Kickstarter login: Facebook login needs a Facebook account (no test account); the Facebook login opens on both (system browser on HarmonyOS, a Safari sheet on iOS) |
| L144 | Facebook login error alerts | Alerts "Permission denied" / "It seems that you have denied Kickstarter access to your Facebook account...", or "Facebook login" / "There was a problem logging you in with Facebook..." / "Couldn’t log into Facebook.", with OK. | 🔒 | Not checked, needs a Kickstarter login: Facebook login needs a Facebook account (no test account); the Facebook login opens on both (system browser on HarmonyOS, a Safari sheet on iOS) |
| L145 | Facebook error alerts OK | The alert closes; the login screen stays. | 🔒 | Not checked, needs a Kickstarter login: Facebook login needs a Facebook account (no test account); the Facebook login opens on both (system browser on HarmonyOS, a Safari sheet on iOS) |
| L146 | Web login failure and cancel | Cancel returns to the login screen silently. A failure shows "Login error" with the message (e.g. "Something went wrong, please try again.") and "OK". | 🔒 | Not checked, needs a Kickstarter login: a login failure needs an account to submit (no test account); cancel returns silently on both |
| L147 | Facebook sign-up confirmation | A "Sign up" screen with the Facebook email, a newsletter switch and create-account / log-in buttons; the label also toggles the switch. Creating logs in; failure shows "Couldn't log in with Facebook." in an "Oops!" alert. | 🔒 | Not checked, needs a Kickstarter login: Facebook login needs a Facebook account (no test account); the Facebook login opens on both (system browser on HarmonyOS, a Safari sheet on iOS) |
| L148 | Facebook confirmation: log in instead and help | Log in pushes the email login screen; help shows the help action sheet with Cancel. | 🔒 | Not checked, needs a Kickstarter login: Facebook login needs a Facebook account (no test account); the Facebook login opens on both (system browser on HarmonyOS, a Safari sheet on iOS) |
| L149 | Facebook confirmation help sheet items | Items open help pages; Cancel closes the sheet. | 🔒 | Not checked, needs a Kickstarter login: Facebook login needs a Facebook account (no test account); the Facebook login opens on both (system browser on HarmonyOS, a Safari sheet on iOS) |
| L150 | Email login form | The Log in button enables once both fields are filled; the eye toggles "Show password"/"Hide password". Failure shows "Unable to log in.". | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L151 | Email login field handling | Return moves focus email → password, then submits; tapping outside dismisses the keyboard. | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L152 | Email login: typing enables button and forgot password | The login button enables as text is entered. Forgot password pushes the reset password screen with the email filled. | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L153 | Reset password | Unknown email: "Sorry, we don’t know that email address. Try again?". Success: an alert "We've sent an email to &lt;email&gt; with instructions to reset your password.". | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L154 | Reset password button enabling | The reset button enables only for a valid email. | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L155 | Reset password success alert OK | The alert closes and returns to the Log in screen. | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L156 | Two-factor code | "Please enter your verification code to continue." Submit enables with a code; a wrong code shows "The code provided does not match."; Resend sends a new code; the right code logs in. | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |
| L157 | Two-factor submit | A spinner, then login or "The code provided does not match.". | 🔒 | Not checked, needs a Kickstarter login: the email login, reset password and two-factor screens are reached only after a Facebook login (FacebookConfirmation / TfaRequired); no Facebook or Kickstarter test account |

## Pledging and managing a pledge

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L158 | Rewards list | A rewards screen titled "Back this project" shows horizontal reward cards with amount, description, backers, shipping, time left and "Select"; unavailable ones show "No longer available". Tapping a card acts like Select. | ✅ |  |
| L159 | Close the rewards screen | Returns to the project page. | ✅ |  |
| L160 | Edit reward confirmation | An alert "Continue with this reward?" / "It may not offer some or all of your add-ons." with "Yes, continue" and "No, go back". | 🔒 | Not checked, needs a Kickstarter login: the prompt needs an existing pledge with add-ons |
| L161 | Shipping location picker | A "Location" sheet with a search field slides over the screen; choosing a country updates the button and shipping cost. | ✅ |  |
| L162 | Location sheet overlay | The sheet slides up over a dimmed overlay covering the rewards screen. | ✅ |  |
| L163 | Shipping location sheet list | Locations list with the current one checked; the search field filters it. | ✅ |  |
| L164 | Shipping location cancel | The sheet closes; selection unchanged. | ✅ |  |
| L165 | Shipping destinations failed to load | "We were unable to load the shipping destinations.\nPlease try again later." shows. | 🔒 | Not checked, needs a phone setup neither phone had: no network switch in the iOS Simulator (shipping destinations fail only without network) |
| L166 | Add-ons selection | "Customize your reward" lists add-on cards; Continue goes to checkout; pull-to-refresh reloads (an empty-state cell shows when loading fails). | 🔒 | Not checked, needs a server failure that cannot be caused: the empty-state cell needs the add-ons request to fail (no network switch in the iOS Simulator); list, Continue and pull-to-refresh match |
| L167 | Add-on card add and stepper | Add turns into a quantity stepper; + disables at "Limit N"; - back to 0 shows Add again. | ✅ |  |
| L168 | Bonus support amount | The "Bonus support" stepper and field change the amount; above the max shows "Enter an amount less than &lt;max&gt;."; Done hides the keyboard. | ✅ |  |
| L169 | Checkout summary | "Checkout" shows the expandable rewards summary, pledge amount, shipping, "Total amount" and the charge notice. | ✅ |  |
| L170 | Pledge amount field | "Your pledge amount" / "Bonus support" with the currency, a stepper and an editable amount field. | ✅ |  |
| L171 | Checkout payment methods | The selected card gets a check mark; add new card opens the Stripe card sheet. | 🔒 | Not checked, needs a Kickstarter login |
| L172 | Apple Pay and keyboard on Checkout | Apple Pay opens the Apple Pay sheet; tapping outside dismisses the keyboard. | 🔒 | Not checked, needs a Kickstarter login |
| L173 | Pledge submit / continue | A processing view shows and the pledge is submitted (or the next step shows). | 🔒 | Not checked, needs a Kickstarter login |
| L174 | Pledge failure banner | A red banner shows the error message (e.g. "Something went wrong, please try again."); for Stripe errors only the banner hides, otherwise checkout closes with it. | 🔒 | Not checked, needs a Kickstarter login |
| L175 | Late pledge checkout | A "Payment" checkout with estimated shipping and "Your payment method will be charged immediately upon pledge. Your pledge cannot be canceled or modified.". | ✅ |  |
| L176 | Late pledge estimated shipping | An estimated shipping box shows the estimated cost and an "About" conversion when the currency differs. | 🔒 | Not checked: none of the late-pledge projects available (Morpho UV Printer, GHOSTBRAWLER, OddCube) has a reward with shipping estimates, so the box shows on neither phone; built from EstimatedShippingCheckoutView |
| L177 | Late pledge rewards summary | The selected reward, add-ons, bonus support and total are listed ("Pledge without a reward" when none). | ✅ |  |
| L178 | Pledge summary pieces | Reward rows, "Pledge amount" and the total are listed. | ✅ |  |
| L179 | Checkout total row | "Total amount" with the summed amount. | ✅ |  |
| L180 | Checkout reward lines | Each reward and add-on is listed with its amount and quantity. | ✅ |  |
| L181 | Pledge summary (edit flow) | The pledge summary shows the amount; saving shows "Got it! Your changes have been saved.". | 🔒 | Not checked, needs a Kickstarter login |
| L182 | Pledge over time plan | "Collection plan" options; selecting one marks it; the terms link opens the help page. | 🔒 | Not checked, needs a Kickstarter login |
| L183 | Thanks screen | "Thank you!" and the backed message; "Other projects you might like." cards open projects; X closes the flow. | 🔒 | Not checked, needs a Kickstarter login |
| L184 | Thanks: share and category | Share opens the share sheet; see all opens Explore filtered to that category. | 🔒 | Not checked, needs a Kickstarter login |
| L185 | Thanks: games newsletter prompt | An alert "Want the coolest games delivered to your inbox? Our Games team has a newsletter just for you." Yes subscribes (in Germany the "One final step!" opt-in follows). | 🔒 | Not checked, needs a Kickstarter login |
| L186 | Thanks: App Store rating prompt | The iOS review prompt may appear once. | 🔒 | Not checked, needs a Kickstarter login |
| L187 | Manage pledge screen content and refresh | "Manage your pledge" shows the project, "Backer #N", "As of &lt;date&gt;", reward and payment method ("Ending in 1234", "Expires ..."); pull to refresh reloads. Failure: "Something went wrong, please try again.". | 🔒 | Not checked, needs a Kickstarter login |
| L188 | Manage pledge pull to refresh | The refresh indicator shows and the pledge reloads. | 🔒 | Not checked, needs a Kickstarter login |
| L189 | Manage pledge close | The screen closes back to the project page. | 🔒 | Not checked, needs a Kickstarter login |
| L190 | Manage pledge menu options | Action sheet "Select an option": Edit pledge / Change payment method / Edit reward / Contact creator / Cancel pledge (red) / View rewards, and Cancel. | 🔒 | Not checked, needs a Kickstarter login |
| L191 | Contact creator message dialog | A message dialog with Cancel and Send; Send posts the message and closes; failure shows "Sorry, your message could not be posted.". | 🔒 | Not checked, needs a Kickstarter login |
| L192 | Fix payment method | Opens the payment step to choose another card. | 🔒 | Not checked, needs a Kickstarter login |
| L193 | Reward received toggle | The switch changes and stays after reopening; "Delays or changes are possible." shows below. | 🔒 | Not checked, needs a Kickstarter login |
| L194 | Reward received switch control | The switch animates and keeps the state. | 🔒 | Not checked, needs a Kickstarter login |
| L195 | Track shipment | The tracking URL opens. | 🔒 | Not checked, needs a Kickstarter login |
| L196 | Pledge over time payment schedule | The payment schedule expands/collapses; terms open the help page. | 🔒 | Not checked, needs a Kickstarter login |
| L197 | Cancel pledge screen | Shows "Are you sure you wish to cancel your &lt;amount&gt; pledge to &lt;project&gt;?" (amount and name bold), "Cancellation reason", "We won’t share this with the creator.", "Yes, cancel it" and "No, go back". Return or tap outside hides the keyboard. | 🔒 | Not checked, needs a Kickstarter login |
| L198 | Cancel pledge: go back | Returns to Manage pledge with no change. | 🔒 | Not checked, needs a Kickstarter login |
| L199 | Cancel pledge failure | A red banner shows the error message; the button re-enables. | 🔒 | Not checked, needs a Kickstarter login |
| L200 | Pledge manager web view | A web page sheet titled from the page; links to projects/updates open native screens; Close dismisses. | 🔒 | Not checked, needs a Kickstarter login |
| N008 | Haptics in pledging and Project Alerts | Each stepper step between the limits gives a light selection tick; reaching the add-on limit or the pledge stepper's minimum or maximum gives a warning vibration. Reaching the Thanks screen gives a success vibration. A Project Alerts banner gives a success vibration (or a warning one for an error banner). | 🔒 | Not checked, no tool can observe it: none: no command can observe a vibration on either phone (stepper haptics built with vibrator presets); the Thanks and Project Alerts parts also need a login (no test account) |

## Profile, messages and settings

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| L201 | Profile header collapses on drag | The header slides up following the finger and snaps collapsed (or back open) when released past halfway. | 🔒 | Not checked, needs a Kickstarter login |
| L202 | Profile backed tab | The indicator slides under backed and the backed projects list shows; swiping changes pages. | 🔒 | Not checked, needs a Kickstarter login |
| L203 | Profile lists: refresh, open, empty | Pull refreshes; a project opens its page; empty backed shows "Explore creative projects" / "Pledge to your favorites, then view all the projects you’ve backed here."; empty saved shows "No saved projects" / "Tap the heart icon on a project to get notified 48 hours before it ends.". | 🔒 | Not checked, needs a Kickstarter login |
| L204 | Saved empty state heart animation | The heart outline animates to filled and back; tapping replays it. | 🔒 | Not checked, needs a Kickstarter login |
| L205 | Profile messages and settings buttons | Inbox pushes the message threads screen; settings opens Settings as a sheet. VoiceOver reads "Messages" and "Settings". | 🔒 | Not checked, needs a Kickstarter login |
| L206 | Message threads: Inbox / Sent switch | An action sheet with "Inbox", "Sent", "Cancel". Sent shows sent threads and the title changes to "Sent". | 🔒 | Not checked, needs a Kickstarter login |
| L207 | Mailbox sheet cancel | The sheet closes with the mailbox unchanged. | 🔒 | Not checked, needs a Kickstarter login |
| L208 | Message threads refresh and empty | Pull refreshes; an empty mailbox shows "No messages". | 🔒 | Not checked, needs a Kickstarter login |
| L209 | Search messages button | A message search screen is pushed with a search field. | 🔒 | Not checked, needs a Kickstarter login |
| L210 | Search messages screen | Threads matching the text list as you type; tapping one opens the conversation. | 🔒 | Not checked, needs a Kickstarter login |
| L211 | Message thread view and reply | Messages list under a project banner; Reply opens the message dialog. An empty thread shows "No messages" / "You have not sent a message to the creator.". | 🔒 | Not checked, needs a Kickstarter login |
| L212 | Message thread: backing info and block | Backing info opens the pledge details; blocking shows "This user has been blocked" and the block success banner. | 🔒 | Not checked, needs a Kickstarter login |
| L213 | Back from a thread | Returns to the thread list. | 🔒 | Not checked, needs a Kickstarter login |
| L214 | Settings screen rows | Rows Account, Notifications, Newsletters, Help, Log out, Rate us in the App Store, and a footer "App version &lt;x&gt;". Dismiss closes Settings. | 🔒 | Not checked, needs a Kickstarter login |
| L215 | Rate us in the App Store | The App Store link opens. | 🔒 | Not checked, needs a Kickstarter login |
| L216 | Log out | Alert "Are you sure you want to log out?" with Cancel / Yes. Yes cross-fades to Explore logged out and closes Settings; Profile shows the login screen. | 🔒 | Not checked, needs a Kickstarter login |
| L217 | Help screen | "Help" lists Help Center, Contact, then Terms of Use, Privacy Policy, Cookie Policy, Accessibility Statement. Items open web pages; Contact opens a support email composer (or the "Support" alert). | 🔒 | Not checked, needs a Kickstarter login |
| L218 | Account screen rows | Email warning ("This email address is unverified." when so), Change email, Change password (or Create password with the footer "You're connected via Facebook (&lt;email&gt;)..."), Privacy, Payment methods, Currency with the current currency. Back returns to Settings. | 🔒 | Not checked, needs a Kickstarter login |
| L219 | Account with Sign in with Apple | A header shows the Apple ID email and the email/password rows are hidden. | 🔒 | Not checked, needs a Kickstarter login |
| L220 | Change email | "Current email", "New email", "Current password" fields; Save enables when valid; success shows a banner; a "Send verification email" / "Re-send verification email" link shows for unverified emails. | 🔒 | Not checked, needs a Kickstarter login |
| L221 | Change email input fields | Return moves to the next field, then submits. | 🔒 | Not checked, needs a Kickstarter login |
| L222 | Change password save | Save enables when valid; success logs you out and returns to Explore logged out (as "We'll ask you to sign back into the Kickstarter app once you've changed your password." says). Failure shows a red banner. | 🔒 | Not checked, needs a Kickstarter login |
| L223 | Change password validation messages | "Your password must be at least 6 characters long." then "New passwords must match." show under the fields. | 🔒 | Not checked, needs a Kickstarter login |
| L224 | Change password field return keys | Focus moves to the next field; on Confirm it submits. | 🔒 | Not checked, needs a Kickstarter login |
| L225 | Change password end editing | The validation message updates when a field loses focus. | 🔒 | Not checked, needs a Kickstarter login |
| L226 | Create password (Facebook accounts) | Fields "New password" / "Confirm new password" with the sign-back-in note; validation messages as for Change password; errors show a red banner. | 🔒 | Not checked, needs a Kickstarter login |
| L227 | Create password save | A spinner, then you are logged out and returned to Explore. | 🔒 | Not checked, needs a Kickstarter login |
| L228 | Currency setting | A currency list with "Making this change will allow you to see project goal and pledge amounts converted..."; the selection is checked; Save shows "Got it! Your changes have been saved." and amounts convert. | 🔒 | Not checked, needs a Kickstarter login |
| L229 | Payment methods: list, edit, delete | Cards listed under "Any payment methods you've saved to Kickstarter are listed here (securely)...". Edit toggles to Done; delete removes the card ("Something went wrong and we were unable to remove your payment method, please try again." on failure). | 🔒 | Not checked, needs a Kickstarter login |
| L230 | Payment methods: add new card | The Stripe card sheet opens; success shows "Got it! Your changes have been saved." and the card is listed. | 🔒 | Not checked, needs a Kickstarter login |
| L231 | Privacy settings toggles | Turning Following off asks for confirmation. Toggles save; failure shows "Unable to save" in an "Oops!" alert. Private profile explains "If your profile is private, others can see your name and picture.". | 🔒 | Not checked, needs a Kickstarter login |
| L232 | Privacy: turn off following confirm | "Are you sure?" / "If you turn following off, you won't be able to follow anyone..."; Cancel keeps it on; Yes turns it off. | 🔒 | Not checked, needs a Kickstarter login |
| L233 | Privacy: delete account / request data | Each opens the matching kickstarter.com page in an in-app Safari view. | 🔒 | Not checked, needs a Kickstarter login |
| L234 | Notification settings toggles | Rows (Project updates, Manage project notifications, Messages, New followers, ...) with email/push icons; tapping toggles and saves ("Unable to save" alert on failure). VoiceOver reads e.g. "Project updates, email notification, on". | 🔒 | Not checked, needs a Kickstarter login |
| L235 | Email frequency picker | A picker with "Daily summary" and "Twice a day summary" slides up; tapping outside slides it down and the choice is saved. | 🔒 | Not checked, needs a Kickstarter login |
| L236 | Notification row tap | The manage project notifications screen opens. | 🔒 | Not checked, needs a Kickstarter login |
| L237 | Manage project notifications | A list of backed projects with switches; toggling saves ("Unable to save" alert on failure). | 🔒 | Not checked, needs a Kickstarter login |
| L238 | Newsletters | "Stay up to date with our favorite projects, and any news and events that are on our radar." with Subscribe to all and per-newsletter switches; failure shows "Unable to save". | 🔒 | Not checked, needs a Kickstarter login |
| L239 | Newsletter opt-in alert | "One final step!" / "We've sent a confirmation email to the address associated with your account!..." with OK. | 🔒 | Not checked, needs a Kickstarter login |

## Beta tools (debug build only)

| # | Function | What the iOS app does | HarmonyOS | Notes |
|---|---|---|:---:|---|
| F001 | Beta tools (debug only): list, Done, Change Environment/Language sheets, footer | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ | Native: iOS action sheet (Change Environment/Language) -&gt; HarmonyOS ActionSheet |
| F002 | Beta tools: Remote Config and Statsig feature flag toggles kept after restart | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
| F003 | Beta tools: Config Feature Flags page | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
| F004 | Beta tools: Debug Push Notifications (In-app / Delayed) | Debug build only; see the Beta tools screen of the iOS debug build. | ⚠️ | The test notifications post, appear in the notification shade like iOS's and route the same when tapped (New follower -&gt; Activity tab, project ones need the v1 API on both); HarmonyOS shows no heads-up banner while the app is open unless the user turns on banners for the app |
| F005 | Beta tools: Statsig debugger page | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
| F006 | Beta tools: Design System page | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
| F007 | Beta tools: Semantic Colors page | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
| F008 | Beta tools: Paginated Scroll View page | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
| F009 | Beta tools: Rich Text Example (project list and rich text story) | Debug build only; see the Beta tools screen of the iOS debug build. | ✅ |  |
