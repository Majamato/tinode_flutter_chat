# Testing

## Layout

`test/` mirrors `lib/src/`: the tests for `lib/src/chats/domain/chat_state.dart` live in
`test/chats/domain/chat_state_test.dart`. On top of that:

| Folder | Holds |
|--------|-------|
| `test/support/` | `FakeTinodeSession`, fixtures, container and widget helpers |
| `test/architecture/` | Rules on the code itself: layer imports, one widget per file, no providers in widgets |
| `test/integration/` | Tests against a real Tinode server, tagged `integration` |

## Kinds of tests

| Kind | Tests | Tools |
|------|-------|-------|
| Domain | Pure rules: merging, counters, ordering, identity of unchanged state | plain `test` |
| Application | Providers with a fake session: loading, live updates, errors, lifecycle | `createTestContainer`, `loggedInContainer` |
| Data | `ClientTinodeSession` over an in-memory WebSocket; `ChatStore`, `CallLog` and `CachedTinodeSession` over an in-memory SQLite, or real files | `package:web_socket/testing.dart` `fakes()`, `NativeDatabase.memory()` |
| Widget | Screens and flows through `TinodeChat`, rebuild scope | `pumpTinodeChat`, `testWidgets` |
| Integration | The real client against a real server | `@Tags(['integration'])` |

## The fake session

`FakeTinodeSession` implements `TinodeSession` at model level, so tests read like the protocol
without JSON:

```dart
final session = FakeTinodeSession(
  chats: [chat(bob, name: 'Bob', lastSeq: 2, read: 1)],
  histories: {bob: [message(bob, 1), message(bob, 2)]},
);
final container = await loggedInContainer(session);

session.emitMessage(message(bob, 3));             // server traffic
session.emitPresence(const PresMessage(...));
session.dropConnection();                         // the socket goes away
session.holdHistory = Completer();                // hold a load to test races
session.failPublish = const ServerException(403, 'denied');
expect(session.calls, contains('markRead $bob 3'));   // what the app sent
```

- Passwords default to `alice` / `alice123`; the token is `token-<userId>`.
- `publish` assigns the next seq and echoes the message back like the server (`echo = false` to
  turn that off).
- `startCall` publishes a call message like `publish`; `sendCallEvent` logs `call <topic> <seq>
  <event>` (payloads in `callPayloads`) and throws while not connected. `emitInfo` pushes call
  events, `serverInfo` sets the ICE servers (one fake STUN server by default),
  `attachCount(topic)` shows how many attaches hold a topic, and `refuseAttach` lists the topics
  `attach` refuses with a 403.
- `deleteMessages` deletes from the history and logs `delete <topic> <low>-<high>[ hard]`;
  `recordDeletion` does the same as another device would, and `deleteLog` answers from it.
  `failDelete` refuses the next one. `publishHeads` keeps each `publish` head; `loseNextAck`
  stores a message but throws instead of answering, like a drop before the ack.
- `found[query]` is what `find` answers for the exact `fnd` query (`bob,basic:bob` for the input
  `bob`); `holdFind` holds it and `failFind` refuses the next one. `createGroup` names groups
  `grpNew1`, `grpNew2`…, adds them to `chats` (as the next sync would show them) and holds one
  attach; `failCreateGroup` refuses the next one. `addMember` records `addedMembers[topic]`, adds
  to `memberLists[topic]` when the test gave one (a 304 for who is in it), and refuses the users in
  `refuseMembers` with a 403. `updateGroup` changes the group in `chats`; `holdUpdateGroup` holds it
  and `failUpdateGroup` refuses the next one.
- While not `Connected`, `attach`, `chatList`, `history`, `publish`, `deleteMessages`,
  `deleteLog`, `find`, `createGroup` and `addMember` throw `ConnectionClosedException`, like the
  client.
- `upload` stores files in `files` under `/v0/file/s/fakeN.<ext>` and `download` serves them;
  put files there to receive them. Like the client, both need a login (`loggedIn`, set by the
  logins; `StateError` without one) but not a live link. `holdUpload` holds an upload (an abort
  ends it), `uploadSteps` lets the test report each step of its progress, `uploadChunk` reports
  progress in chunks, `uploadLifetime` sets how long a ref is good for, and `failUpload` /
  `failDownload` refuse the next one (a `ServerException`, or a `ServerUnreachableException` for
  no network).
- `restoreWith(token)` starts it like `TinodeClient.restore`: reconnecting, then logged in once
  `reachable` (the default) or when the test calls `comeOnline()`. `restoreTo(session)` makes a
  `SessionRestorer` of it.
- Its streams and `closed` deliver synchronously. A fake made in `setUp` lives outside a widget
  test's fake-async zone, where async callbacks would never run.

## Fake call media

Calls get `FakeCallMedia` instead of WebRTC: `createTestContainer`, `loggedInContainer` and
`pumpTinodeChat` pass `FakeCallMedia.new` unless you give them a `callMedia`. Use a
`FakeCallMediaFactory` to reach the media a call created:

