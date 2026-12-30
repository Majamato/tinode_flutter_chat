// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message_sound_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How the sound of a message plays: silent, unless `createTinodeContainer`
/// overrides it with the device's; tests override it with a fake.

@ProviderFor(messageSoundFactory)
final messageSoundFactoryProvider = MessageSoundFactoryProvider._();

/// How the sound of a message plays: silent, unless `createTinodeContainer`
/// overrides it with the device's; tests override it with a fake.

final class MessageSoundFactoryProvider
    extends
        $FunctionalProvider<
          MessageSoundFactory,
          MessageSoundFactory,
          MessageSoundFactory
        >
    with $Provider<MessageSoundFactory> {
  /// How the sound of a message plays: silent, unless `createTinodeContainer`
  /// overrides it with the device's; tests override it with a fake.
  MessageSoundFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'messageSoundFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$messageSoundFactoryHash();

  @$internal
  @override
  $ProviderElement<MessageSoundFactory> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MessageSoundFactory create(Ref ref) {
    return messageSoundFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MessageSoundFactory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MessageSoundFactory>(value),
    );
  }
}

String _$messageSoundFactoryHash() =>
    r'3c3a1e2589366f24651e54097cc3b750a658de42';

/// The sound of a message, for as long as the container lives.

@ProviderFor(messageSound)
final messageSoundProvider = MessageSoundProvider._();

/// The sound of a message, for as long as the container lives.

final class MessageSoundProvider
    extends $FunctionalProvider<MessageSound, MessageSound, MessageSound>
    with $Provider<MessageSound> {
  /// The sound of a message, for as long as the container lives.
  MessageSoundProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'messageSoundProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$messageSoundHash();

  @$internal
  @override
  $ProviderElement<MessageSound> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MessageSound create(Ref ref) {
    return messageSound(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MessageSound value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MessageSound>(value),
    );
  }
}

String _$messageSoundHash() => r'b86afb7bf51c47704f19f804dc9770d5eece0bf3';

/// Plays a sound when someone else's message arrives in the open chat
/// [topic], also a muted one, as no notification tells of it. Only live
/// messages sound, not those fetched as the chat opens or catches up.
///
/// It is silent while the app is hidden, when a push notifies instead, and
/// during a call or a recording, which the microphone would pick it up in.

@ProviderFor(MessageSoundController)
final messageSoundControllerProvider = MessageSoundControllerFamily._();

/// Plays a sound when someone else's message arrives in the open chat
/// [topic], also a muted one, as no notification tells of it. Only live
/// messages sound, not those fetched as the chat opens or catches up.
///
/// It is silent while the app is hidden, when a push notifies instead, and
/// during a call or a recording, which the microphone would pick it up in.
final class MessageSoundControllerProvider
    extends $NotifierProvider<MessageSoundController, void> {
  /// Plays a sound when someone else's message arrives in the open chat
  /// [topic], also a muted one, as no notification tells of it. Only live
  /// messages sound, not those fetched as the chat opens or catches up.
  ///
  /// It is silent while the app is hidden, when a push notifies instead, and
  /// during a call or a recording, which the microphone would pick it up in.
  MessageSoundControllerProvider._({
    required MessageSoundControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'messageSoundControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$messageSoundControllerHash();

  @override
  String toString() {
    return r'messageSoundControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  MessageSoundController create() => MessageSoundController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MessageSoundControllerProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$messageSoundControllerHash() =>
    r'f97ec4f06a3ee951926e689459975d3524d818c2';

/// Plays a sound when someone else's message arrives in the open chat
/// [topic], also a muted one, as no notification tells of it. Only live
/// messages sound, not those fetched as the chat opens or catches up.
///
/// It is silent while the app is hidden, when a push notifies instead, and
/// during a call or a recording, which the microphone would pick it up in.

final class MessageSoundControllerFamily extends $Family
    with
        $ClassFamilyOverride<MessageSoundController, void, void, void, String> {
  MessageSoundControllerFamily._()
    : super(
        retry: null,
        name: r'messageSoundControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Plays a sound when someone else's message arrives in the open chat
  /// [topic], also a muted one, as no notification tells of it. Only live
  /// messages sound, not those fetched as the chat opens or catches up.
  ///
  /// It is silent while the app is hidden, when a push notifies instead, and
  /// during a call or a recording, which the microphone would pick it up in.

  MessageSoundControllerProvider call(String topic) =>
      MessageSoundControllerProvider._(argument: topic, from: this);

  @override
  String toString() => r'messageSoundControllerProvider';
}

/// Plays a sound when someone else's message arrives in the open chat
/// [topic], also a muted one, as no notification tells of it. Only live
/// messages sound, not those fetched as the chat opens or catches up.
///
/// It is silent while the app is hidden, when a push notifies instead, and
/// during a call or a recording, which the microphone would pick it up in.

abstract class _$MessageSoundController extends $Notifier<void> {
  late final _$args = ref.$arg as String;
  String get topic => _$args;

  void build(String topic);
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    element.handleCreate(ref, () => build(_$args));
  }
}
