import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Sink minimale per raccogliere il [Digest] finale di una conversione a chunk
/// senza dipendere direttamente da `package:convert`.
class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

/// Calcola l'MD5 esadecimale (minuscolo) di un [file] in streaming, senza
/// caricare l'intero contenuto in memoria.
Future<String> computeFileMd5(File file) async {
  final output = _DigestSink();
  final input = md5.startChunkedConversion(output);
  await for (final chunk in file.openRead()) {
    input.add(chunk);
  }
  input.close();
  final digest = output.value;
  if (digest == null) {
    throw StateError('Calcolo MD5 fallito per ${file.path}');
  }
  return digest.toString();
}

/// Calcola l'MD5 esadecimale (minuscolo) di una sequenza di byte in memoria.
String computeBytesMd5(List<int> bytes) => md5.convert(bytes).toString();

/// Scrive [bytes] su [target] in modo atomico passando da un file temporaneo
/// nella stessa directory, con `flush` prima della rinomina.
Future<void> writeBytesAtomic(File target, List<int> bytes) async {
  await target.parent.create(recursive: true);
  final temp = File(
    '${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}',
  );
  IOSink? sink;
  try {
    sink = temp.openWrite();
    sink.add(bytes);
    await sink.flush();
    await sink.close();
    sink = null;
    await temp.rename(target.path);
  } catch (_) {
    await sink?.close();
    if (await temp.exists()) {
      await temp.delete();
    }
    rethrow;
  }
}

/// Scrive [content] (UTF-8) su [target] in modo atomico.
Future<void> writeStringAtomic(File target, String content) =>
    writeBytesAtomic(target, utf8.encode(content));
