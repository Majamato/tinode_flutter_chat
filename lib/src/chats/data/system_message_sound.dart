import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tinode_flutter_chat/src/chats/domain/message_sound.dart';

/// Reads one of the app's assets, as Flutter's `rootBundle.load` does.
typedef AssetLoader = Future<ByteData> Function(String key);

/// [MessageSound] as a system sound of iOS (System Sound Services), Apple's
/// way to play a short sound of the interface.
///
/// A player would need the app's one audio session, which voice messages,
/// videos, the camera and calls set up each for themselves. A system sound
/// leaves it alone.
final class SystemMessageSound implements MessageSound {
  SystemMessageSound(this._loadAsset);

  static const _asset =
      'packages/tinode_flutter_chat/assets/sounds/message_received.wav';

  final AssetLoader _loadAsset;
  late final _services = _SystemSoundServices();
  int? _sound;
  var _disposed = false;

  /// The plays run one after another: the first one registers the sound.
  Future<void> _steps = Future.value();

  @override
  void play() => _steps = _steps.then((_) => _play());

  Future<void> _play() async {
    try {
      final sound = _sound ??= _disposed ? null : await _register();
      if (sound != null && !_disposed) {
        _services.play(sound);
      }
    } on Object catch (e, stackTrace) {
      _log(e, stackTrace);
    }
  }

  /// iOS only takes a file, so the asset becomes one.
  Future<int> _register() async {
    final data = await _loadAsset(_asset);
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/message_received.wav');
    await file.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return _services.create(file.path);
  }

  @override
  void dispose() {
    _disposed = true;
    _steps = _steps.then((_) {
      if (_sound case final sound?) {
        _sound = null;
        _services.dispose(sound);
      }
    });
  }

  static void _log(Object error, StackTrace stackTrace) => log(
    'Could not play the sound of a message',
    name: 'tinode_flutter_chat',
    error: error,
    stackTrace: stackTrace,
  );
}

/// The C functions of iOS behind a system sound. Their signatures are
/// Apple's: a wrong one crashes the app, so check its documentation before
/// changing any.
final class _SystemSoundServices {
  static final _audioToolbox = DynamicLibrary.open(
    '/System/Library/Frameworks/AudioToolbox.framework/AudioToolbox',
  );
  static final _coreFoundation = DynamicLibrary.open(
    '/System/Library/Frameworks/CoreFoundation.framework/CoreFoundation',
  );

  /// `CFURLRef (CFAllocatorRef, const UInt8 *, CFIndex, Boolean)`.
  final Pointer<Void> Function(Pointer<Void>, Pointer<Uint8>, int, int)
  _createUrl = _coreFoundation
      .lookup<
        NativeFunction<
          Pointer<Void> Function(Pointer<Void>, Pointer<Uint8>, Long, Uint8)
        >
      >('CFURLCreateFromFileSystemRepresentation')
      .asFunction();

  /// `void (CFTypeRef)`.
  final void Function(Pointer<Void>) _release = _coreFoundation
      .lookup<NativeFunction<Void Function(Pointer<Void>)>>('CFRelease')
      .asFunction();

  /// `OSStatus (CFURLRef, SystemSoundID *)`.
  final int Function(Pointer<Void>, Pointer<Uint32>) _create = _audioToolbox
      .lookup<NativeFunction<Int32 Function(Pointer<Void>, Pointer<Uint32>)>>(
        'AudioServicesCreateSystemSoundID',
      )
      .asFunction();

  /// `void (SystemSoundID, void (^)(void))`.
  final void Function(int, Pointer<Void>) _play = _audioToolbox
      .lookup<NativeFunction<Void Function(Uint32, Pointer<Void>)>>(
        'AudioServicesPlaySystemSoundWithCompletion',
      )
      .asFunction();

  /// `OSStatus (SystemSoundID)`.
  final int Function(int) _dispose = _audioToolbox
      .lookup<NativeFunction<Int32 Function(Uint32)>>(
        'AudioServicesDisposeSystemSoundID',
      )
      .asFunction();

  /// Registers the sound file at [path], and returns its ID.
  int create(String path) => using((arena) {
    final bytes = utf8.encode(path);
    final buffer = arena<Uint8>(bytes.length)
      ..asTypedList(bytes.length).setAll(0, bytes);
    final url = _createUrl(nullptr, buffer, bytes.length, 0);
    if (url == nullptr) {
      throw const FileSystemException('Not a path for iOS');
    }
    try {
      final id = arena<Uint32>();
      final status = _create(url, id);
      if (status != 0) {
        throw FileSystemException('iOS refused the sound: $status');
      }
      return id.value;
    } finally {
      _release(url);
    }
  });

  /// Plays [sound] at once and returns, with nothing to call at its end.
  void play(int sound) => _play(sound, nullptr);

  void dispose(int sound) => _dispose(sound);
}
