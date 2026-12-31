# Glossary

The Tinode words (session, topic, subscription, attach, chat list, member, peer, profile, seq,
read and received markers, access mode…) are defined in the client's glossary:
[`../tinode_dart_client/doc/glossary.md`](../../tinode_dart_client/doc/glossary.md). Use those
terms here too, with the same "avoid" rules:

- **Chat list**, not "contacts": groups and channels are in it too.
- **Attach / detach** for the live link to a topic (`sub` / `leave`). "Subscription" is the lasting
  relationship; don't say "subscribe" when you mean attach.
- **Profile**, not "card" (Tinode's docs call it theCard).
- **Direct** chat for P2P (`TopicKind.direct`).
- **Call**, **call event**, **call state**, **ICE server**: as in the client's glossary, section
  Calls. Calls exist only in direct chats.

## UI terms

**Chat**
One topic the user takes part in, as the UI shows it: a direct chat, a group or a channel.

**Chat list screen / chat screen**
The list of the user's chats, and one open chat.

**Skeleton**
Grey shapes laid out like a screen's content, shown in its place while it loads: the chat list's
rows, a chat's bubbles, the calls, the profile, search results. A spinner is only for an action
that runs (a button, an upload). *Avoid:* "placeholder", "shimmer" (that is its motion).
*In code:* `SkeletonShimmer`, `SkeletonBone`, `ChatListSkeleton`, `ChatSkeleton`.

**Chat summary**
What the list knows about one chat: title, last message time, `lastSeq`, `read`, whether the user
may write, whether it is online and muted. *In code:* `ChatSummary`.

**Online**
The other user of a direct chat has a session open. Live only (`pres on` / `off`), never cached.
Shown as the online dot on the tile's avatar and "online" under the chat's title and in its chat
info. Groups have no
presence in the UI. Not shown, and not kept, while the host turns presence off; not shown for a
peer who hides it (see **Presence**). *In code:* `ChatSummary.online`, `ChatOnlineDot`,
`ChatPresenceLine`.

**Last seen**
When the other user of a direct chat was last online: the server's `seen.when`, or now when
`pres off` arrives; it never moves back. Shown under the chat's title, sliding when it doesn't
fit, and in its chat info while they are offline:
"last seen today at 14:05", "… yesterday at 14:05", "… Mar 3". Cached, unlike online, and
refreshed from the chat's description when it opens. *Avoid:* "last connection".
*In code:* `ChatSummary.lastSeen`, `ChatPresenceLine`.

**Presence**
Online and last seen together. Two separate switches:
- the host's `TinodeChatFeatures.presence`: whether the app shows anyone's. Off, the package
  drops it as it arrives (`CachedTinodeSession.keepsPresence`).
- **Show my online status**, the user's: whether others see theirs. Off, their profile's
  `public` carries `"x-presence": "hidden"` and this package shows no presence for them
  (`ChatSummary.presenceHidden`); on, `"shown"`, since the server merges `public` and keeps a
  key left out. A request only: their presence still reaches others, and
  other Tinode apps may show it. *In code:* `PresenceVisibility` (`hidesPresence`,
  `withPresenceHidden`), `PresenceVisibilityController`, `myPresenceShownProvider`,
  `PresenceTile`.
*Avoid:* "invisible mode": the server still tells others.

**Muted**
The user turned off notifications for a chat: their `want` lacks presence (`P`), so the server
sends no push. Not "silenced". *In code:* `ChatSummary.muted`.

**Tile**
One row of the chat list. *In code:* `ChatListTile`.

**Preview**
The tile's second line: the chat's newest cached message (its text, or an icon and label for a
photo, file, voice message or call; "You" first for the user's own message in any chat, the
sender first in a group), or who is typing. Read from the cache only: the
**latest catch-up**, a **push fetch** or opening the chat fill it from the server. When the chat
has messages past it, until then or while offline, the line keeps the
newest cached message, or nothing when none is cached. For a **former group** it says that the user
is no longer in it, and for a chat with a **deleted account**, that. *In code:* `ChatPreview`,
`ChatPreviewController`, `ChatPreviewLine`.

**Bubble**
One message on the chat screen. *In code:* `MessageBubble`, `OutgoingBubble`, `BubbleFrame`.
A host may wrap or replace it with `TinodeChat.bubbleBuilder`, which gets a `TinodeBubble`.

**Run**
Messages from one sender in a row, each within 5 minutes (`runGap`) of the one before. The
first of a run names the sender in groups and has a wider gap above it; the last has the tail
and, in groups, the avatar. The user's newest numbered message and the outbox make one run.
*In code:* `MessageRun`, `messageRunProvider`, `outgoingRunProvider`.

**Tail**
The small point at the bottom corner of the last bubble of a run. *In code:* `BubbleTail`.

**Date chip**
The date above the first message of a day ("Today", "Yesterday", or the date).
*In code:* `DateChip`, `ChatState.startsDay`.

**Wallpaper**
Behind a chat's messages: a flat color.
*In code:* `ChatWallpaper`, `wallpaperColor`.

**Glass**
A floating, translucent piece that blurs what scrolls under it: the app bar's buttons and
title pill, the composer's attach button, field and send button, and the tab bar. All the glass
of a screen shares one backdrop. *In code:* `GlassSurface`, `GlassIconButton`.
*Avoid:* "frosted bar": there are no bars, only glass over the content.

**App bar**
The row of glass at the top of a screen, over an **edge fade** of the screen's background. Content scrolls under it and starts
below it. The host can wrap or replace it per screen. *In code:* `TinodeAppBar`, `EdgeFade`,
`GlassScaffold`, `TinodeChat.appBarBuilder`, `TinodeScreen`.
*Avoid:* "header" for the bar itself (the chat's is `ChatHeader` for history).

**Back button**
The capsule at the start of the app bar that goes back a screen: the chevron, plus on the
settings pages the name of the screen it goes back to ("‹ Settings"); the chat's shows the unread
count instead. *In code:* `TinodeBackButton`, `ChatBackButton`.

**Tab bar**
The floating glass bar with the chats, the calls history and the settings, on by default
(`TinodeChat.tabBar`). Its current tab sits on a sliding **lens**. *In code:* `HomeScreen`,
`HomeTab`, `HomeTabBar`.

**Calls history**
The calls of direct chats shown newest first, in their own tab, read from the **call log** a page
of 50 at a time: the next page as the user scrolls within a screen of the end, or at once while
the calls don't fill the screen, until the oldest call. While it or the **call search** shows, the
**latest catch-up** also runs for every direct chat the cache is behind on, so their calls reach
the log. The tab is the calls history; "call log" means only the file behind it. Its search pill
opens the **call search**. *In code:* `CallHistoryController`, `CallHistoryEntry`, `CallWindow`,
`CallsScreen`.

**Appearance**
The palette and the light, dark or system theme the user picks on this device, from the host's
palettes. *In code:* `TinodeAppearance`, `AppearanceScreen`.

**Composer**
The round attach button, the message field and the round send button, glass floating over the
messages above the keyboard; the send button fills with the brand color once there is text.
*In code:* `Composer`, `ComposerDock`, `SendButton`.

**Unread count / unread badge**
`lastSeq − read`, never negative, shown as a badge on the tile.

**Own message**
A message the logged-in user sent (`from` is their user ID). Shown on the right.

**Read-only chat**
A chat the user can't post to: a channel they follow, or a topic without the `W` permission. The
composer is replaced by a notice. *In code:* `ChatSummary.canWrite`, `ReadOnlyNotice`.

**Former group**
A group the user is no longer in: removed from it, left on another device, or deleted by its owner
(the server doesn't say which). It stays in the chat list to be read, as far as this device has
it, gets nothing new, and is never attached, which would join it again. The user can delete it
from the device. Left or deleted on this device, a group goes at once instead. *Avoid:* "removed
group", "lost group". *In code:* `ChatSummary.isFormer`, `Subscription.deleted`,
`ChatStore.loseChat`, `FormerChatException`, `ChatExit.deleteFormerGroup`.

**Deleted account**
The other user of a direct chat deleted their account. The chat stays in the list to be read, with
their name while this device knows it, and as "Deleted account" after signing in again, when its
messages are gone too: the server gives them to nobody any more. It has nothing unread that can't
be read, and nobody can write or call there. The user can delete it, on the server too. In a group,
the sender of a message whose account is gone. *In code:* `ChatSummary.accountDeleted`,
`ChatExit.deleteOrphanedChat`, `FormerMember.accountDeleted`.

**Session phase**
Which screen the session gate shows: connecting, awaiting login, logged in, failed. Without
credentials it is awaiting login from the start, whatever the connection does.
*In code:* `SessionPhase`, `sessionPhaseProvider`.

**Failure**
An error put in terms the UI can explain. *In code:* `ChatFailure`.

**Reconnecting title**
While the client restores a dropped link, or connects after an offline start, the chat list's and
calls history's titles turn into a spinner and "Reconnecting…", and so does the line under a
chat's name. It shows only once the link has been down for 1 s. The screens stay as they were;
what the user sends meanwhile waits in the outbox.
*In code:* `ReconnectingTitle`, `ReconnectingNotice` (the 1 s grace), `ReconnectingController`
(the link itself, which also disables a lost call's Call again at once), `ChatStatus`.
*Avoid:* "reconnecting banner" or "strip": nothing is added to the screen.

**Network hint**
A network change reported by the OS. It is not proof of anything: it only makes the client check
its socket sooner (a quick probe) or stop waiting to retry. *In code:* `NetworkMonitor`,
`NetworkPolicy`.

**Background grace**
How long the socket stays open after the app is hidden (15 s) before the session is suspended.
*In code:* `BackgroundPolicy`, `backgroundGrace`.

**Live model**
A provider whose state follows server events as they arrive (chat list, open chat), as opposed to a
one-shot load.

## Offline

**Cache**
The copy of the user's chats on the device: the chat list, the messages fetched so far and the
outbox, in one SQLite file per server and user. It is never the truth: the server is, and the
cache can be deleted at any time without losing anything but unsent messages.
*In code:* `ChatStore`, `ChatDatabase`, `ChatStoreOpener`.
*Avoid:* "database" in UI terms; "store" is the code's word for it.

**Covered range**
Seqs of a chat the cache has fetched from the server. A covered seq that is not stored was deleted
or never existed; an uncovered one may be on the server. Live messages extend the coverage only
when they follow it, so a gap never hides.
*In code:* `SeqRanges`, `ChatStore.coverage`.

**Chat list sync**
Asking the server for the chat list: once the link is up, the chats changed
since the newest server time the cache holds ("if modified since"; a device's clock never counts),
or the whole list when the cache is empty, merged into the cache. A chat goes only when the server
says so (`deleted` in a listing, `pres gone`), and stays, read only, when the other user's account
is gone. A list cut at the server's 1024 isn't detected. A
change to one chat (`pres upd`, `pres acs`, a chat new to the list) fetches that
chat alone. A sync fetches messages only for the direct chats with unread ones (the **latest
catch-up**). *In code:* `ChatSession.chatList`, `chatListWatermark`, `TinodeSession.chat`,
`ChatListController.refreshChat`.

**Latest catch-up**
Keeping the end of each chat in the cache as the server has it: a moment
after a `pres msg` for a chat that isn't attached (one fetch for a burst), the session attaches
it, catches it up (32 messages at most), sends the **received marker** while attached, and
detaches, a few chats at a time. It fetches only the members a preview needs: a group's sender if
unknown, every member for the user's own newest message if none are cached. A chat the app holds
(open, or checked for a call) gets only the marker. After a chat list sync it runs only for the
direct chats with unread messages, whose badges leave out a call's later states only once the
cache has them, and for the chats whose **tile** is on screen; while the **calls history** shows,
for every direct chat behind.
*In code:* `CachedTinodeSession` (`_queueLatest`, `latestDelay`, `watchLatest`, `watchCalls`).

**Gap**
Uncovered seqs between covered ones. Older pages come from the cache where it covers them and
from the server for the gaps only.

**Catch up**
After the chat opens or the link comes back: fetch what arrived after the newest cached message,
then the deletions made since the last applied one (the **delete log**). When more arrived than a
page holds, the chat starts over from the newest page and pages back from there.
*In code:* `ChatSession.catchUp`, `CatchUp.gap`.

**Offline start**
Opening the app for the user who last logged in to this server, with their token, without waiting
for the server: their cache shows at once, and the client connects in the background.
*In code:* `TinodeClient.restore`, `SessionRestorer`, `ChatStoreOpener.lastUser`,
`SessionLoggedIn.login` (null until the server answers).

**Outbox**
What the user did that the server has not taken yet, in order: messages to send, deletions,
read markers. It survives restarts and goes out when the link allows.
*In code:* the `outbox` table, `OutboxEntry`, `ChatSession.send`.

**Outgoing message**
A message in the outbox, shown below the numbered ones with its status: **waiting** (a clock),
or **not sent** (an error mark) when the server refused it or it kept failing. The user can retry
or discard it. Once the server takes it, it becomes an ordinary message with a seq.
*In code:* `OutgoingMessage`, `OutgoingStatus`, `OutgoingBubble`.

**Edit**
A new text for a message, sent by its sender as a message that replaces it (`head.replace`). It has
a seq but no bubble: the message shows the newest edit's text, with "Edited" before its time. While
it is in the outbox the message shows it already, with a clock or an error mark.
*In code:* `ChatSession.edit`, `ChatMessage.isEdited`, `ChatState.editOf`, `EditingController`,
`EditingBar`.
*Avoid:* "update" for this: it also covers the later states of a call.

**Client ID**
A random ID each outgoing message carries in its head (`x-tinode-flutter-chat-cid`). Tinode has no
idempotency key: after a drop the outbox looks for this ID on the server before sending again, so a
message never arrives twice.
*In code:* `clientIdHeadKey`, `ChatMessage.clientId`.

**Delete for me / for everyone**
A soft delete hides messages for the user on all their devices; a hard one deletes them for all
members, needs the `D` permission, and works only until the message reaches the server's
`msg_delete_age`. Both show at once and go to the server through the outbox.
*In code:* `ChatController.delete`, `canDeleteForEveryoneProvider`, `DeleteForEveryoneLimit`,
`ChatSummary.canDeleteForEveryone` (the permission alone).

**Prune**
Shrinking the cache once each time a user's chats open: each chat keeps its newest messages
(the rest are uncovered, so they load from the server again), chats that left the list lose
theirs, and the file cache drops the files used longest ago until it fits.
*In code:* `ChatStore.prune`, `FileStore.prune`, `CachedTinodeSession` (`_prune`).
*Avoid:* "clean", "evict".

**Cache limits**
How much pruning keeps: messages per chat (5000 by default) and the size of the file cache
(200 MiB). The host sets them. *In code:* `TinodeCacheLimits`, `TinodeChat.cacheLimits`.

**Call log**
The call messages of direct chats the app has seen, kept on the device apart from the cache, in a
SQLite file of their own per server and user. Unlike the cache it can't be fetched again, so
pruning doesn't touch it and it stays through a log out: the user's calls are there on their next
login, without asking the server. Only deleting the account deletes it. It starts from the calls
in the cache, then takes every call that arrives or is loaded; what it never saw isn't in it.
Calls deleted from a chat, and the calls of chats that go, leave it. *In code:* `CallLog`,
`CallLogDatabase`, `ChatStoreOpener.openCallLog`.

**Log out**
Ends the session for good: deletes the user's cache, including unsent messages, and forgets the
credentials. The **call log** stays for the user's next login. *In code:*
`SessionController.logout`, `TinodeChatController.logOut`, `onLoggedOut`.

## Account and profile

**Sign up**
Creating an account from the login screen's Sign up side with a name, a login and a password typed
twice, then an email where the server requires one or the host lets users give one; it logs in as
the new user. The login must be unique: the user signs in with it, and others find them by it. *In code:*
`SessionController.signUp`, `SignUpController`, `SignUpForm`, `signUpAsksEmail`.
*Avoid:* "register".

**Auth mode**
Which side of the login screen the user is on: signing in or signing up. `LoginScreen` holds it,
and the host's switch changes it. *In code:* `TinodeAuthMode`.

**Login builder**
The host's own login screen, drawn around the working form in place of the plain default. It gets
plain data, not providers, and resetting a password and confirming an email stay the package's.
*In code:* `TinodeChat.loginBuilder`, `TinodeLoginBuilder`, `TinodeLoginView`, `DefaultLogin`.

**Account features**
What the login screen offers besides logging in: signing up, an optional email at sign-up, and
resetting a forgotten password. The host switches them (`TinodeChatFeatures`); the reset defaults
to servers that require an email, and a server that requires an email at sign-up gets one either
way. *In code:* `signUpOffered`, `signUpAsksEmail`, `passwordResetOffered`.

**Confirm email**
Entering the code the server mailed to the email given at sign-up. Servers that send mail usually
require an email, and an account can't log in until it is confirmed. *In code:*
`ConfirmEmailController`, `ConfirmEmailScreen`, `signUpNeedsEmail`; the client's
`CredentialsRequiredException`.

**Password reset**
Setting a new password for a user who forgot it: the server emails a code to the account's address,
and the code sets the new password. It doesn't log in. *In code:* `PasswordResetController`,
`PasswordResetState`, `PasswordResetScreen`.

**Profile**
What others see of the user: name, note and photo, the `public` of `me`. Edited on the profile
screen. This device keeps a copy, which shows also offline; saving needs the link. *In code:*
`MyProfile`, `ProfileController`, `ProfileScreen`.
*Avoid:* "card".

**Change password**
A new password, and optionally a new login, for the logged-in user; the session goes on.
*In code:* `ChangePasswordController`, `ChangePasswordScreen`.

**Login problem**
Why the server would refuse a new login: its characters, or too few or too many of them (Unicode
code points). Checked at sign-up only, never when signing in. The rules are Tinode's own except
the fewest characters, which the host sets to the server's since Tinode doesn't tell its clients.
*In code:* `LoginProblem`, `TinodeChatFeatures.minLoginLength`.

**Minimum password length**
The fewest characters (Unicode code points) a new password may have, at sign-up and on a password
change; signing in never checks it, and a password reset doesn't yet. The host sets it to the
server's, which Tinode doesn't tell its clients. *In code:* `TinodeChatFeatures.minPasswordLength`,
`allowsNewPassword`.

**Delete account**
Deletes the user on the server, and the groups they own, for everyone, then ends the session like a
log out. The messages they sent stay with the others: see **Deleted account**. *In code:*
`SessionController.deleteAccount`, `DeleteAccountController`.

**Chat info**
The screen about one chat, opened from its title: a group's members, and the way out of the chat.
*In code:* `ChatInfoScreen`, `ChatActionsController`.

**Delete chat / delete group / leave group**
The way out of a chat (`ChatExit`): a 1:1 chat is deleted for the user (the peer keeps their side);
the owner deletes a group for everyone; other members leave it, on every device. Either way it
leaves the chat list and the cache.

**Remove a member**
Taking someone out of a group, which needs `A`; nobody removes the owner, and nobody removes
themselves (they leave). *In code:* `ChatActionsController.removeMember`, `memberRemovable`.

**Gone chat**
A direct chat that the user deleted on another device (`pres gone`). It leaves the list and the
cache; an open one says it is no longer available. *In code:* `ChatFailure.gone`,
`ChatEnd.forgotten`.

## Starting chats

**Search**
Finding people and groups to chat with, by their tags, as the user types. It needs the server.
*In code:* `FindController`, `FindState`. The client's term is `fnd`; see its glossary.
*Avoid:* "contacts". A result isn't in the chat list until a chat with it exists. The chat
list's new chat button opens it. Finding messages is **message search**, and finding the
user's own chats is **chat search**, never plain "search".

**Chat search**
Finding the user's own chats, direct and groups, by name as the user types, from the chat
list's search pill. Every word must start a word of the name; accents don't count. It filters
the chat list on the device and never asks the server, so it finds no one new.
*In code:* `ChatMatches`, `chatSearchResultsProvider`, `ChatSearchScreen`.
*Avoid:* plain "search" (that finds people to start a chat with).

**Call search**
Finding calls, voice and video, by the chat's name as the user types, from the calls tab's search
pill. It searches the whole **call log**, not only the calls the tab has read, and pages like the
**calls history**, 50 at a time. Names match as in the **chat search**, a letter off included:
the calls of the chats that match exactly come first, newest first, then those a letter off. It
runs on the device and never asks the server. *In code:* `CallMatches` (which chats match),
`CallSearchController`, `CallSearchScreen`. *Avoid:* plain "search".

**Search result**
A user or group the search found, shown as a tile. A user's result is named by their user ID,
which also names the 1:1 chat with them. *In code:* `SearchResult`, from the client's `FoundTopic`.

**Find scope**
Which screen a search belongs to: the new chat search, or the member search of a new group.
*In code:* `FindScope`.

**New group**
A group the user creates in two steps: picking its members (**add members**), then giving it a
name and, optionally, a photo; the user owns it. *In code:* `AddMembersScreen`, `NewGroupScreen`,
`NewGroupController`, `NewGroup` (with the members not added).

**Suggested members**
The people suggested when picking a new group's members: the other users of the user's direct
chats, most recent first, filtered by name as the user types. *In code:* `MemberSuggestions`,
`memberSuggestionsProvider`. *Avoid:* "contacts" (Tinode has none) and "frequently contacted".

**Picked members**
The people picked so far for a new group, shared by its two screens. *In code:* `PickedMembers`,
`NewGroupMembersController`. *Avoid:* "selected" in code (the UI says "1 selected").

**Add a member**
Making a user a member of a group (`set sub` on the wire), which needs `S`. The member can read the
group at once. *Avoid:* "invite"; Tinode's docs use it, but nothing waits for an answer.

## Message search

**Message search**
Finding messages of one chat by their words in the cache, as the user types, from the search
button in the chat's app bar. Every word must start a word of the message; accents don't count ("cafe" finds "café").
Tinode has no message search, so it needs no network and finds only what the cache keeps.
*In code:* `MessageSearchController`, `MessageSearchState`, `messageMatch`,
`ChatSession.searchMessages`, the `message_search` table.
*Avoid:* plain "search" (that finds people), "find" (the client's `fnd`).

**Found message**
A message that message search found, shown as a tile with its sender, its time and a snippet. *In code:* `FoundMessage`, `FoundMessageTile`, `FoundSender`.
*Avoid:* "search result" (`SearchResult` is a person or group).

**Snippet**
The words around what matched, the matches marked. *In code:* `MessageSnippet`, `SnippetPart`,
`MessageSnippetText`.

**Reveal**
Showing one message in its chat: loading back to it if needed, scrolling to it and highlighting
it for a moment. A message that can't be had (deleted, or offline and not cached) is
**unavailable**. *In code:* `ChatController.reveal`, `MessageReveal`, `RevealStatus`,
`RevealHighlight`.
*Avoid:* "jump to", "scroll to" for the whole flow.

## Group chats

**Members**
The users of a chat, as the chat knows them: name, photo and read and received counters. Fetched
in full each time the chat attaches, kept in the cache, and kept current from the other members'
markers. *In code:* `ChatMembers`, `ChatMember`, `ChatMembersController`.

**Run**
Messages from one sender in a row, each within 5 minutes of the one before. In a group, the
**sender label** (their name, in their colour) heads a run's first bubble and their avatar sits
beside its last. *In code:* `ChatState.startsRun`, `endsRun`, `MessageSender`, `SenderName`,
`SenderAvatar`.

**Receipt**
How far one of the user's own messages got, shown as ticks: **sent** (one), **delivered** (two:
every other member who may read received it, or read it) and **read** (two in the read colour:
every one of them read it). In a direct chat that is the peer; a channel's messages stay sent.
*In code:* `MessageReceipt`, `ChatMembers.receiptOf`.
*Avoid:* "seen".

**Read by**
The list, from a long press on the user's own group message, of the members who read it and of
those who only received it. *In code:* `ReadBySheet`, `ChatMembers.readBy`.

**Typing indicator**
Who is typing, under the chat's title. A member stops typing 5 s after their last key press or
when their message arrives; the user's own typing goes out at most every 3 s.
*In code:* `TypingController`, `TypingMembers`, `TypingIndicator`.

**Received marker**
`note recv`: this device has the messages up to a seq. The server keeps it only while the chat is
attached, so it goes only then: for each live message from someone else, from the **latest
catch-up** after a `pres msg`, and from a **push fetch**. A chat nothing brings keeps one tick for
its sender until it is opened. Not queued offline. *In code:* `TinodeSession.markReceived`.

## Attachments

**Attachment**
An image, video or file in a message: a Drafty `IM` (shown in the bubble), `VD` (a **video**) or
`EX` (shown as its name and size; audio reads as a file too), sent inline (`val`) or as a `ref` to
an **upload**.
*In code:* `MessageAttachment` (`ImageAttachment`, `VideoAttachment`, `FileAttachment`),
`ChatMessage.attachments`;
the text beside it is the **caption** (`ChatMessage.caption`).

**Video**
A video in a message: its poster (a small JPEG sent inline as `preview`), its length and its size
in pixels, with a play button; a tap downloads it and plays it full screen. One the user sends
must fit the **attachment limits**, compressed first only if it is over them.
*In code:* `VideoAttachment`, `DraftyVideo`, `VideoBubbleContent`, `VideoPlayerScreen`.

**Poster**
A small upright JPEG of a photo or video the user sends, at most 640 px on its longer side, taken
when it is staged (a trimmed video's again, from the start of its part): its bubble shows it while
it compresses and uploads. Only a video's is sent, inline as `preview`. GIFs get none, so their bubble shows them moving.
*In code:* `OutgoingAttachment.poster`, `MediaCompressor.imagePoster`, `videoPoster`.

**Stand-in**
The picture an outgoing photo or video bubble showed, which its sent bubble shows until its own
picture is ready.
*In code:* `SentStandIns`, `StandInPicture`.

**Compression**
Shrinking a photo or video the user sends, on the device, before its upload: a photo scaled down
to a JPEG, a video re-encoded as H.264 MP4, once more and smaller when the encoder overshot the
limit. Part of the outbox, one at a time and whether online
or not; its bubble shows meanwhile. An app closed during it compresses again from the start. GIFs
and files are not compressed. The photo of a profile or a new group is scaled down the same way, as
it is picked, outside the outbox.
*In code:* `MediaCompressor`, `AvatarPhotoPreparer`, `OutgoingAttachment.pendingCompression`, `CachedTinodeSession`
(`_runCompressions`).

**Attachment limits**
How photos and videos shrink and how large a video may be (20 MiB by default, or the server's
limit when lower). A video within the limit goes as it is. One over it is compressed; of one
that can't fit at the limits' bitrates only a part can be sent, the **video trim**. One still too
large once compressed, past a 10% tolerance (22 MiB), is compressed again, smaller (about 480p),
and not sent if it still is. Android compresses at about 480p and 80% of the video bitrate from the
start, as some phones won't encode 720p as low as asked. A
picked video over 500 MiB or 10 minutes is refused before it is copied in; one the device can't
decode fails as `unsupportedFormat`. *In code:* `TinodeAttachmentLimits`,
`TinodeChat.attachmentLimits`, `FileTooLargeException`.

**Video trim**
The part of a video the user chooses to send, in its preview: a window over the video's frames,
as long as the **attachment limits** allow. It is cut when the video is compressed, so a video
within the limit is compressed too once trimmed, and is sent without going over the bitrate it
came with. *In code:* `VideoTrim`, `OutgoingAttachment.trim`, `VideoTrimBar`,
`TinodeAttachmentLimits.maxClip`.

**Media camera**
The in-app camera the attach menu's Camera opens: it takes a photo or records a video, with its
own switch between the two, and stops a video at the longest the limits allow. What it takes is
also saved to the device's photos (the **gallery save**), since the app keeps its own files
apart. *In code:* `MediaCameraScreen`, `CameraCapture`, `GallerySaver`.

**Upload**
Sending an attachment's file to the server over HTTP before its message goes; the server answers
with the file's `ref` and a deadline for a message to use it.
*In code:* `TinodeSession.upload`.

**Uploader**
The part of the outbox that uploads attachments, one at a time, each once its message leads its
chat, beside the drain that sends messages. *In code:* `CachedTinodeSession` (`_runUploads`).

**Staged file**
A copy of a file the user picked, kept in the app's own folder until the server has the message:
picker files can vanish. A photo or video is staged as picked, while its preview shows, then its
compressed copy, if it needs one, takes its place. *In code:* `FileStore.stage`,
`ChatSession.stageAttachment`, `OutgoingAttachment.stagedId`.

**File cache**
Downloaded files, and files the user sent, kept by their URL in the OS's cache folder (which the
OS may clear), one store per user beside the chat cache. *In code:* `FileStore`,
`ChatSession.fetchFile`, `attachmentFile`.

**Kept file**
A voice message's recording, sent or received, kept by its URL in the app's own folder rather
than the file cache: neither the OS nor pruning clears it, and it goes with its message, its chat,
or at logout. Playback only ever opens it, never the server's copy. *In code:*
`ChatSession.fetchFile` (`keep`), `FileStore.forget`, `voiceFile`.

**Recording panel**
What takes the composer's place while a voice message records: the recorded time and the live
waveform on top, then delete, pause or resume, and send. *In code:* `RecordingPanel`.

**Live waveform**
The waveform of a voice message as it records, one bar per level on a fixed loudness scale,
scrolling left as levels come. Not the bubble's waveform, which is drawn from the sent preview.
*In code:* `LiveVoiceWaveform`, `liveBarOf`.

**Recorded time**
How long a voice message being recorded has recorded, not counting its pauses: what the panel
shows, what is sent as its duration, and what counts towards the ten-minute limit.

**Attachment progress**
How far an outgoing attachment got: its **compression** (a fraction for a video, none for a
photo), then its upload (how much of the file has gone to the server). Reported a few times a
second at most and never stored; shown in numbers over the photo or video.
*In code:* `CompressProgress` and `UploadProgress` (outbox events), `AttachmentProgress`,
`AttachmentProgressController`, `AttachmentProgressRing`, `AttachmentProgressOverlay`.

## Calls

**Call stage**
Where this device's call stands: preparing, calling, ringing, incoming, connecting, connected,
ended. Not the server's **call state**, which the call message records.
*In code:* `CallStage`, `ActiveCall.stage`.

**Accept / decline**
What the user does with a ringing call. Declining is a hang-up before the call was accepted.
*Avoid:* "answer" for the user's action; the **answer** is the callee's WebRTC reply to the offer.

**Invite check**
How a call reaches a chat this session isn't attached to: `pres msg` on `me` makes the call
controller attach that chat and read the new message; if it starts a call nobody answered yet, it
rings and keeps the chat attached. A recent call that a catch-up brings gets one too: it may still
wait. *In code:* `CallController`, `CallInvite.findIn`.

**Host's ICE servers**
ICE servers the host gives for one call, besides the Tinode server's: usually a TURN server with
credentials made for the user. *In code:* `TinodeChat.iceServers`, `HostIceServers`,
`callIceServers`.

**Call layer**
The ringing screen or the call screen, drawn over every chat route. It isn't a route, so it closes
the keyboard itself when it appears. *In code:* `CallLayer`, `IncomingCallView`, `CallView`.

**Voice call / video call screen**
The call screen of each kind, always dark. *In code:* `VoiceCallView`, `VideoCallView`, both
under `CallView`.

**Minimized call / call bar**
A call the user shrank, with the chevron or Back, to use the chats meanwhile: a bar above the chat
routes shows it, and a tap brings it back. Each call starts full screen; a ringing call can't be
minimized. *In code:* `CallMinimized`, `CallBar`, `CallMinimizeButton`.

**Reconnecting (call)**
The WebRTC link between the two devices dropped during a connected call and may come back by
itself; the call goes on. Not the session's reconnecting, which the reconnecting title shows: a
dropped session ends the call. *In code:* `ActiveCall.reconnecting`, `CallReconnectingPill`.

**Lost call**
A connected call that ended because a connection dropped: the WebRTC link stayed down for
`callReconnectTimeout` or failed (`CallFailure.callLost`), or this device lost the chat server
(`CallFailure.connectionLost`). Its screen offers Call again. A call can never continue over a
new session: the Tinode server keeps a call's parties by session ID and ends the call when one
of those sessions goes. *In code:* `CallLostActions`, `CallController.callAgain`.

**Call record / call bubble**
How a call message shows in the chat: direction, voice or video, and how it went (duration,
missed, no answer, declined). The server's updates change this bubble instead of adding new ones.
*In code:* `CallRecord`, `ChatMessage.call`, `CallBubbleContent`.

**Call media**
The microphone, camera and WebRTC link of one call. *In code:* `CallMedia` (interface),
`WebRtcCallMedia`, `FakeCallMedia` in tests.

**Answered elsewhere**
Another device of the same user took the call; this one stops ringing without showing an ended
call.

**System call screen**
The phone's own call screens: CallKit on iOS, a self-managed Telecom connection on Android, with
its ringing notification and ongoing call notification. Every call is reported there, and what the
user does there (accept, decline, hang up, mute) comes back to the call controller. On Android it
also holds the microphone and camera in a foreground service while the call goes on.
*In code:* `SystemCalls` (interface), `CallKitSystemCalls`, `NoSystemCalls`, `FakeSystemCalls` in
tests; the host turns it off with `TinodeChatFeatures.systemCalls`. The host can also turn off
each kind of call (`voiceCalls`, `videoCalls`): no button, and no ringing for it here.
*Avoid:* "native call UI", "CallKit" for both platforms.

**Accepted from the system**
A call the user accepted on the system call screen that this session didn't know: rung by a push
while the app was closed or its session suspended. It shows as connecting at once, waits for the
session to connect, and joins if the call still waits, or ends. *In code:*
`CallController` (`_acceptFromSystem`), `SystemCalls.accepted`, `CallResources.awaitingServer`.

**Rung by the phone**
A call the system call screen rings for before the chat knows it: on iOS the host shows it for one of
Apple's call pushes (PushKit), even with the app closed. The chat takes it over once connected.
*In code:* `SystemCallRinging`, `CallController` (`_ringFromSystem`), `SystemCallInbox`.

**Call push**
A push about a call: `webrtc: started` for one that rings, later states as replacements of the call
message. Always `silent`. The host hands it to `TinodeCalls.handlePush` from its background
handler. *In code:* `TinodeCalls`, `handleCallPush`, `callPushLifetime`.

**Background hang-up**
Declining on the system call screen while the app is closed: a background isolate logs in with the
token the push handler was given and hangs up, so the caller sees it declined at once (Android).
*In code:* `hangUpDeclined`, `hangUpFromBackground`, `HangUpCredentials`.

## Push

The client's glossary defines **device token** (`dev`), **platform** (`platf`) and the **push
payload**.

**Push token**
The host's device token, passed to `TinodeChat(pushToken:)`. Registered for whoever logs in,
removed from the server on log out. *In code:* `PushTokenController`, `PushRegistration`.
*Avoid:* device ID.

**Push fetch**
What a new-message push does: the chat's new messages and delete log are fetched into the cache and
the **received marker** sent while attached, so the sender sees it delivered and the chat shows it offline. A message the
cache marked received already needs nothing. An open session of the app does it (**push relay**);
with that suspended, or the app closed, a **passive session** does, over a connection of its own,
within 15 s. It never shows the user online. A `read` push keeps the read
marker; a `sub` push fetches the new chat. The host passes every push to `TinodeMessages`, which
also names the notification from the cache and says whether to show one. *In code:*
`TinodeMessages`, `handleMessagePush`, `ChatSession.applyPush`, `ChatSession.applyPushApart`,
`TinodePushNames`, `pushNotifies`.

**Push relay**
The app's session taking a push from the push service's background isolate, through a port named
after the server, as long as the user is logged in. It answers at once that it took it; a port
that doesn't answer within a second is left by an app that is gone, and the background isolate
fetches alone. *In code:* `PushRelay`, `AppPushPort`, `relayToApp`.

**Passive session**
A cached session that only fetches: it never sends the outbox, uploads, compresses, seeds the call
log or prunes, since the app's own session may own the same files. It never attaches `me`, which is
what shows a user online. *In code:*
`CachedTinodeSession(passive: true)`, `TinodeConfig.background`.

**Requested chat**
A chat the host asked to open, e.g. from a tapped notification. It waits for the widget and a
login, then opens over the chat list. *In code:* `TinodeChatController.openChat`,
`RequestedChatController`.
