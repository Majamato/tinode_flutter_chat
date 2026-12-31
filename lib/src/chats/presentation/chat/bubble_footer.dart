import 'package:flutter/material.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_receipt.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/message_status_icon.dart';
import 'package:tinode_flutter_chat/src/offline/domain/outgoing_message.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/chat_time_format.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';

/// The time of a message, after "Edited" if it was, and, on the user's own,
/// its status.
class BubbleFooter extends StatelessWidget {
  const BubbleFooter({
    required this.time,
    required this.color,
    this.own = false,
    this.edited = false,
    this.status,
    this.receipt,
    this.readColor,
    super.key,
  });

  final DateTime time;

  /// The colour of the time and ticks: the theme's own or peer meta
  /// colour, or white over a photo.
  final Color color;

  /// Says that the message was edited.
  final bool edited;

  /// Shows the status: [status] while in the outbox, else [receipt].
  final bool own;
  final OutgoingStatus? status;
  final MessageReceipt? receipt;

  /// The ticks of a read message; the theme's `readReceiptColor` when null.
  final Color? readColor;

  @override
  Widget build(BuildContext context) {
    final sent = MaterialLocalizations.of(context).messageTime(time);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          edited ? '${TinodeChatStrings.of(context).edited} $sent' : sent,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
        if (own) ...[
          const SizedBox(width: 4),
          MessageStatusIcon(
            status: status,
            receipt: receipt,
            color: color,
            readColor: readColor,
          ),
        ],
      ],
    );
  }
}
