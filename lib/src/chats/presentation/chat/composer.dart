import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tinode_flutter_chat/src/attachments/presentation/attachment_error_message.dart';
import 'package:tinode_flutter_chat/src/chats/application/editing_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/send_controller.dart';
import 'package:tinode_flutter_chat/src/chats/application/typing_controller.dart';
import 'package:tinode_flutter_chat/src/chats/domain/edited_message.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/attach_button.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/editing_bar.dart';
import 'package:tinode_flutter_chat/src/chats/presentation/chat/send_button.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/glass_surface.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/l10n/tinode_chat_strings.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/message_field.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/notice/chat_notices.dart';
import 'package:tinode_flutter_chat/src/shared/presentation/theme/tinode_chat_theme.dart';
import 'package:tinode_flutter_chat/src/voice/application/voice_recorder_controller.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_failure.dart';
import 'package:tinode_flutter_chat/src/voice/domain/voice_recorder_state.dart';
import 'package:tinode_flutter_chat/src/voice/presentation/recording_panel.dart';
import 'package:tinode_flutter_chat/src/voice/presentation/voice_failure_message.dart';

/// Three pieces of glass floating over the messages: the round attach
/// button, the [MessageField] and the round send button. Typing and sending
/// never rebuild it: the button watches both on its
/// own. Typing tells the other members. A failed send, or a refused
/// attachment, shows a notice and keeps the text. Its buttons count as
/// the field, so a tap on them leaves the keyboard open.
///
/// The send button's mic records a voice message: the recording panel
/// (delete, pause or resume, send), on one piece of glass, takes the
/// composer's place, growing on the spring, until the recording is sent or
/// deleted; the field keeps its text meanwhile. Hiding the app drops the
/// recording, paused or not.
///
/// While a message is edited ([EditingController]), the [EditingBar] shows
/// above the field, which holds the message's text, and only saving is left:
/// nothing to attach or record, and no typing told. What the user was
/// writing before is back afterwards.
class Composer extends ConsumerStatefulWidget {
  const Composer({required this.topic, super.key});

  final String topic;

  @override
  ConsumerState<Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<Composer> {
  /// From the screen's sides.
  static const _side = 8.0;

  final _text = TextEditingController();
  final _focus = FocusNode();

  /// What the field held before editing took it.
  TextEditingValue _draft = TextEditingValue.empty;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _cancelRecording);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  VoiceRecorderController get _recorder =>
      ref.read(voiceRecorderControllerProvider(widget.topic).notifier);

  Future<void> _record() async {
    final failure = await _recorder.start();
    if (!mounted) {
      return;
    }
    if (failure != null) {
      _showVoiceFailure(failure);
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        TinodeChatStrings.of(context).recordingVoiceMessage,
        Directionality.of(context),
      ),
    );
  }

  Future<void> _sendRecording() async {
    final failure = await _recorder.send();
    if (!mounted) {
      return;
    }
    if (failure != null) {
      _showVoiceFailure(failure);
    } else {
      unawaited(HapticFeedback.mediumImpact());
    }
  }

  void _cancelRecording() => unawaited(_recorder.cancel());

  Future<void> _pauseRecording() async {
    final failure = await _recorder.pause();
    _afterPauseOrResume(failure);
  }

  Future<void> _resumeRecording() async {
    final failure = await _recorder.resume();
    _afterPauseOrResume(failure);
  }

  void _afterPauseOrResume(VoiceFailure? failure) {
    if (!mounted) {
      return;
    }
    if (failure != null) {
      _showVoiceFailure(failure);
    } else {
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _showVoiceFailure(VoiceFailure failure) {
    final message = voiceFailureMessage(TinodeChatStrings.of(context), failure);
    ChatNotices.of(context).failure(message);
  }

  EditingController get _editing =>
      ref.read(editingControllerProvider(widget.topic).notifier);

  Future<void> _send() async {
    final edited = ref.read(editingControllerProvider(widget.topic));
    if (edited != null && _text.text.trim() == edited.text.trim()) {
      return _editing.finish();
    }
    final sender = ref.read(sendControllerProvider(widget.topic).notifier);
    final sent = edited == null
        ? await sender.send(_text.text)
        : await sender.edit(edited.seq, _text.text);
    if (sent && mounted) {
      if (edited == null) {
        _text.clear();
      } else {
        _editing.finish();
      }
      unawaited(HapticFeedback.lightImpact());
    }
  }

  void _onEditing(EditedMessage? previous, EditedMessage? next) {
    if (previous == null) {
      _draft = _text.value;
    }
    if (next == null) {
      _text.value = _draft;
      _draft = TextEditingValue.empty;
      return;
    }
    _text.value = TextEditingValue(
      text: next.text,
      selection: TextSelection.collapsed(offset: next.text.length),
    );
    _focus.requestFocus();
  }

  void _onTyped(String _) {
    if (ref.read(editingControllerProvider(widget.topic)) == null) {
      ref.read(typingControllerProvider(widget.topic).notifier).typed();
    }
  }

  void _onSubmitted(String _) => unawaited(_send());

  void _onSendState(AsyncValue<void>? previous, AsyncValue<void> next) {
    if (next case AsyncError(:final error) when previous is! AsyncError) {
      final message = attachmentErrorMessage(
        TinodeChatStrings.of(context),
        error,
      );
      ChatNotices.of(context).failure(message);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(sendControllerProvider(widget.topic), _onSendState)
      ..listen<EditedMessage?>(
        editingControllerProvider(widget.topic),
        _onEditing,
      );
    final edited = ref.watch(editingControllerProvider(widget.topic));
    final recording = ref.watch(
      voiceRecorderControllerProvider(
        widget.topic,
      ).select((s) => s is VoiceRecording),
    );
    final theme = TinodeChatTheme.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    final body = recording
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: _side),
            child: GlassSurface(
              radius: theme.composerRadius,
              child: RecordingPanel(
                topic: widget.topic,
                onDelete: _cancelRecording,
                onPause: () => unawaited(_pauseRecording()),
                onResume: () => unawaited(_resumeRecording()),
                onSend: () => unawaited(_sendRecording()),
              ),
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: _side),
            child: TextFieldTapRegion(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (edited != null)
                    EditingBar(text: edited.text, onCancel: _editing.finish),
                  Row(
                    // The field keeps its state as the bar comes and goes.
                    key: const ValueKey('field'),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 8,
                    children: [
                      if (edited == null) AttachButton(topic: widget.topic),
                      Expanded(
                        key: const ValueKey('text'),
                        child: MessageField(
                          controller: _text,
                          focusNode: _focus,
                          hintText: TinodeChatStrings.of(context).messageHint,
                          onChanged: _onTyped,
                          onSubmitted: _onSubmitted,
                        ),
                      ),
                      SendButton(
                        topic: widget.topic,
                        text: _text,
                        editing: edited != null,
                        onSend: _send,
                        onRecord: () => unawaited(_record()),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
    // AnimatedSize can't run with no duration, so Reduce motion skips it.
    if (still) {
      return body;
    }
    return AnimatedSize(
      duration: theme.springDuration,
      curve: theme.springCurve,
      alignment: Alignment.bottomCenter,
      child: body,
    );
  }
}
