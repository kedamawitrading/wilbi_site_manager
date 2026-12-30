import 'dart:async';

import 'media_failure.dart';

import 'dart:js_interop';
import 'dart:math';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<List<Uint8List>> selectPhotos(bool camera, int slots) async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..multiple = !camera
    ..accept = 'image/jpeg,image/png,image/webp';
  if (camera) input.setAttribute('capture', 'environment');
  final chosen = Completer<bool>();
  input.onChange.first.then((_) => chosen.complete(true));
  input.addEventListener(
    'cancel',
    ((web.Event _) {
      if (!chosen.isCompleted) chosen.complete(false);
    }).toJS,
  );
  input.click();
  if (!await chosen.future.timeout(const Duration(minutes: 5))) return [];
  final files = input.files!;
  if (files.length > slots) throw 'capacity';
  final photos = <Uint8List>[];
  for (var i = 0; i < files.length; i++) {
    final file = files.item(i)!;
    if (file.size > 32 * 1024 * 1024) throw 'original';
    if (!['image/jpeg', 'image/png', 'image/webp'].contains(file.type)) {
      throw 'invalid';
    }
    final source = web.URL.createObjectURL(file);
    try {
      final image = web.HTMLImageElement()..src = source;
      await image.decode().toDart;
      final w = image.naturalWidth, h = image.naturalHeight;
      if (w * h > 48000000 || w * h == 0 || max(w, h) > 12000) throw 'original';
      final scale = min(1.0, 1920 / max(w, h));
      final canvas = web.HTMLCanvasElement()
        ..width = max(1, (w * scale).round())
        ..height = max(1, (h * scale).round());
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
      ctx.fillStyle = 'white'.toJS;
      ctx.fillRect(0, 0, canvas.width, canvas.height);
      ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
      final done = Completer<web.Blob?>();
      canvas.toBlob(
        ((web.Blob? b) => done.complete(b)).toJS,
        'image/jpeg',
        0.83.toJS,
      );
      final blob = await done.future;
      if (blob == null || blob.type != 'image/jpeg') throw 'invalid';
      if (blob.size > 10485760) throw 'size';
      photos.add((await blob.arrayBuffer().toDart).toDart.asUint8List());
    } finally {
      web.URL.revokeObjectURL(source);
    }
  }
  return photos;
}

Future<void> putPhoto(
  String url,
  Uint8List bytes,
  void Function(double) progress,
) async {
  final request = web.XMLHttpRequest()
    ..open('PUT', url)
    ..timeout = 150000;
  final ended = Completer<void>();
  request.upload.addEventListener(
    'progress',
    ((web.Event event) {
      progress((event as web.ProgressEvent).loaded / bytes.length);
    }).toJS,
  );
  request.addEventListener('loadend', ((web.Event _) => ended.complete()).toJS);
  var timedOut = false;
  request.addEventListener(
    'timeout',
    ((web.Event _) {
      timedOut = true;
    }).toJS,
  );
  request.send(bytes.toJS);
  await ended.future;
  if (request.status < 200 || request.status >= 300) {
    throw TransferFailure(
      request.status,
      request.responseText,
      headerId: request.status == 0
          ? null
          : request.getResponseHeader('x-amz-request-id'),
      timedOut: timedOut,
      offline: !web.window.navigator.onLine,
    );
  }
}
