// Writes the chat's sounds to assets/sounds: run it from the package's root
// with `dart run tool/make_sounds.dart`. They are made here, so they need no
// license. The caller's two loop, so their silence is part of the file.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _sampleRate = 16000;

/// How long a beep takes to rise and fall, so that it doesn't click.
const _fade = 0.012;

typedef _Beep = ({double start, double length, double hertz, double volume});

/// A note that dies away like a plucked string. The larger its decay, the
/// shorter it rings.
typedef _Pluck = ({
  double start,
  double length,
  double hertz,
  double decay,
  double volume,
});

/// How long a pluck takes to reach its full volume.
const _attack = 0.004;

void main() {
  // Trying to reach the other phone: a soft double blip.
  _write('call_trying.wav', 2, const [
    (start: 0, length: 0.09, hertz: 620, volume: 0.16),
    (start: 0.19, length: 0.09, hertz: 620, volume: 0.16),
  ]);
  // The other phone rings: the ringback tone of European phones.
  _write('call_ringing.wav', 4.5, const [
    (start: 0, length: 1.5, hertz: 425, volume: 0.22),
  ]);
  // A message arrives in the open chat: two soft notes, the second higher.
  _writePlucks('message_received.wav', 0.32, const [
    (start: 0, length: 0.2, hertz: 660, decay: 20, volume: 0.17),
    (start: 0.08, length: 0.23, hertz: 880, decay: 18, volume: 0.17),
  ]);
}

void _writePlucks(String name, double seconds, List<_Pluck> plucks) {
  final mix = Float64List((seconds * _sampleRate).round());
  for (final pluck in plucks) {
    final first = (pluck.start * _sampleRate).round();
    final count = (pluck.length * _sampleRate).round();
    for (var i = 0; i < count; i++) {
      final time = i / _sampleRate;
      final rise = min(1, time / _attack);
      final fall = min(1, (pluck.length - time) / _fade);
      mix[first + i] +=
          pluck.volume *
          rise *
          fall *
          exp(-pluck.decay * time) *
          sin(2 * pi * pluck.hertz * time);
    }
  }
  _save(
    name,
    Int16List.fromList([for (final value in mix) (32767 * value).round()]),
  );
}

void _write(String name, double seconds, List<_Beep> beeps) {
  final samples = Int16List((seconds * _sampleRate).round());
  for (final beep in beeps) {
    final first = (beep.start * _sampleRate).round();
    final count = (beep.length * _sampleRate).round();
    for (var i = 0; i < count; i++) {
      final time = i / _sampleRate;
      final edge = min(time, beep.length - time);
      final fade = edge >= _fade ? 1.0 : (1 - cos(pi * edge / _fade)) / 2;
      samples[first +
          i] = (32767 * beep.volume * fade * sin(2 * pi * beep.hertz * time))
          .round();
    }
  }
  _save(name, samples);
}

void _save(String name, Int16List samples) {
  final data = ByteData(samples.length * 2);
  for (final (i, sample) in samples.indexed) {
    data.setInt16(i * 2, sample, Endian.little);
  }
  File('assets/sounds/$name').writeAsBytesSync([
    ..._header(data.lengthInBytes),
    ...data.buffer.asUint8List(),
  ]);
}

/// The header of a WAV file: 16-bit PCM, one channel.
Uint8List _header(int dataLength) {
  final header = ByteData(44);
  void text(int offset, String value) {
    for (final (i, unit) in value.codeUnits.indexed) {
      header.setUint8(offset + i, unit);
    }
  }

  text(0, 'RIFF');
  header.setUint32(4, 36 + dataLength, Endian.little);
  text(8, 'WAVEfmt ');
  header
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, _sampleRate, Endian.little)
    ..setUint32(28, _sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  header.setUint32(40, dataLength, Endian.little);
  return header.buffer.asUint8List();
}
