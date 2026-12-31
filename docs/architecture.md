# Architecture

## Goals

- A chat UI any Flutter app can drop in: `TinodeChat(config: …)` below a `MaterialApp`, nothing else.
- Business logic fully separate from widgets, so it can be tested without Flutter and later moved
  into its own package (as Stream and Flyer do with their `*_core` packages).
- Small, cheap rebuilds: a state change rebuilds only the widgets that show it.

## Layout

One package, organised **by feature first, then by layer** (see Andrea Bizzotto's
[feature-first layout](https://codewithandrea.com/articles/flutter-project-structure/)), following
the [Dart package layout](https://dart.dev/tools/pub/package-layout): everything lives in `lib/src/`,
and `lib/tinode_flutter_chat.dart` exports the small public API with `show` lists.

```
lib/
  tinode_flutter_chat.dart        public API (barrel), `export … show` only
  src/
    app/                          composition root
      domain/                     HomeTab
      application/                createTinodeContainer()
      presentation/               TinodeChat, TinodeCalls and TinodeAppearance (public),
                                  SessionGate, AuthNavigator, ChatNavigator, ShellScope; home/:
                                  HomeScreen, the floating HomeTabBar and its unread badge
    appearance/                   the palette and theme the user picks on this device
      domain/                     StoredAppearance
      data/                       AppearanceStorage (a JSON file in the app's support directory)
      presentation/               AppearanceScope, the appearance screen: preview, swatches,
                                  theme switch, reset
    settings/                     the settings tab
      presentation/               settings screen, profile, online status and log-out tiles
    session/                      connecting and logging in
      data/                       TinodeSession interface + ClientTinodeSession
      domain/                     TinodeCredentials, TinodeChatFeatures, TinodeAuthMode (public),
                                  PasswordResetState, LoginProblem
      application/                providers: session, credentials, login, sign-up, password reset
      presentation/               login screen, its plain default and the host's builder, sign-up
                                  and password reset forms, connecting and error views
    chats/                        chat list and open chats
      domain/                     ChatSummary, ChatListState, ChatMessage, ChatState, CallRecord,
                                  ChatMembers, ChatMember, MessageReceipt, MessageSender,
                                  TypingMembers, ChatExit, MessageReveal, MessageListLayout, the
                                  MessageSound interface
      data/                       deviceMessageSound: JustAudioMessageSound (just_audio),
                                  SystemMessageSound (dart:ffi, iOS), NoMessageSound
      application/                providers: chat list, chat, send, members, typing, chat actions,
                                  requested chat, the sound of a message
      presentation/chat_list/     list screen and its tile parts, the account menu
      presentation/chat/          chat screen, message list, bubbles, reveal highlight, composer
      presentation/chat_info/     chat info screen: members, delete, leave
    offline/                      the cache, the call log, catching up, the outbox and pruning
      domain/                     SeqRanges, OutgoingMessage, outbox events, merge and retry rules,
                                  CallPage and CallKey, TinodeCacheLimits (public)
      data/                       ChatDatabase (drift, v5; message search in chat_search.drift),
                                  ChatStore, CallLogDatabase (drift, v2), CallLog,
                                  ChatStoreOpener, ChatSession, CachedTinodeSession
      application/                chatStoreOpener, tinodeCacheLimits
    search/                       message search over the cache
      domain/                     messageMatch, FoundMessage, MessageSnippet, FoundSender,
                                  MessageSearchState
      application/                MessageSearchController(topic), foundSender
      presentation/               message search screen, field, results and tiles, the chat's
                                  search button
    new_chat/                     finding people and starting chats (the chat list's search)
      domain/                     findQuery, SearchResult, FindState, NewGroup
      application/                FindController(scope), NewGroupController, AddToGroupController
      presentation/               search, new group and add to group screens, the chat list's
                                  new chat button
    attachments/                  sending and showing images, videos, files and recordings
      domain/                     MessageAttachment, OutgoingAttachment, PickedFile, LocalFile,
                                  FileDownloadState, ProgressThrottle, imageSizeOf,
                                  TinodeAttachmentLimits, AttachmentProgress, CompressedMedia,
                                  VideoInfo, CameraCapture
      data/                       FileStore (IoFileStore, MemoryFileStore), FileStoreOpener,
                                  AttachmentPicker (image_picker, file_picker), FileOpener
                                  (open_filex), MediaCompressor (v_video_compressor,
                                  flutter_image_compress), GallerySaver (gal)
      application/                attachmentFile, FileDownloadController,
                                  AttachmentProgressController, stagedFile, AvatarPhotoPreparer,
                                  fileStoreOpener,
                                  attachmentPicker, fileOpener, mediaCompressor, gallerySaver,
                                  tinodeAttachmentLimits
      presentation/               image, video and file bubbles, image viewer, video player,
                                  in-app camera (CamerAwesome), attach sheet, preview screen,
                                  outgoing attachment view, progress ring and overlay
    voice/                        recording and playing voice messages
      domain/                     VoiceNote, voicePreviewOf, voiceBars, liveBarOf, VoiceRecorderState,
                                  VoicePlayback, VoiceSource, VoiceFailure, the VoiceRecorder
                                  and VoicePlayer interfaces
      data/                       RecordVoiceRecorder (record), JustAudioVoicePlayer (just_audio)
      application/                VoiceRecorderController(topic), VoicePlaybackController,
                                  voiceRecorderFactory, voicePlayerFactory
      presentation/               voice bubble, play button, waveform, recording panel, live waveform
    calls/                        1:1 voice and video calls
      domain/                     ActiveCall, CallInvite, CallFailure, the CallMedia and
                                  SystemCalls interfaces, SystemCall, SystemCallTexts,
                                  CallHistory, CallHistoryEntry, CallWindow, CallMatches,
                                  CallSearchState, CallerNames
      data/                       WebRtcCallMedia (flutter_webrtc), CallKitSystemCalls
                                  (flutter_callkit_incoming), NoSystemCalls, systemCallId, the
                                  background hang-up
      application/                CallController, CallResources, CallMinimized, callsAvailable,
                                  callMediaFactory, systemCalls, SystemCallInbox,
                                  handleCallPush, callerNames,
                                  CallHistoryController, CallSearchController, CallLogReader
      presentation/               call layer, ringing, voice and video call screens, call bar,
                                  backdrop, avatar rings, round call buttons, systemCallTextsOf;
                                  history/: the calls tab; call_search/: the call search
    profile/                      the user's own profile and account
      domain/                     MyProfile
      application/                ProfileController, saving, photo, password, deleting the account
      presentation/               profile and password screens
    push/                         push notifications; the host owns the push service
      domain/                     TinodePushNames
      data/                       storedPushNames, AppPushPort and relayToApp (the push relay)
      application/                PushTokenController, PushRegistration, PushRelay,
                                  handleMessagePush, cachedPushNames
    shared/                       used by several features
      domain/                     ValueObject, ChatFailure, TinodeScreen
      application/                BuildLifetime
      presentation/               theme, strings, time format, error view, LoadMoreRow, PhotoRow,
                                  sheets (showChatSheet, ChatSheet, ChatSheetAction,
                                  ConfirmSheet),
                                  notices (ChatNotices, ChatNotice),
                                  progress button, glass (GlassSurface, GlassIconButton,
                                  EdgeFade, GlassBelow), app bar (TinodeAppBar, GlassScaffold,
                                  AppBarBuilderScope), skeletons (SkeletonShimmer,
                                  SkeletonBone), sliding segments, settings sections
                                  and tiles
```

A feature is something the user *does* (connect, chat), not a screen. New work goes into an
existing feature when it shares its state, otherwise into a new folder with the same four layers.

## Layers

| Layer | Holds | May import | Must not import |
|-------|-------|------------|-----------------|
| `domain` | Immutable models and pure rules (merging, counters) | Dart, `collection`, `meta`, `tinode_dart_client` models, `webrtc_interface` types | Flutter, Riverpod, other layers |
| `data` | Talking to the outside world: the server, the OS's network reports, WebRTC, the local cache and files | `domain`, `tinode_dart_client`, `web_socket`, `drift`, `crypto`, `mime`, platform plugins behind an interface (`connectivity_plus`, `flutter_webrtc`, `flutter_callkit_incoming`, `drift_flutter`, `path_provider`, `image_picker`, `file_picker`, `open_filex`, `record`, `just_audio`), and `dart:ffi` for the system sound of iOS | Flutter itself, Riverpod, `application`, `presentation` |
| `application` | Riverpod providers: state, use cases, the glue between data and UI | `domain`, `data`, `riverpod`, `riverpod_annotation` | Flutter, `flutter_riverpod`, `presentation` |
| `presentation` | Widgets only | `domain`, `application`, Flutter, `flutter_riverpod`, `super_sliver_list` | `data` (except the composition root in `app/`) |

Two of these are deliberate stretches. A plugin is Flutter code, but `data` may wrap one behind a
Dart interface (`NetworkMonitor`, `CallMedia`, `SystemCalls`) as long as the file imports no
`package:flutter/`;
tests swap in a fake through a provider. And `domain` may use `webrtc_interface`, which is pure
Dart with no dependencies, so a call's `MediaStream` can travel from `data` to the widgets without
casts; only `presentation` draws it.

`test/architecture/layer_imports_test.dart` fails the build when a file breaks these rules, and
`build.yaml` only runs the provider generator on `application/` folders. Business logic in a widget
file is a review blocker: if a widget needs a computed value, add it to a domain model or a
provider.

## The container

`TinodeChat` owns its own `ProviderContainer` (built by `createTinodeContainer`) and exposes it with
`UncontrolledProviderScope`:

- The host app needs no `ProviderScope`. If it has one, our providers don't mix with its own.
- The session lives exactly as long as the widget: removing `TinodeChat` disposes the container,
  which closes the connection.
- The container overrides the inputs: `tinodeConfigProvider`, `initialCredentialsProvider`,
  `tinodeChatFeaturesProvider`, `tinodeCacheLimitsProvider`, `systemCallTextsProvider` (from the
  host's strings) and, in tests, `sessionConnectorProvider`, `sessionRestorerProvider`,
  `chatStoreOpenerProvider` (`MemoryChatStoreOpener`), `networkMonitorProvider`,
  `callMediaFactoryProvider`, `systemCallsProvider`, `voiceRecorderFactoryProvider` and
  `voicePlayerFactoryProvider`.
- Automatic retry is off for the whole container. Retrying a rejected login or a failed connect
  would hide errors the user has to act on, so every retry is a button.
- `config`, `credentials`, `features` and `cacheLimits` are read once. To switch server or user, give `TinodeChat` a new `Key`.
  `pushToken` is read on every build and handed to `PushTokenController`.

Host-provided builders and widgets (`TinodeChat.bubbleBuilder`, `TinodeChat.loginBuilder`,
`TinodeChat.loginHeader`, `TinodeChat.appearanceExtra`) run inside the chat's own container, so
they can't watch the host's providers. They get plain data instead (`TinodeBubble`,
`TinodeLoginView`) through inherited widgets (`BubbleBuilderScope`, `LoginBuilderScope`,
`LoginHeaderScope`, `AppearanceScope`), never a provider. A builder that needs host state reads it from the widget tree above
`TinodeChat`.

`TinodeChat.appearance` (a `TinodeAppearance`) is host state the other way round: the host
loads it, builds its `MaterialApp` themes from it, and passes it in; the Appearance screen
changes it through `AppearanceScope` (an `InheritedNotifier`), and the host rebuilds. It is
saved per device, for every user, so it lives outside the per-user container and cache.
`tabBar` is read once, through `ShellScope`.

## Widget tree

```
TinodeChat                      owns the container
└ UncontrolledProviderScope
  └ TinodeChatStringsScope      host strings, or the locale's
    └ BubbleBuilderScope        host bubble builder
      └ LoginHeaderScope        host login header
       └ LoginBuilderScope      host login builder
        └ ShellScope            host tabBar
         └ AppearanceScope      host appearance and appearanceExtra
          └ ChatThemeScope      adds TinodeChatTheme.fallback when the host has none
          └ SessionGate             watches the session phase only
            ├ ConnectingView        with credentials, and no chats kept on the device
            ├ AuthNavigator         nested Navigator, only while nobody is logged in
            │ ├ LoginScreen         first route: the mode, and in a Scaffold the host's
            │ │                     loginBuilder or DefaultLogin, around LoginForm
            │ │                     (ForgotPasswordLink) or SignUpForm
            │ ├ ConfirmEmailScreen  pushed by either form
            │ └ PasswordResetScreen
            ├ SessionErrorView      "Reconnect"
            └ ChatNavigator         nested Navigator, only while logged in
              ├ HomeScreen          first route with the tab bar: a lazy IndexedStack of
              │                     ChatListScreen, CallsScreen and SettingsScreen (hidden tabs'
              │                     tickers and focus off) under the floating HomeTabBar
              ├ ChatListScreen      first route without it; ChatListHeader (AccountMenuButton
              │                     without the tab bar, compose, ChatSearchField), ChatListTile
              │                     rows, NewChatButton
              ├ ProfileScreen       pushed from settings or the account menu; ChangePasswordScreen
              │                     over it
              ├ AppearanceScreen    pushed from settings or the account menu
              ├ FindPeopleScreen    pushed by NewChatButton or the header's compose
              ├ ChatSearchScreen    pushed by ChatSearchField
              ├ CallSearchScreen    pushed by CallSearchField, under the calls tab's title
              ├ NewGroupScreen      pushed from the search
              ├ ChatScreen(topic)   pushed per chat (route `ChatScreen.routeName`): ChatWallpaper,
              │                     MessageList scrolling under the glass ChatHeader (back
              │                     with the other chats' unread count, the photo and name
              │                     pill, MessageSearchButton and CallButtons on one glass
              │                     island) and the ComposerDock, padded by their heights
              ├ MessageSearchScreen pushed by MessageSearchButton, over its chat
              ├ ChatInfoScreen      pushed by tapping the chat's title; EditGroupScreen and
              │                     AddToGroupScreen over it
              ├ CallLayer           over the routes: IncomingCallView or CallView
              └ ReconnectingBanner  below the routes, while the link is restored
```

`SessionGate` sits **above** the nested navigator on purpose. Riverpod 3 pauses consumers on routes
covered by another route (via `TickerMode`), so a gate inside the navigator would not notice a lost
connection while a chat is open. Placed above, losing the session removes the navigator and every
chat route with it. `AuthNavigator` gets the same treatment: signing up logs in, which swaps it
for the chat's navigator with the login screen inside it. `CallLayer` sits beside the routes in a `Stack` for the same reason: an
incoming call must show whichever chat is open, and system back does nothing during a call.

## Session lifecycle

```
connecting ── token of the last user ─► loggedIn        offline start: cache now, login later
connecting ── no credentials ─────────► awaitingLogin ── login() ──► loggedIn
awaitingLogin ── signUp() ────────────► loggedIn        the new user, as after a login
awaitingLogin ── signUp(email) ───────► awaitingLogin   the server mails a code to confirm it
awaitingLogin ── login(codes:) ───────► loggedIn        the email confirmed with that code
connecting ── credentials accepted ───► loggedIn
connecting ── token rejected (401) ───► awaitingLogin(lastFailure)
connecting ── unreachable ────────────► failed
loggedIn   ── socket drops ───────────► loggedIn        the client reconnects; banner meanwhile
loggedIn   ── Disconnected(401) ──────► awaitingLogin   token forgotten, cache kept
loggedIn   ── Disconnected(300) ──────► awaitingLogin   email unconfirmed: token forgotten, cache kept
loggedIn   ── Disconnected(404) ──────► awaitingLogin   the user is gone: cache deleted
loggedIn   ── logout() ───────────────► awaitingLogin   cache deleted, credentials forgotten
loggedIn   ── deleteAccount() ────────► awaitingLogin   the user deleted on the server, then as logout()
loggedIn   ── Disconnected(other) ────► failed
failed     ── reconnect() ────────────► connecting      old session closed, token login
```

**The first screen comes from what the device knows, never from the network.** Without credentials
the gate shows the login screen from the first frame, also while the session above is connecting or
has failed (`sessionPhaseProvider`), and the forms wait for the connection
(`SessionController.awaitLogin`, which tries again after a failure). With credentials, a session that
connects or fails never shows the login screen: only a refused login, a logout or a deleted account
does. What only the server tells, such as whether it needs an email, reaches the form once connected.

- `SessionController` (keepAlive `AsyncNotifier<SessionState>`) holds it. `SessionState` is sealed:
  `SessionAwaitingLogin(session, lastFailure)` or `SessionLoggedIn(session, login)`. Loading means
  connecting, an error means failed. `SessionPhase.of` names that, and `sessionPhaseProvider` turns
  it into the gate's four screens.
- `CredentialsController` remembers what to log in with. After any login it holds the session
  token, so a reconnect never needs the password.
- **Per-user cache.** After a login the controller opens that user's cache
  (`ChatStoreOpener.open(server, userId)`, one SQLite file each), remembers them as the server's
  last user and wraps the session in a `CachedTinodeSession`. A failed open falls back to a cache in
  memory, so the chat still works online.
- **Offline start.** With a token and a remembered user for the server, the controller opens their
  cache and starts the session with `TinodeClient.restore`, which connects and logs in in the
  background. The state is `SessionLoggedIn` at once, with `login` null until the server answers;
  a token of another user rebuilds on that user's cache, a refused one goes to the login screen.
  A password login always connects first.
- **Logout** (`logout()`, the chat list's menu, `TinodeChatController.logOut`) closes the session,
  deletes the cache and forgets the credentials; `onLoggedOut` tells the host, also after a 401.
  **Deleting the account** (the profile screen) deletes the user on the server first, then ends the
  same way. Either way the session's own disconnect is expected, so it doesn't show as a failure.
- **Sign-up and password reset** run on the session that awaits login. `signUp()` creates the
  account and logs in as the new user, so `onLoggedIn` hands the host its token like any login.
  `PasswordResetController` emails a code and sets the new password with it; it doesn't log in.
  Tinode doesn't tell its shortest login and password, so the sign-up and change password forms
  check the host's (`TinodeChatFeatures.minLoginLength`, `allowsNewPassword`) before sending; the
  reset doesn't yet.
  The login screen links to each only where it is offered (`signUpOffered`,
  `passwordResetOffered`): the host's `TinodeChatFeatures`, and for the reset by default the
  server requiring an email, the sign that it sends email.
- **Email confirmation.** Where the server requires an email (`signUpNeedsEmail`, from
  `ServerInfo.requiredCredentials`) the sign-up form makes it mandatory, elsewhere optional. With
  an email the server creates the account but keeps it from logging in until the mailed code
  comes back: `signUp()` and `login()` throw `CredentialsRequiredException`, which
  `SignUpController` and `LoginController` turn into a `true` result, and the form pushes
  `ConfirmEmailScreen`, which logs in with the password and the code
  (`ConfirmEmailController`). The password stays in that route only, never in a provider.
- A dropped socket is the client's business: it reconnects with backoff, logs in with the token
  and re-attaches topics. `SessionController` follows `TinodeSession.statusChanges` and acts only
  on two cases: `Connected(login:)` (the client logged in again, so the renewed token replaces the
  remembered one and `onLoggedIn` fires) and `Disconnected`, which is final. `ReconnectingController`
  drives the banner.
- **Background:** `TinodeChat` forwards `AppLifecycleListener` hide/show to `BackgroundPolicy`.
  After `backgroundGrace` (15 s) hidden it suspends the session; push notifications cover the time
  after that. During a call it doesn't: `CallController` tells it a call is running
  (`keepOpen`), and the grace starts when the call ends. A call that begins while the session is
  suspended, accepted on the system call screen, resumes it; `wake()` resumes it for one grace,
  e.g. to hang up a call declined there. Showing the app cancels the timer and resumes, which
  also probes a socket that stayed open but may have died while the phone slept. A push doesn't
  resume it (see **Push fetch**); `holdOpen` only keeps a session open past its grace while it
  fetches one. The policy's state says whether the app is on screen.
- **Started in the background:** iOS starts a closed app for a push. Flutter then gets no lifecycle
  state, so `TinodeChat` takes only a resumed app for one on screen (`startsOnScreen`), and
  `SessionController` waits to open anything until the app is shown or a call wakes it
  (`BackgroundPolicy.mayConnect`). No frame is drawn there: what must run without a screen, like
  `CallController`, is listened to by `TinodeChat` itself.
- **Network hints:** `NetworkMonitor` (data, over `connectivity_plus`: OS callbacks, no polling)
  reports network changes to `NetworkPolicy`. After 1 s of quiet (`networkSettle`) it probes a
  connected socket with a 4 s deadline, or retries at once while reconnecting with a network up.
  A suspended or closed session is left alone, but while nobody is logged in a connection that failed
  is tried again once a network is up. The hint never changes what the UI shows; only the
  socket's status does.

## Data flow

`TinodeSession` (in `session/data`) is the only gateway to the server. It wraps `TinodeClient`
(a `final` class that can't be faked), splits its events into typed streams, drops malformed
packets. Retrying an attach the server answers with `503 locked` (both sides of a P2P chat
attaching at once) is the client's job.

`ChatSession` (in `offline/data`) is what the logged-in app sees: a `TinodeSession` with the user's
cache. `CachedTinodeSession` decorates the server session:

- **Write-through.** Every `data` packet, `pres msg`/`read` on `me`, `pres del` and history page is
  written to the store in arrival order; reads wait for those writes. Controllers never watch the
  database: they read the cache once, then follow the session's streams, plus `outbox` and
  `deletions`.
- **Coverage.** A history page covers the seqs it answered for; a live message extends coverage
  only when it follows it. `olderPage` serves covered seqs from the cache and fetches only gaps;
  `catchUp` fetches after the newest covered seq, then the delete log since the last applied delete
  ID (`get what=del`).
- **Members.** `members(topic)` fetches a chat's members in full and replaces the cached ones
  (merged: counters never move back, a left-out `public` is unchanged); with `userId`, one member
  is put, or removed when the server says they aren't one. `info` read/received and each message
  raise the member's counters in the cache. Always a full fetch: counter changes don't move a
  member's `updated`, so "if modified since" can't be trusted for them. Chats leaving the list
  take their members with them.
- **Chat list sync.** `chatList()` asks `get sub` with "if modified since" the newest server time
  the cache holds (`chatListWatermark`; only the server's times are stored, so a `pres msg` adds
  none and a fetched page stores its newest message's) and merges the answer: counters never move
  back, a `public`/`private` left out is unchanged, a chat with `deleted` goes, with its members
  and messages. As in Tinode's own apps, no chat goes because a listing left it out, and a list
  cut at the server's `max_results` (1024) isn't detected. A sync fetches messages only for the
  direct chats with unread ones (the latest catch-up), so their badges leave out a call's later
  states, which Tinode's apps count, and for the rows on screen. `chat(topic)`
  fetches one chat (`get sub` on `me` with `topic`), with its `public`, instead of the list.
  Without `me` attached it asks the chat itself: the server gives the user's own subscription
  and a description of a chat that isn't attached.
- **Chats that go.** Deleting or leaving a chat (`deleteChat`, `leaveChat`), here or on another
  device, forgets it: its row, members, messages and outbox, staged files included
  (`ChatStore.deleteChat`). The session no longer counts it as attached, nor does the client after
  a reconnect.
- **Deleted accounts.** When someone deletes their account, the server keeps the other user's side
  of their direct chat, counters included, but lets nobody attach it (404), so its messages can't
  be fetched. The chat stays to be read, as a former group does: `loseChat` keeps the name, the
  photo and the messages, and drops the outbox. If the newest messages aren't here the chat counts
  as read, since nothing could ever read them. A later sync, which goes on listing it, leaves it
  lost. The session finds out in three ways:
  - `pres gone` on `me`, which comes only while the server has the chat loaded, and means either
    this or that the user deleted the chat on another device. Their own subscription tells: it is
    gone before the server says so in the second case, and still there in the first. The account
    itself may still exist for a moment, so it isn't asked about.
  - A 404 on attaching a chat the cache has. For a group it means that it was deleted, which the
    server tells only the members online then.
  - After a list sync, a 404 for the description of a direct chat without a name, as such a chat
    comes to a fresh device. A user may just have no name, so the list alone doesn't tell.

  Any other answer, or none, changes nothing. `ChatSession.endedChats` publishes the outcome,
  forgotten or lost; the controllers listen to it, not to `pres gone`, for direct chats. Groups
  hear nothing when a member's account goes: `formerMemberProvider` asks once per session who a
  sender outside the (complete) member list is.
- **Former groups.** A group that goes otherwise (`pres gone`, or `deleted` in a sync: the user was
  removed, left on another device, or the owner deleted it; the server doesn't say which) stays to
  be read. `ChatStore.loseChat` sets its row's `Subscription.deleted`, which a merge keeps until
  the user is in it again; its outbox goes. Nothing attaches it (`FormerChatException`), since
  the server takes attaching as joining and would take a removed user back. So before the first
  attach of a known group on each link, unless a list sync told already, `_attach` asks for the
  chat; the client does the same before it attaches a group again after a drop. `forgetChat`
  deletes it from the device.
- **Deletions.** A session attached to the chat hears which seqs (`pres del` with `delseq`). On
  `me` comes only the new delete ID: it is stored as the chat's `lastDeleteId` and the latest
  catch-up reads the delete log, once per ID. A sync that brings a newer one does the same for
  the chats it catches up.
- **Outbox.** `send`, `delete` and offline read markers are rows in the `outbox` table, drained in
  order per topic whenever the link is up (at start, on `Connected`, after a change, after a
  backoff). A message carries its client ID in its head; one sent without a reply (`in_flight`) is
  looked up on the server before it is sent again. Errors: a closed link waits for the next
  connect; a timeout looks first; 5xx/408/409/429 back off (up to a minute, failed after 5 tries);
  other 4xx fail the message, which the user can retry or discard. A refused deletion brings its
  messages back, and so does one for everyone that waited past the server's limit (see Deleting):
  it isn't sent.
- **Edits.** `ChatSession.edit` queues a message whose head says `replace: ":<seq>"`, always the
  seq of the message itself, also for a second edit. A newer edit takes the place of one that
  waits. To the server an edit is a message of its own, so `delete` deletes a message's edits
  with it, and drops those that wait; one on its way then is looked for again as the deletion
  goes out. Only edits by the message's sender count: the server doesn't check.

- **Files.** Each user has a `FileStore` beside the chat cache, opened and deleted with it by the
  session controller: a cache folder (under the OS's cache directory, which it may clear) for
  downloads, keyed by a hash of the resolved URL, a kept folder (under the app's support
  directory, keyed the same way) for voice messages, and a staging folder (also under the support
  directory) for files waiting to be sent. `fetchFile(ref)` serves the cache, or downloads into it
  once for everyone asking; with `keep`, the kept folder, moving a cached copy there. Pruning
  never touches kept files: deleting a message (here, or a server deletion) deletes the kept
  files of its voice recordings, as does forgetting a chat. A message pruned from the chat cache
  before it is deleted leaves its file until logout. A store that can't be opened falls back to
  memory.
- **Compression.** With a `MediaCompressor` (always, in the app), `stageAttachment` stages a
  photo or video as picked, and `sendStaged` queues it, so its bubble shows at once. A picked
  video over `maxSourceVideoBytes` (500 MiB) or, read from the picked file,
  `maxSourceVideoDuration` (10 minutes) is refused first, with `FileTooLargeException` or
  `VideoTooLongException`, before anything is copied. A video
  within `TinodeAttachmentLimits` (or the server's limit, when lower) goes as it is; photos and
  videos over it are `pendingCompression`. A video has its length, size and a small JPEG poster
  read. Of a video that can't fit at the limits' bitrates only a part can go: `trimStaged` marks
  it with the **video trim** chosen in the preview, retakes the poster from where that starts
  and leaves it `pendingCompression`, and the cut is made as it compresses, at no more than the
  source's own bitrate. `sendStaged` refuses with `FileTooLargeException` a whole video that
  can't fit, which only happens if no part could be chosen. A **compressor** loop runs
  beside the uploader, whether online or not, one entry at a time, oldest first: it re-encodes a video (H.264 MP4 at the
  limits' bitrates, reporting `CompressProgress`) or scales a photo down to a JPEG (no
  progress), stages the result in place of the original and emits `OutgoingChanged`. A video may
  come out up to 10% over the limit (`compressedVideoBytesLimit`, within the server's). Some
  encoders won't go as low as the bitrate asked (Android's minimum quality raises 720p to about
  2.5 Mbit/s on some phones), so a video still over that once compressed is compressed once more,
  at about 480p and a bitrate cut by as much as it overshot, aiming at the limit itself
  (`TinodeAttachmentLimits.secondPassVideoBitrate`); its progress starts over. On Android,
  `PluginMediaCompressor` starts at about 480p and 80% of the video bitrate, so those phones need
  one pass, not two. One still over
  fails as `tooLarge`; a video the device can't decode (Media3's `FORMAT_UNSUPPORTED`, read from
  the plugin's channel, as its wrapper drops the error) as `unsupportedFormat`; any other
  compression error as `unexpected`. A failed message's sheet names why it failed. The uploader
  and the drain hold an entry until it is compressed, so its chat keeps its order. Discarding
  the entry, forgetting its chat or closing the session stops the compression; an app closed
  meanwhile compresses again from the start. GIFs and files go as they are.
- **Uploads.** `stageAttachment` copies the picked file into staging (picker files can vanish)
  and reads an image's size from its header; `sendStaged` queues a `publish` whose payload holds
  the attachment. (`sendAttachment` does both, for a voice message.) An **uploader** runs beside the drain, one upload at a time: it uploads an entry's
  file once that entry leads its chat, and saves the ref and its expiry (on the device's clock)
  into the payload before kicking the drain, so a drop never uploads it twice. The drain stops a
  chat at an entry still waiting for its upload and goes on with the other chats: later messages
  of that chat keep their order, other chats don't wait. Leaving `Connected` aborts the upload,
  which starts over on the next connect; a ref about to expire is uploaded again. Once the server
  has the message, the staged file moves into the cache under its ref, or into the kept folder
  for a voice message. Discarding the entry
  aborts its upload and deletes the staged file. Upload errors follow the outbox rules, plus: a
  413 fails the message as `tooLarge`, a network failure backs off, an abort is no error.

- **Pruning.** Each `CachedTinodeSession` prunes once when it starts, to the host's
  `TinodeCacheLimits`. In the write queue, so reads wait for it, `ChatStore.prune` drops the
  messages of chats in neither the list nor the outbox, and in each chat all but the newest
  `messagesPerChat`; their seqs are uncovered, so they load from the server again as a gap.
  Then `FileStore.prune` deletes the cached files used longest ago (a cache hit touches the file)
  until the rest fit in `fileCacheBytes`, leftover `.part` files, and staged files no outbox entry
  names that are older than `stagedGrace` (an hour, so a file being queued is safe).
- **Message search.** `message_search`, an FTS5 table (`unicode61 remove_diacritics 2`), holds
  each message's text under its rowid in `messages`. Triggers on `messages` keep it in step, so
  every path that writes, replaces or deletes messages (pruning included) needs no code for it.
  The text is plain text or Drafty's `txt`, read from the JSON in SQL by the view `message_texts`:
  that of the message's newest edit, or its own. Messages that update others (`head.replace`)
  stay out, and storing or deleting one indexes its message again; the index `messages_replace`
  finds them, also for the chat list's previews. `ChatStore.searchMessages(topic, match)` searches one chat,
  newest first, pages by seq (`before`), and returns a `snippet()` with the matches marked.

**Chat list** (`ChatListController`, keepAlive, sync `Notifier<ChatListState>`):

1. Subscribes to `presence` on `me` and to `messages`, **then** shows the cached list, attaches
   `me` and syncs the list, so nothing that arrives during the load is lost. Offline, the cached
   list stays ready; the next `Connected` attaches and syncs.
2. `pres msg` raises a chat's `lastSeq`, and also `read` when its `act` is the user (sent from
   another device); an unknown topic fetches that chat alone (a new chat). `pres read` (another
   device read it) raises `read`. A `data` message in an attached chat raises `lastSeq`, and also
   `read` when the user sent it.
3. After a reconnect the list syncs again: presence sent while the link was down is never
   replayed.
4. `unread = lastSeq − read`, less what the cache shows isn't an unread message: updates of calls,
   edits, and seqs that were deleted. `pres msg` and a sync tell only a seq, so the count of a chat
   the list already shows waits until the cache has the messages (`ChatSummary.uncheckedFrom`), or
   for `unreadCheckTimeout` (3 s) at most: an edit would flash as one unread message. The chat moves
   up at once, and `hasNews` doesn't wait. Order is by `lastMessageAt`, newest first. A direct chat with no
   message isn't shown (`ChatSummary.isListed`): the server makes one for both as soon as someone
   opens it. It stays in `byTopic`, so its first message, also one in the outbox, shows it.
5. Presence is live only: the cache keeps no `online`, so the cached list shows everyone offline.
   A full `get sub` carries `online` per chat; with "if modified since" the server sends a stub
   (`{topic, online: true, acs: {}}`) for each unchanged chat that is online (observed), so after
   a sync the chats fetched online are exactly the ones that are. Then `pres on` / `off` keep it
   current (`off` comes a few seconds after the peer leaves). The client reads an empty `acs` as
   no `access`, so a stub changes nothing else.
   **Last seen** is cached: a full `get sub` carries `seen {when, ua}` for each offline direct
   chat, but "if modified since" never resends a changed one (observed). So `pres off` stores now
   as the chat's `seen` (`ChatStore.advanceChat(seen:)`, never moving back), and opening a direct
   chat reads its `get desc`, whose `seen` is current, into `ChatListController.markSeen`.
   **The host turns presence off** (`TinodeChatFeatures.presence`): `CachedTinodeSession` is made
   with `keepsPresence: false`, so it drops `pres on` / `off` from its `presence` stream and
   strips `online` and `seen` from chats (before they are stored) and from descriptions, and it
   forgets the stored `seen` (`ChatStore.forgetLastSeen`), since a merge keeps it. The server
   can't be told to stop sending presence.
   **A user hides theirs** ("Show my online status", `PresenceVisibilityController`): their
   `public` gets `"x-presence": "hidden"` (`PresenceVisibility`); the server keeps custom keys
   and sends them in the chat list, and peers get `pres upd`, which fetches that chat. Showing
   it again writes `"x-presence": "shown"`: the server merges `public` key by key, so a key
   left out would stay `hidden` (only `"␡"` deletes one).
   `ChatSummary.fromSubscription` then keeps `online` false and `lastSeen` null, and
   `withOnline` / `withLastSeen` change nothing. Observed on the server: removing `P` from one's
   own `want` hides nothing (and mutes pushes); only a session that never attaches `me` is
   neither online nor updates its `seen`, which would cost the list its live updates.
6. `pres acs` for a known chat fetches that chat: the user's access changed, maybe muted on
   another device, and `acs` doesn't say how. A chat is **muted** when the user's `want` lacks `P`.

**Chat list previews** (`ChatPreviewController`, keepAlive, sync `Notifier<Map<String,
ChatPreview>>`):

1. Tinode sends no message content in the chat list, and `pres msg` only a seq. So the preview is
   the cache's: `ChatStore.latestMessages` gives, per chat, the newest message that is no update
   (`head.replace`), the updates of it (a call's later state), and the newest seq cached. As in
   Tinode's own apps, the cache follows the server through the **latest catch-up** of
   `CachedTinodeSession`: 1 s after a `pres msg` (a burst fetches once; a call check of a direct
   chat lands first), it attaches the chat if its `lastSeq` is past its covered seqs and this
   session hasn't caught it up that far, `catchUp`s 32 messages, fetches the newest message's
   sender when a group's cached members lack them (every member for the user's own message, when
   none are cached), sends the received marker, and detaches, four chats at a time. A chat whose
   messages are cached but not yet marked is attached for the marker alone; one the app holds
   gets the marker without a second attach. A chat list sync queues only the direct chats with
   unread messages, newest first: an unread count leaves out a call's later states only once the
   cache has them. While the calls history or the call search shows (`watchCalls`), each sync and
   the start of the watch queue every direct chat, dropped from the queue when the watch ends. A row
   on screen watches its chat likewise (`chatPreview`, `watchLatest`), so it gets its preview
   after a fresh login, or in a group joined while away; scrolled off before its turn, it leaves
   the queue. A push queues its chat too (`applyPush`; see **Push fetch**). Offline, the queue waits for
   `Connected`.
2. It reads them all on build, then reads a chat again when `ChatSession.storedChanges` names it:
   the cached session fires it after it stores a live message, a fetched page or the members,
   deletes messages, or a member reads further. Changes in one turn are read once.
3. A group's cached members name the sender; any chat's members give the receipt of the user's
   own message (`ChatMembers.receiptOf`), which the line heads with "You" in any chat.
4. `chatPreviewBehind(topic)` is true while the chat's `lastSeq` is past the newest seq cached: the
   tile then says "New message" if unread, else nothing, until the latest catch-up (or opening
   the chat) fills the cache and the preview.

**Calls history** (`CallHistoryController`, keepAlive, sync `Notifier<CallHistory>`):

1. The call log's messages (`CallLog.page`), each with its updates (`head.replace`).
   `CallHistoryEntry.of` applies the updates as a bubble does. Direct chats only.
2. It reads them a page at a time (`callPageSize`, 50), newest first: the first page on build,
   the next (`loadMore`) when the skeleton row that ends the list while more are left gets built
   (`LoadMoreRow`). The list builds rows a screen past its end, so that is a screen early, and a
   page that doesn't fill the screen leaves a new one in reach, which asks again. The log pages by key
   (`CallKey`: time, chat, seq, each descending, on the partial index `call_messages_newest`), so
   a page costs the same however long the log is. What was read is a `CallWindow`: every call
   down to its cursor and none older. So when `storedChanges` names a chat, reading that chat
   again from the cursor is all it takes, and a page that came in below the cursor meanwhile
   stays. The reads run one after another (`CallLogReader.queued`), so a page and a chat read
   again never land out of order. When the log can't be read the history is empty rather than
   loading forever, and a failed read of a change keeps what shows.
3. The history only reads. `CachedTinodeSession` fills the log: every page through `history`
   (catch-ups, scrolling, reconciling) and every live message, each in a write of its own queued
   right behind the cache's, so a failure on one side doesn't cost the other and no deletion can
   land between the two. History pages never ring: only live `data` packets do.
4. The log is its own SQLite file (`CallLogDatabase`, `ChatStoreOpener.openCallLog`), because the
   cache is disposable and this isn't: a log out and pruning leave it alone, and only ending the
   account deletes it (`SessionController._endSession`). It opens through
   `openCallLogOrFallBack`, which reads it once, since the file only opens on the first read. Its
   connection waits for a second one (`busy_timeout`): a refused write would be a call lost.
5. The log starts from the calls in the cache (`ChatStore.callMessages`), before the first
   pruning, when it is empty. Schema 2 added `time` for the paging, filled for the rows already
   there from each one's JSON, to the ms; a row that can't be read keeps 0 and stays left out.
6. What goes from the server goes from the log: deletions as they arrive and from the delete log;
   a chat that goes (`_forgetChat`, which also stops a page in flight from putting its calls
   back); and, after a log out, the deletions missed (a catch-up with nothing cached reads the
   whole delete log for a chat the log has calls in) and the chats missed (a full, non-empty chat
   list drops the calls of those no longer in it, among the topics logged before it was fetched,
   so that a call landing meanwhile stays).
7. The **call search** (`CallSearchController`) reads the same log the same way, but only the
   calls of the chats whose name matches. It matches the chats the log has calls of
   (`storedCallTopics`) by their names in the chat list (`CallMatches`), then pages the calls of
   the exact matches newest first, and once those run out, the calls of the chats a letter off.
   Blank input matches every chat. A chat that changes is read again in whichever of its two
   windows holds it. A chat new to the log, or one renamed into or out of the matches, starts
   the search over. Each input drops the answers to the ones before it.

**Chat** (`ChatController(topic)`, autoDispose, sync `Notifier<ChatState>`):

1. Subscribes to the topic's live messages, the outbox and deletions; shows the cached messages and
   the outbox at once; then attaches and catches up (or loads the newest page when nothing is
   cached). Offline, a cached chat stays ready and syncs on the next `Connected`.
2. History pages, live messages and sent outbox messages all merge through
   `ChatState.withMessages`, keyed by seq; a numbered copy of an outgoing message (the outbox's ack
   or the server's echo, whichever comes first) replaces it by client ID.
3. What the user sees is marked read on the server and in the chat list. While the app is hidden
   nothing is: the newest marker waits until it is shown (`BackgroundPolicy`).
4. `MessageList` calls `loadOlder()` as a scroll nears the top, and without one while the loaded
   messages don't fill the screen: the newest block may be short, e.g. only a call, with a gap
   below. A load that got nothing, e.g. while offline, runs again after the next sync. Closing the
   screen disposes the provider, which detaches from the topic.
5. After a reconnect it catches up. When a full page came back the gap is too wide to show:
   `ChatState.restartedWith` starts over from that page, keeping the outbox, and older pages fill
   in from the cache and the server. An older page still on its way then is dropped, or it would
   hide the messages in between. Deletions remove their bubbles (`withoutSeqs`). Messages a
   push put in the cache while the link was down show first, as soon as the app does.
6. A message that replaces another (`head.replace`, as the server does to record a call's progress)
   is no bubble of its own: it updates its target, or waits in `ChatState.pending` until an older
   page brings the target. `firstSeq` and `lastSeq` count every seq seen, updates included, so
   catching up and marking read don't stall on them.

**The sound of a message** (`MessageSoundController(topic)`, autoDispose, kept by the open chat's
`ChatController`): someone else's live message in the open chat plays a short sound, also in a muted
chat, as no notification tells of it there. Fetched messages, calls and updates make none. It is
silent while the app is hidden, during a call and while the composer records, and plays once a second
at most (`messageSoundInterval`). `deviceMessageSound` picks the player:

- *Android and macOS*: `just_audio`, as a sound of the interface (`assistanceSonification`), so it is
  silent when the phone is, and without the audio focus, so music goes on.
- *iOS*: a system sound (`AudioServicesPlaySystemSoundWithCompletion`), called with `dart:ffi`. A
  player would have to change the app's one audio session, which voice messages, videos, the camera
  and calls set up each for themselves. The volume is the system's, so the file itself is quiet.
- Elsewhere none.

The file is made by `tool/make_sounds.dart`.

**Starting a chat** (`FindController(scope)`, autoDispose, sync `Notifier<FindState>`):

1. Each change of the input goes to `search`; after `findDebounce` (300 ms) without changes it asks
   the server (`find`). Answers to older input are dropped. Input shorter than 2 letters searches
   nothing.
2. `findQuery` turns the input into a `fnd` query: each word may match (OR), as a tag and as a
   login (`basic:`). Emails, phone numbers and prefixed words go as typed.
3. Each screen keeps its own search (`FindScope`): the new group's member search leaves out groups,
   and both leave out the user.
4. Searching needs the server. Offline it fails, and a failed search runs again on `Connected`.
5. Tapping a result opens its chat over the chat list (`ChatScreen.openOverList`). For a user, the
   chat screen's attach creates the 1:1 chat the first time.
6. `NewGroupController.create` creates the group, adds the members in parallel and releases the
   attach that creating took. A member the server refuses doesn't undo the group: the screen says
   so and opens it anyway.
7. The server sends no presence to whoever started a chat. So `ChatListController.refresh` syncs
   the list after a group is created, and `ChatController` asks for it when it attaches a chat the
   list doesn't have. A user added to a group gets `pres acs` on `me`, which syncs their list.

**Members, receipts and typing** (`ChatMembersController(topic)`, `TypingController(topic)`,
both autoDispose):

1. The chat keeps its `ChatMembersController` alive and calls `sync()` after each attach, the
   first and those after a reconnect (`get sub` needs the topic attached). Before that the cached
   members show; a failed sync keeps them.
2. Other members' `info` read/received raise their counters, and so does a message they send (the
   server moves a sender's own counters to it). `pres acs` on the topic names a member who joined
   or left, and a sender not known yet is fetched alone too. Channels have no members.
3. `messageReceipt(topic, seq)` turns the members into the ticks of one own message: read or
   delivered once every other member who may read has (`ChatMembers.receiptOf`). Only that
   bubble's footer watches it, so a marker rebuilds just the ticks that change.
   `messageSender(topic, seq)` gives a group bubble its sender label and avatar at the edges of a
   run. `messageReadBy` feeds the Read by sheet.
4. Received markers (`note recv`) go only while their chat is attached: the server keeps one only
   while it has the topic loaded (`chat_list_contract.dart` holds it to that). `ChatListController`
   sends one for each live message from someone else; the latest catch-up after a `pres msg`, and
   a push fetch, send theirs while attached. Read markers count only from an attached chat too.
   An open chat sends one at once when it opens or catches up, and for live messages at most one
   per `readMarkerInterval` (1 s), for the newest, flushed when the chat closes.
5. `TypingController` lists the members typing (typing `info`), dropping each after
   `typingTimeout` (5 s) or at their message; the composer's `typed()` sends a typing note at
   most every `typingThrottle` (3 s).

**Attaches are counted** (`ClientTinodeSession`): a chat screen and a call can hold the same
topic, and it stays attached until every attach has been matched by a detach. Creating a group
counts as one attach. Closing the chat
during a call doesn't end the call.

**Calls** (`CallController`, keepAlive, sync `Notifier<ActiveCall?>`):

1. *Outgoing:* open the microphone (and camera; the OS asks here, and a refusal ends it before
   anything is sent), attach the chat, publish the call message (`startCall`); its seq names the
   call. The peer's `ringing` and `accept` arrive as `info`. On `accept` the caller creates the
   WebRTC offer and sends it; the callee's `answer` completes the link.
2. *Incoming:* a call message (`head.webrtc: started`) arrives live in an attached chat, or, for
   any other chat, `pres msg` on `me` starts an **invite check**: attach the chat, read from that
   seq, and ring if the call isn't already answered or over (`CallInvite.findIn`). The check's
   attach becomes the call's. The server repeats neither after a reconnect, so when the cache of a
   direct chat changes (`storedChanges`), its newest logged call gets one check too, if it has no
   outcome yet and is younger than `callPushLifetime` (30 s). A dropped link doesn't stop the
   ringing: the server ends a drop's calls only once accepted. The call can be accepted or declined
   meanwhile, and once connected again the same history read tells whether it still waits. A call
   that the phone rang by itself, or that was accepted there, probes the link first
   (`networkProbeTimeout`): it may have died while the app was paused. Ringing
   sends `ringing`; Accept opens the media, sends `accept`, and answers the caller's offer.
3. Each side holds the peer's ICE candidates back until the peer's description is set.
   The link's **ICE servers** are the server's plus the host's (`TinodeChat.iceServers`,
   `callIceServers`), asked for when the media opens: once connected, and only for a call placed or
   accepted here. `CallMedia` gets them as a future that never fails, and only creating the link
   waits for it. After `hostIceServersTimeout` (3 s) the server's go alone.
4. The call ends on a hang-up (ours or the server's `info`), on the server's update saying it's
   over, on a failed WebRTC link (one that never connected gets `callFailedLinkGrace`, 10 s, for
   more of the peer's paths: a TURN server refuses its private addresses at once), when the
   connection drops (the server ends it anyway), or when nothing connects within the server's
   `callTimeout` plus `callSetupMargin`, counted from the ringing and again from the accept. The
   ended call shows for `callEndedLinger` (2 s), then the state goes back to null.
5. When another device of the user accepts (`info` on `me`, or the `accepted` update), the ringing
   stops. A call to the user while in another call is declined at once.
6. `CallMedia` (domain interface, `WebRtcCallMedia` in data) owns the peer connection and the
   streams, so all of the above is tested with `FakeCallMedia`.
7. `CallResources` holds what one call owns: the attach of its topic, its `CallMedia` and their
   events, the held-back candidates and the setup timer. Ending the call releases it in one step,
   and work started for the call checks `isReleased` after every `await`.
8. *The system call screen* (`SystemCalls`, `CallKitSystemCalls` over `flutter_callkit_incoming`):
   each call is reported there, named by its topic and seq (`systemCallId`, a UUID made from
   them, so a call rung by a push and by the app is one call). Ringing → `ring`, a published
   outgoing call → `placed`, an accept in the app → `acceptedInApp` (Android: stop the ringing,
   then `startCall`, which starts the foreground service; iOS: CallKit's answer), the link up →
   `connected`, the end → `end` (`missed` when an incoming call stopped ringing without a decline
   here). Its `actions` come back: accept → `accept`, ended → `hangUp`, muted → the microphone.
   The plugin reports the ends this device asked for as if the user had ended them;
   `CallKitSystemCalls` drops those. On Android `ring` returns with the call already on screen
   (our fork of the plugin: upstream sends itself a broadcast, which a busy phone delays until
   Android has closed an app that a push started). `placed` completes once the call may play sound:
   on iOS, when CallKit activates the audio.
9. *Accepted from the system*: an accept for a call this session doesn't hold (`actions`, or
   `SystemCalls.accepted()` when the controller starts, for a call accepted before the app ran)
   begins an incoming call already `connecting` and `acceptedHere`. With
   `CallResources.awaitingServer` set, a status other than `Connected` doesn't end it; once
   connected it attaches, checks the call with `CallInvite.findIn`, and joins like an accept, or
   ends when the call is over. A decline there for a call this session doesn't hold wakes the
   session and hangs up.
   *Rung by the phone* (`SystemCallRinging`, iOS only): the host's PushKit code shows a call before
   the chat knows it. It begins `incoming` with `awaitingServer` set, as a ringing call whose link
   dropped, so the same check tells the caller it rings, or ends it. One that ended here already
   stops at once: its push came late.
   `SystemCallInbox` stands between `actions` and the controller. It listens from the start, and
   while there is no session it keeps what happens, in order, for as long as a call rings, and
   wakes the connection.
10. *Call pushes* (`TinodeCalls.handlePush`, `handleCallPush`), in the host's background handler,
    with no container: a `started` push less than `callPushLifetime` (30 s) old rings on the
    system call screen, named from the cache of the server's last user (`ChatStore.chat`,
    best effort within 2 s); a later state (`replacesSeq`) stops the ringing of a call not
    accepted here, `missed` with a notification. With the host's token the call carries
    `HangUpCredentials`, and `registerBackgroundHangUp` registers `hangUpDeclined`, which the
    plugin runs in a background isolate on a decline while the app is closed (Android): log in
    with the token, send `hang-up` (the callee needs no attach for it), close. The same way, once
    the call rings, `signalRingingFromBackground` sends `ringing` (within
    `backgroundRingingTimeout`, 5 s), so the caller knows it although the app is closed.
11. The app always says where a call plays, since the device's own choice differs (Android starts
    on the loudspeaker) and outlives the call. A voice call follows its speaker button from the
    moment the microphone opens: off means headphones, else the earpiece. A video call uses
    headphones, else the loudspeaker, from the caller's first sound, and again once it connects. On
    iOS a call mixes with other apps (`iosCallAudio`): one that doesn't is silenced by an app that
    starts to play, and `flutter_webrtc`'s own speaker functions turn mixing off.
12. *The caller's sounds* (`CallTones`, `JustAudioCallTones`): `CallTone.of` turns the call into
    `trying` (`calling`), `ringing` or silence, and each new state is passed on. Nothing plays before
    `placed` completes (`CallResources.mayPlayTones`). They play as call audio, so they follow the
    speaker button, and the player leaves the audio session to the call. The files are made by
    `tool/make_sounds.dart`.

**Push fetch** (`TinodeMessages.handlePush`, `handleMessagePush`), in the host's background
handler, after `TinodeCalls.handlePush`, and for the pushes that arrive on screen, as Tinode's own
apps do on a push:

1. A new message (`MessagePush` with a `seq`, no call state): its chat is brought up to it and the
   received marker sent while attached, so the sender sees it delivered and the chat shows it
   offline. A `read` push keeps the read marker; a `sub` push fetches the new chat. Nothing
   happens without the host's token or a user on the device (`ChatStoreOpener.lastUser`).
2. While the app lives in the process, its session does it: `PushRelay`, alive while a user is
   logged in, registers an `AppPushPort` with the `IsolateNameServer`, named after the server.
   `relayToApp` sends it the push; it answers `taken` at once, runs `ChatSession.applyPush` within
   `appPushTimeout` (12 s) and answers with the names. A port that doesn't answer within
   `relayAckTimeout` (1 s) was left by an app that is gone: it is unregistered and the push
   handled alone. A suspended session stays suspended: resuming it attaches `me`, which shows the
   user online. `applyPushApart` fetches over a connection apart instead, with a passive session
   on the same cache, closed after; the chat list then reads that chat from the cache.
3. Alone, within `backgroundPushTimeout` (15 s): it opens the cache, and when the push needs the
   server (a message not yet marked received, a chat the cache lacks) connects with
   `TinodeConfig.background`, logs in with the token, and runs `applyPush` on a
   **passive** `CachedTinodeSession`, which never drains the outbox, uploads, compresses, seeds
   the call log or prunes. It never attaches `me`, not even for a chat the cache lacks, so it
   never shows the user online. (`hi bkg` is meant to defer that by 5 s, but the server ignores
   it: observed, and in its source.) Every
   step leaves the cache consistent; a failure is logged and the app catches up when it opens.
   The cache keeps a write-ahead log with `busy_timeout`, so an app opened meanwhile waits rather
   than failing.
4. It returns `TinodePushNames`, the chat's name and a group's sender, from the cache
   (`storedPushNames`). `TinodeMessages.cachedNames` reads them without the server, so the host
   can show the notification at once and name it better once the fetch is done.
5. `TinodePushNames.notify` says whether to show one (`pushNotifies`, and `PushRelay` for the chat
   on screen). While the app lives the server's `silent` is ignored: it is set whenever a session
   of the user is attached to the chat, e.g. one fetching the push before.
   `TinodeChat.onChatRead` (`ReadChats`) takes notifications back. It goes by the chat list, since
   in a direct chat the server's `read` push names the reader, not the chat.

**Message search** (`MessageSearchController(topic)`, autoDispose, sync
`Notifier<MessageSearchState>`), within one chat, from the search button in its app bar:

1. Each change of the input goes to `search`; after `messageSearchDebounce` (300 ms) without
   changes it asks the cache (`ChatSession.searchMessages`). Answers to older input are dropped.
   Input with fewer than 2 letters or digits searches nothing.
2. `messageMatch` turns the input into an FTS5 query: every word must match, each as the start
   of a word (`"word"*`). Anything but letters and digits separates words, so the input can't
   carry query syntax.
3. Pages of `messageSearchPageSize` (30); `loadMore` asks for the ones after the last result as
   the list nears its end.
4. It needs no network: Tinode has no message search, so it finds only what the cache keeps (see
   pruning).
5. A tap on a result calls `ChatController.reveal` and goes back to the chat below
   (`ChatScreen.backTo`).

**Revealing a message** (`ChatController.reveal(seq)`, `ChatState.reveal`):

1. The reveal waits for the chat to load. If the message is older than the loaded ones, one
   `olderPage` loads back to it, from the cache or the server, at most `maxRevealSpan` (3000)
   messages. If the chat starts over from a newer page meanwhile, that page is dropped, as it
   would hide the messages between the two, and it loads back again from there.
2. It ends `shown` or `unavailable` (deleted, or offline and not cached), and clears after
   `revealHighlight` (2 s).
3. `MessageList` (a `SuperListView`, whose `ListController` can jump to an item of any height)
   listens with `fireImmediately`, since the reveal may end before the list first shows. On
   `shown` it jumps to the message after the frame, centred; on `unavailable` a notice says
   so. Riverpod replays the last change to a listener paused under another route, so a reveal
   asked for from the search over the chat still scrolls.
4. Only that message's `RevealHighlight` watches it (`messageRevealed(topic, seq)`): a band
   behind the bubble in `TinodeChatTheme.revealedMessageColor`, fading in and out.

**Sending** (`SendController(topic)`): puts plain text in the outbox and clears the composer; the
chat shows it with a clock until the server numbers it, or with an error mark if it refuses it.
Only a local failure (no session) keeps the text and shows a notice.

**Editing** (`EditingController(topic)`): a long press on the user's own plain text
(`ChatMessage.isEditable`; formatted text from another Tinode app would lose its format) offers
Edit, except while recording or where the user can't write. The controller holds the message, the
composer its text, under the `EditingBar`; saving goes through `SendController.edit`. It ends once
saved or cancelled, or when the message is deleted, and what the user was writing comes back. An
edit in the outbox is no outgoing bubble: `ChatState.editOf` gives it to the message's own bubble,
which shows the new text with the edit's status.

**Sending and receiving files.** The composer's attach button opens `AttachSheet` with
`showChatSheet`: Photos (iOS and macOS) or Gallery (elsewhere) for a photo or a video, Camera
where `cameraAvailable`, File; the profile photo reuses it for photos only, without File.
`SendController.pick` asks the `AttachmentPicker`; Camera opens `MediaCameraScreen`, the in-app
camera with its own photo and video switch, whose capture `SendController.captured` turns into
a file and saves to the device's photos (`GallerySaver`). Every loading state of a photo or
video is in its preview or its bubble, never in the composer. `AttachmentPreviewScreen` opens
with the picker, behind it, since nothing says when the user has chosen and the system is
fetching the file: it shows a spinner until the file arrives, and leaves by itself when nothing
was picked. It takes a caption (a video plays there) while `SendController.stage` staged the
file and reads its poster (a file over `maxFileUploadSize` is refused there, naming the limit,
and the preview leaves). A video sits on black, since `VideoPlayerView` is white, and where it can
be compressed `VideoTrimBar` takes the place of its scrubber: `VideoTrim` starts at as much as
`TinodeAttachmentLimits.maxClip` allows, the player loops inside it, and its frames come one by
one from `MediaCompressor.videoFrames`. Send pressed before all that ends spins
on the preview's own button. `SendController.sendStaged` then only queues it, never loading;
closing the preview discards the staged file. The
outgoing bubble shows the poster (`MediaCompressor.imagePoster` or `videoPoster`, taken when
it is staged; a photo without one shows its staged copy, `stagedFile`) under an
`AttachmentProgressOverlay` ("Compressing… 42%", then "Uploading… 67%", with an X that
discards the message; a file has the X at the end of its row); its
`AttachmentProgressRing` is the only widget that watches `AttachmentProgressController` (fed by
the outbox's `CompressProgress` and `UploadProgress` events, at most a few a second). The
compression and the upload belong to the session, so leaving the chat doesn't stop them.
The picture never blinks out on the way: `OutgoingAttachmentView` keeps the last one shown while
the next loads, over the placeholder's grey, and leaves it in `SentStandIns` by client ID. The
sent message carries the same client ID, whether the server's echo reaches the chat first (it
usually does) or the ack, so `MessageBubble` passes it down and, until their own picture has its
first frame, `ImageBubbleContent` and `VideoBubbleContent` show the stand-in under that picture
(`StandInPicture`); it was decoded at the same size, so it paints at once. After that first
frame `OwnPicture` removes the stand-in, without a rebuild; one whose picture never loads stays
until 32 newer ones push it out.
On receipt, `ChatMessage.attachments` reads the Drafty images, videos and files (`AU` as files)
and `caption` the text; `MessageBubble` shows them through `AttachmentMessageBody`.
`VideoBubbleContent` shows a video's poster, length and a play button; a tap downloads it
through `FileDownloadController.fetch` and plays it in `VideoPlayerScreen` (`video_player`).
`ImageBubbleContent` keeps the image's space from its size, shows inline bytes at once, else
watches `attachmentFile(ref)` (an error loads again on `Connected`), decodes at display size and
opens `ImageViewerScreen`. `FileBubbleContent` watches `FileDownloadController(ref)`: a tap
downloads with progress and hands the file to the `FileOpener`. `ProfileAvatar` shows photos
given by ref through `RefPhotoAvatar`, which watches `attachmentFile` too.

**Deleting** (`ChatController.delete`): a long press on a message offers "Delete for me", and
"Delete for everyone" where the user has `D` and the message is young enough
(`canDeleteForEveryoneProvider`). In a direct chat only on the user's own messages: the server gives
`D` there to both users, for any message, and has no setting for only one's own, so this is the
app's rule alone and another client can break it. In a group, who has `D` (the owner) can delete
anyone's, to moderate it. The server's `hi` tells the limit as `msgDelAge` (its config's
`msg_delete_age`; 0 is none). Past it the server answers a hard delete with 200, tells the others
that the messages are gone, and keeps them, so the app has to check the age itself
(`DeleteForEveryoneLimit`), by the phone's clock and with 30 seconds to spare. The limit holds for a
group's owner too, though the comment in Tinode's config says otherwise (0.25.3 tried, 0.25.5
read). An edited message counts from when it was first sent: with only its young edits deleted, the
old text would come back. A long press on an outgoing message offers Retry
(once failed) and Discard, and so does one on a message whose edit waits.

**Chat info** (`ChatInfoScreen`, a tap on the chat's title): under the name, whether a direct
chat's peer is online or when they were last seen (`ChatPresenceLine`, also in the chat's header,
where a long last seen slides as a `SlidingText`); a group's members, owner first, with a
remove button for those the user may remove (`A`, not the owner, not themselves), and one way out
(`ChatExit`): "Delete chat" in a 1:1 chat (the peer keeps their side), "Delete group" for the owner
(for everyone) and "Leave group" for other members. `ChatActionsController(topic)` runs them,
online only, and drops the chat from the list; the screen then goes back to the list.

**Editing a group** (`EditGroupScreen`, a pencil in the info's bar for the owner, `O`):
`EditGroupController(topic)` uploads a new photo first, then saves it with the name (`updateGroup`),
starting from the server's profile so its other fields survive. The server sends `pres upd` to the
others but not to the device that saved, so the controller fetches the chat itself.

**Adding to a group** (`AddToGroupScreen`, for who has `S`: the owner and, by Tinode's default, every
member): the new group's member picker, with those already in marked and not pickable
(`isInGroup`). `AddToGroupController(topic)` adds the picked people in parallel, unpicks those added
and syncs the members; who was refused stays picked. A 304 means that they are in already (or, on an
edit, that nothing changed), and counts as done. Both need the group attached, which its chat, under
these screens, does.

**Profile** (`ProfileScreen`, from the chat list's menu or the settings): `ProfileController` shows
this device's copy at once (`storedProfile`, one row in the chat cache), also offline, and checks `me`
each time the settings or the profile show, and on a connect while they do; hidden, it asks nothing
(`onCancel`, `onResume`). A change shows once its photo has downloaded, and `OwnAvatar` keeps the old
photo until the new one is decoded. A save starts from `ProfileController.latest`, the server's, never
from the copy, which would undo another device's change. With the tab bar, `SettingsProfileWarmUp`
reads the copy (`SavedProfileController`) and decodes its photo before the settings open, without the
server. A call's own avatar uses the copy too (`knownProfile`), and asks only when there is none. Name and note are saved with `Profile.copyWith`, so other theCard fields
survive; a new photo is picked like an attachment, made a JPEG within `TinodeAttachmentLimits`
(`AvatarPhotoPreparer`, also for a new group's photo, as the picker leaves a PNG as it is on iOS), checked against
the server's limit, uploaded, and set by ref. It also offers the
password change (with an optional new login) and deleting the account, after asking.

## Errors

`ChatFailure.of(error)` maps any error to a small enum the UI can explain
(`unreachable`, `connectionLost`, `badCredentials`, `timeout`, `rejected`, `unexpected`,
`tooLarge`, `uploadInterrupted`, `photoUnreadable`, `pickerAccessDenied`, `gone`), `ChatFailure.ofAccount` adds `loginTaken` (409) and `credentialsRefused`
(422), `emailTaken`, `invalidEmail` for sign-up and password changes, the password reset maps a refused code to `wrongCode`,
and
`failureMessage` turns it into the host's `TinodeChatStrings`. For a photo, a video or a file,
`attachmentErrorMessage` also names the limit it is over.

| Where | Shown as |
|-------|----------|
| Connect fails, or the link ends for good | `SessionErrorView` with Reconnect |
| The socket drops and the client is reconnecting | `ReconnectingBanner`; sends wait in the outbox |
| Login fails | Text under the login form; the session keeps waiting for a login |
| Chat list or history fails to load, with nothing cached | `ErrorRetryView` in place of the list |
| The server refuses a message, or it keeps failing | Error mark on its bubble; long press to retry or discard |
| The server refuses a deletion | The messages come back |
| A call fails (permission, busy, link) | Notice from `CallLayer`; the call screen says why for 2 s |
| A call accepted on the system call screen is already over | The call screen shows it ended for 2 s |
| The system call screen fails | Logged; the call goes on in the app |
| Hanging up from the background fails | Logged; the server ends the call when it times out |
| A search fails, e.g. offline | `ErrorRetryView` in place of the results; it searches again on connect |
| The server refuses a new group, or some of its members | Notice; the group screen stays, or the group opens |
| A picked file is over the server's limit | The preview leaves; notice naming the limit; nothing is queued |
| The server refuses an upload (413: too large) or it keeps failing | Error mark on the outgoing bubble; long press to retry or discard |
| An image fails to download, e.g. offline | A retry button in its space; it loads again on connect |
| A file fails to download, or nothing opens it | "Could not be downloaded" in its bubble, or a notice |
| Sign-up, a password change or a reset fails | Text under the form, which stays |
| The profile fails to load and this device has no copy, e.g. offline | `ErrorRetryView` in place of the profile, until the next check |
| The profile can't be read again | Logged; the copy stays |
| Saving the profile or its photo fails | Text under the profile's fields |
| Deleting the account, deleting or leaving a chat, or removing a member fails | Notice; nothing changes |
| An open direct chat is deleted on another device | "No longer available" in place of the messages, no composer |
| The other user of a direct chat deleted their account | It stays, read only, with a notice in place of the composer and in its row; without messages on this device it says that they are gone |
| Who a former member of a group is can't be asked, e.g. offline | "Unknown", asked again on the next connect |
| The user is no longer in a group | It stays, read only, with a notice in place of the composer and in its row |
| Message search fails | `ErrorRetryView` in place of the results |
| A message picked from message search can't be shown (deleted, or offline and not cached) | Notice in the chat |
| Pruning the cache or the files fails | Logged; the cache stays as it was |

Providers report failures in their state (`LoadStatus.failed`, `AsyncError`); widgets never catch.

## Public API

Only what `lib/tinode_flutter_chat.dart` exports is public: `TinodeChat`, `TinodeChatController`,
`TinodeCalls`, `TinodeCredentials`
(`PasswordCredentials`, `TokenCredentials`), `TinodeChatFeatures` (`PasswordResetMode`),
`TinodeCacheLimits`, `TinodeChatTheme`, `TinodeChatPalette`, `TinodeAppearance`
(`TinodeAppearancePalette`), `TinodeChatStrings`, `TinodeChatIcons`,
`TinodeBubble` (`TinodeBubbleKind`, `TinodeBubbleStatus`), `TinodeBubbleBuilder`, and the
client's `TinodeConfig`, `LoginResult`, `DevicePlatform`, `IceServer` and `TinodePush` (`MessagePush`,
`SubscriptionPush`, `ReadPush`) and `TopicKind`. Everything else may change freely. Every exported symbol
carries dartdoc. Adding an export is an API decision: keep the list short.
