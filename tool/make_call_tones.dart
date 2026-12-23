// Writes the caller's two sounds to assets/sounds: run it from the package's
// root with `dart run tool/make_call_tones.dart`. They are made here, so they
// need no license. Each one loops, so its silence is part of the file.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _sampleRate = 16000;

/// How long a beep takes to rise and fall, so that it doesn't click.
const _fade = 0.012;

typedef _Beep = ({double start, double length, double hertz, double volume});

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
