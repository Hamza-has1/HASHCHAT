import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class UploadedMediaResult {
  const UploadedMediaResult({
    this.storagePath,
    this.signedUrl,
    this.inlineBase64,
    this.byteSize = 0,
  });

  final String? storagePath;
  final String? signedUrl;
  final String? inlineBase64;
  final int byteSize;
}

/// Firebase Storage + local-cache media service with safe inline fallback.
class MediaService {
  MediaService({this.useFirebase = true});

  final bool useFirebase;

  static const int _maxUploadBytes = 25 * 1024 * 1024;
  static const int _maxInlineFallbackBytes = 650 * 1024;

  bool get _firebaseReady => useFirebase && Firebase.apps.isNotEmpty;

  Future<UploadedMediaResult> uploadBytes({
    required Uint8List bytes,
    required String folder,
    required String ext,
    required String contentType,
    String? cacheKey,
  }) async {
    if (bytes.length > _maxUploadBytes) {
      throw StateError(
        'File is ${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB. Max supported size is 25 MB.',
      );
    }

    final ts = DateTime.now().millisecondsSinceEpoch;
    final storagePath = '$folder/$ts.$ext';

    if (!kIsWeb) {
      try {
        final dir = await getTemporaryDirectory();
        final localCopy = File('${dir.path}/hc_media_${cacheKey ?? ts}.$ext');
        await localCopy.writeAsBytes(bytes, flush: true);
      } catch (_) {}
    }

    if (_firebaseReady) {
      try {
        final ref = FirebaseStorage.instance.ref().child(storagePath);
        await ref.putData(
          bytes,
          SettableMetadata(contentType: contentType),
        );
        final url = await ref.getDownloadURL();
        return UploadedMediaResult(
          storagePath: storagePath,
          signedUrl: url,
          inlineBase64: bytes.length <= 160 * 1024 ? base64Encode(bytes) : null,
          byteSize: bytes.length,
        );
      } catch (_) {
        // Fallback to compact inline payload if Storage bucket is not enabled yet
      }
    }

    if (bytes.length <= _maxInlineFallbackBytes) {
      return UploadedMediaResult(
        storagePath: storagePath,
        inlineBase64: base64Encode(bytes),
        byteSize: bytes.length,
      );
    }

    throw StateError(
      'File is ${(bytes.length / (1024 * 1024)).toStringAsFixed(1)} MB. Enable Firebase Storage to send files larger than 650 KB.',
    );
  }

  Future<UploadedMediaResult> uploadFile({
    required File file,
    required String conversationId,
    required String ext,
    required String contentType,
    String? cacheKey,
  }) async {
    final bytes = await file.readAsBytes();
    return uploadBytes(
      bytes: bytes,
      folder: 'chat_media/$conversationId',
      ext: ext,
      contentType: contentType,
      cacheKey: cacheKey,
    );
  }

  Future<File?> materializeFile({
    required String cacheKey,
    required String ext,
    String? storagePath,
    String? mediaUrl,
    String? inlineBase64,
  }) async {
    if (kIsWeb) return null;
    try {
      final dir = await getTemporaryDirectory();
      final out = File('${dir.path}/hc_media_$cacheKey.$ext');
      if (await out.exists() && await out.length() > 0) {
        return out;
      }

      if (inlineBase64 != null && inlineBase64.isNotEmpty) {
        await out.writeAsBytes(base64Decode(inlineBase64), flush: true);
        return out;
      }

      if (_firebaseReady && storagePath != null && storagePath.isNotEmpty) {
        try {
          final data = await FirebaseStorage.instance
              .ref()
              .child(storagePath)
              .getData(_maxUploadBytes);
          if (data != null && data.isNotEmpty) {
            await out.writeAsBytes(data, flush: true);
            return out;
          }
        } catch (_) {}
      }
    } catch (_) {}
    return null;
  }

  Future<void> deleteRemoteFile(String? storagePath) async {
    if (!_firebaseReady || storagePath == null || storagePath.isEmpty) return;
    try {
      await FirebaseStorage.instance.ref().child(storagePath).delete();
    } catch (_) {}
  }

  Future<({int fileCount, int totalBytes})> inspectLocalCache() async {
    if (kIsWeb) return (fileCount: 0, totalBytes: 0);
    try {
      final dir = await getTemporaryDirectory();
      var count = 0;
      var bytes = 0;
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.contains('hc_')) {
          count++;
          bytes += await entity.length();
        }
      }
      return (fileCount: count, totalBytes: bytes);
    } catch (_) {
      return (fileCount: 0, totalBytes: 0);
    }
  }

  Future<void> clearLocalCache() async {
    if (kIsWeb) return;
    try {
      final dir = await getTemporaryDirectory();
      await for (final entity in dir.list()) {
        if (entity is File && entity.path.contains('hc_')) {
          await entity.delete();
        }
      }
    } catch (_) {}
  }
}