```dart
final media = FakeCallMediaFactory();
final container = await loggedInContainer(session, callMedia: media.call);
await container.read(callControllerProvider.notifier).start(bob, audioOnly: true);

media.last.emitLink(CallLinkState.connected);    // what WebRTC would report
expect(media.last.log, contains('open audio'));  // what the call asked of it
```

Its offer and answer are the fixed strings `local offer` and `local answer`. `CallVideoView` draws
nothing in widget tests (the plugin isn't there), so call screens can be pumped like any other.

## Fake system calls

The phone's call screens are a `FakeSystemCalls` in tests: `createTestContainer`,
`loggedInContainer` and `pumpTinodeChat` make one unless you pass `systemCalls`. It records each
report in `log` (`ring usrBob 4 video Bob 30s`, `acceptedInApp usrBob 4`, `end usrBob 4 missed`),
and `emit` acts on the system's screen:

```dart
final system = FakeSystemCalls();
final container = await loggedInContainer(session, systemCalls: system);
system.emit(const SystemCallAccepted(topic: bob, seq: 4, audioOnly: false));
```

`acceptedCalls` are the calls accepted before the app started. `handleCallPush` takes the fake
and a `MemoryChatStoreOpener` directly (`test/calls/application/call_push_handler_test.dart`).

## Motion in tests

`pumpTinodeChat` turns on Reduce motion (`reduceMotion: true`): the call screens loop for as long
as they show (the blobs, the avatar rings, the dots of "Ringing…"), and so does a skeleton's
shimmer, so `pumpAndSettle` would never settle on them. A test about motion passes `reduceMotion: false` and pumps frames instead of
settling; "the call screen moves" in `call_layer_test.dart` checks them that way.

To seed the cache before the widget opens, open the user's store from a shared
`MemoryChatStoreOpener` first and put the chats as well as their messages: a new session prunes
messages of chats the store doesn't list.

## The cache in tests

Every container gets its own `MemoryChatStoreOpener` (`createTestContainer`, `pumpTinodeChat`),
so tests run through `CachedTinodeSession` like the app. Share one opener between two containers
to test an offline start: remember the user with `rememberUser`, open a first container online to
fill the cache, then a second with `session.reachable = false` (see
`test/offline/cold_start_test.dart`). `test/flutter_test_config.dart` silences drift's warning about
several in-memory databases.

`holdChatList` holds a chat list sync, and `failDeleteLog` refuses the next read of the delete log.

## The call log in tests

The call log can't be fetched again, so it is tested harder than the cache:

- `test/offline/data/call_log_test.dart`: the log alone.
- `test/support/cached_calls_oracle.dart` keeps, word for word, the query the cache answered with
  before the log. Where nothing was logged out or pruned the log must match it. Don't improve it.
- `test/offline/data/call_log_model_test.dart`: random days with the app through the real session
  and SQLite, each step checked against a plain model. Each day also runs with a log that always
  fails, and the cache must come out the same. A failure prints its seed and steps. When the
  session gains an operation, add it there.
- `test/offline/data/call_log_file_test.dart`: the real `DeviceChatStoreOpener` on real files in
  a temporary folder (give it `directory:`). It answers `path_provider`'s channel because drift
  asks it for a temporary folder.
- `DatabaseFault` (`test/support/faulty_database.dart`) makes a real database fail, half way
  through a batch too, or holds a batch so a test can act in the middle of it:
  `NativeDatabase.memory().interceptWith(fault)`. `FaultyStoreOpener` puts it behind a whole app.
- `test/session/application/call_log_lifecycle_test.dart` goes through every way a session ends.
- `test/support/stored_calls.dart`: `calls()` and `storedCalls()` read the whole log by chat and
  seq, the order the tests compare. `storesWithCalls` hands an opener whose log already holds
  more calls than a catch-up fetches (32 per chat), to test the paging of the calls history and
  the call search; in a widget test, call it inside `tester.runAsync`.
- `test/integration/call_log_test.dart` runs on the real server. A direct chat gives its members
  no `D`, so a peer's "delete for everyone" stays their own: deletions that reach a user come from
  their other devices.

`drift_schemas/` holds the schema of each version (`dart run drift_dev schema dump
lib/src/offline/data/chat_database.dart drift_schemas/`). Dump it again when the schema version
goes up, regenerate the test helpers (`dart run drift_dev schema generate drift_schemas/
test/offline/data/generated_migrations/`), and add the step to
`test/offline/data/chat_database_migration_test.dart`: the schema it migrates to, and the data a
cache of the older version keeps.

The call log has its own in `drift_schemas/call_log/`, helpers in
`test/offline/data/generated_call_log_migrations/`, and its steps in
`test/offline/data/call_log_database_migration_test.dart`. A file of it can't be rebuilt, so every
step must keep its rows.

## Files in tests

Containers and `pumpTinodeChat` get a `MemoryFileStoreOpener` (files in memory, shown with
`Image.memory`), an opener that opens nothing (`fileOpener`: pass your own to record what was
opened) and a `FakeAttachmentPicker`: set its `next` file (`pickedFile`, `pickedText`; `pngBytes`
is a real 3×2 PNG) before tapping an entry of the attach menu, and `hasCamera` to drop the Camera
entry. Data tests give `CachedTinodeSession` a `MemoryFileStore` and check `isCached` and
`stagedIds`.

## Widget tests

```dart
await pumpTinodeChat(tester, session, credentials: TinodeCredentials.token(session.token));
await tester.tap(find.text('Bob'));
await tester.pumpAndSettle();
```

- `pumpTinodeChat` leaves the tab bar off (`tabBar: false`), so the chat list is the first route
  and its header has the account menu; pass `tabBar: true` to test the shell, and `appearance:`
  (`TinodeAppearance.inMemory`, with `slate` and `plum` from `support/test_palettes.dart`) and
  `appearanceExtra:` for the Appearance screen. Find a tab by its label under `HomeTabBar`.
- After `enterText`, `pump()` once before tapping a button that enables on input.
- `pumpAndSettle` times out while a progress indicator spins. Make sure the fake answers (it does by
  default) or use `pump()`.
- Check rebuild scope with `debugOnRebuildDirtyWidget` (see `chat_list_rebuild_test.dart`) when you
  change what a widget watches.

## Integration tests

They run against the local server from `../tinode-tests` and are skipped by default
(`dart_test.yaml`).

```sh
(cd ../tinode-tests && docker compose up -d)    # web UI at http://localhost:6060/
fvm flutter test --tags integration --run-skipped --concurrency=1
```

- Users: `alice` / `alice123`, `bob` / `bob123`, … (password = name + `123`).
- API key: `AQEAAAABAAD_rAp4DJh05a1HAwFT3A6K`.
- From the Android emulator the host is `10.0.2.2`, not `localhost`.
- Use plain `test()`, not `testWidgets()`: widget tests block real network access.
- `call_test.dart` needs the server's ICE servers (`ICE_SERVERS_FILE` in `../tinode-tests`). It
  places real calls between alice and bob with fake media: the server only relays the WebRTC setup,
  so the whole call flow runs without audio. A fake link that drops (`emitLink(disconnected)`)
  shows the call reconnecting while the server keeps it going; alice's socket, cut through
  `SeverableConnector`, shows that the server ends a call whose session dropped.
- `offline_test.dart` takes bob's phone offline and back (`goOffline`, `goOnline`) while alice writes
  and calls, once with a socket that opens after the attempt that replaced it, and while a call rings.
- `email_test.dart` is tagged `smtp`, not `integration`: it needs the server's mail override, which
  requires an email at sign-up and so breaks the other suites. Start it with
  run `fvm flutter test --tags smtp --run-skipped`, then go back with `docker compose up -d`.
- `account_test.dart` signs up throwaway users (`signUp`) and deletes them when the test ends, so
  runs leave no accounts behind. Use it for anything that changes a user: never rename or delete
  the sample users.

## Manual check with the example app

```sh
cd example && fvm flutter run -d linux
# Android emulator: fvm flutter run --dart-define=TINODE_SERVER=ws://10.0.2.2:6060
```

1. Log in as `alice`; the chat list shows unread counts.
2. In the web UI (http://localhost:6060/) log in as `bob` and message alice: alice's badge goes up
   and the chat moves to the top.
3. Open the chat: the message is there, and the badge clears.
4. Reply from the app: bob sees it in the web UI.

The sound of a message, on an Android phone and an iPhone (an emulator doesn't tell):

- With the chat open, bob writes: a short, soft sound, at once. Alice's own messages make none.
- In silent mode there is none. Music goes on. With headphones on, note where it plays.
- Then play a voice message and a video, and call: they sound as before, on the iPhone with the silent
  switch on too.

Calls need two devices, or one device and the web UI (http://localhost:6060/ on the computer that
runs the server; browsers only give camera and microphone to `localhost` or https):

5. From the app, start a voice call to bob: the web UI rings. Accept it there and talk; hang up
   from either side. The chat shows the call with its duration.
6. Call alice from the web UI while the app shows the chat list: the app rings. Decline: the web
   UI shows the call as declined.
7. A video call on a phone on mobile data, to the web UI on Wi-Fi, goes through the TURN server;
   its traffic shows in the TURN provider's dashboard.

The phone's call screens (Android emulator or device, or an iPhone):

8. Call the app while it is open: the system's ringing notification (CallKit's banner on iOS)
   shows over the app's ringing screen. Decline from the notification: the caller sees it
   declined. Call again and accept in the app: the notification goes away.
9. In the call, go to the home screen: an ongoing call notification stays (Android:
   `adb shell dumpsys activity services <app id>` shows the foreground service with the
   microphone, and the camera for video). Hang up from it.
10. Within 15 s of leaving the app, call it: the ringing notification shows. Accept there: the
    app opens on the call.
11. On iOS, accept from the lock screen and talk: two-way audio checks the AppDelegate's audio
    session wiring.

Ringing from a push needs the server's FCM adapter (`FCM_CRED_FILE` and the project in
`../tinode-tests`) and a host app with Firebase; `call_push_handler_test.dart` covers it
otherwise.
