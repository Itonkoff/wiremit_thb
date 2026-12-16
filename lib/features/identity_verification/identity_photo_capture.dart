import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

enum IdentityPhotoKind { document, selfie }

class IdentityPhotoCapture {
  IdentityPhotoCapture({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  final _cipher = AesGcm.with256bits();
  final _key = SecretKeyData.random(length: 32);

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Android can recreate the app while its separate camera activity is open.
  /// A previous session's capture is discarded instead of restoring its draft.
  static Future<void> discardInterruptedCapture() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final lostData = await ImagePicker().retrieveLostData();
      for (final file in lostData.files ?? const <XFile>[]) {
        await _deleteFile(file);
      }
    } on PlatformException {
      // A camera error must not prevent startup.
    } on FileSystemException {
      // Startup can continue if the OS could not remove a camera cache file.
    }
  }

  Future<SecretBox?> capture(IdentityPhotoKind kind) async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: kind == IdentityPhotoKind.selfie
          ? CameraDevice.front
          : CameraDevice.rear,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    if (file == null) return null;

    Uint8List? bytes;
    try {
      if (_key.isDestroyed) return null;
      bytes = await file.readAsBytes();
      return await securePhoto(bytes);
    } finally {
      bytes?.fillRange(0, bytes.length, 0);
      await _deleteFile(file);
    }
  }

  Future<SecretBox?> securePhoto(Uint8List bytes) async {
    if (_key.isDestroyed) return null;
    if (bytes.isEmpty) {
      throw const FormatException('Camera returned an empty photo');
    }
    return _cipher.encrypt(bytes, secretKey: _key);
  }

  Future<ui.Image> preview(SecretBox photo) async {
    final decrypted = await _cipher.decrypt(photo, secretKey: _key);
    final bytes = decrypted is Uint8List
        ? decrypted
        : Uint8List.fromList(decrypted);
    try {
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 1024,
        allowUpscaling: false,
      );
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  void dispose() {
    if (!_key.isDestroyed) _key.destroy();
  }

  static Future<void> _deleteFile(XFile file) async {
    try {
      await File(file.path).delete();
    } on PathNotFoundException {
      // The temporary file has already been removed.
    }
  }
}
