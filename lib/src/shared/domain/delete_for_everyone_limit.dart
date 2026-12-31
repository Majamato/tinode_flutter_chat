import 'package:tinode_dart_client/tinode_dart_client.dart';

/// How long before the server's limit the app stops deleting for everyone,
/// for the request's way there and a phone clock that is a little slow.
const deleteForEveryoneMargin = Duration(seconds: 30);

/// The server's limit on deleting for everyone: `msg_delete_age` in its
/// config, which its `hi` tells. It holds for everyone, a group's owner too.
extension DeleteForEveryoneLimit on ServerInfo {
  /// Until when a message sent at [sentAt] can be deleted for everyone, or
  /// null when there is no limit. After it the server deletes nothing, but
  /// answers as if it had and tells the others that it did.
  DateTime? deletableForEveryoneUntil(DateTime sentAt) =>
      switch (raw['msgDelAge']) {
        final num seconds when seconds > 0 =>
          sentAt
              .add(Duration(seconds: seconds.floor()))
              .subtract(deleteForEveryoneMargin),
        _ => null,
      };
}
