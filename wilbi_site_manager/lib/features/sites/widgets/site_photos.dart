import 'dart:async';

import 'media_failure.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wilbi_site_manager/ui/widgets/app_feedback.dart';
import 'package:wilbi_site_manager/ui/widgets/app_alert.dart';

import 'media_stub.dart' if (dart.library.js_interop) 'media_browser.dart';

const minimumMessage =
    'a minimum of three images (one from front and back, one from front, and one of the installation assembly) is required.';

class _Photo {
  _Photo(this.bytes);
  final Uint8List bytes;
  String? ticket;
  double progress = 0;
  String state = 'Selected';
}

Future<bool> showPhotos(
  BuildContext context,
  String site, {
  bool completing = false,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _Photos(site, completing),
    ) ??
    false;

class _Photos extends StatefulWidget {
  const _Photos(this.site, this.completing);
  final String site;
  final bool completing;
  @override
  State<_Photos> createState() => _PhotosState();
}

class _PhotosState extends State<_Photos> {
  final client = Supabase.instance.client;
  late final user = client.auth.currentUser?.id;
  late final StreamSubscription<AuthState> auth;
  final pending = <_Photo>[];
  List<Map<String, dynamic>> items = [];
  int slots = 0, generation = 0;
  String? role, error;
  bool busy = false, denied = false;
  Timer? timer;
  String? expanded;
  int get count => items.where((i) => i['deleting'] == false).length;
  bool get canUpload => role == 'admin' || role == 'site_manager';

  @override
  void initState() {
    super.initState();
    auth = client.auth.onAuthStateChange.listen((e) {
      if (e.session?.user.id != user) revoke();
    });
    refresh();
    timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (!busy && !denied) refresh();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    auth.cancel();
    super.dispose();
  }

  void revoke() {
    if (!mounted || denied) return;
    generation++;
    setState(() {
      denied = true;
      role = null;
      items = [];
      pending.clear();
      expanded = null;
      error = 'Media access has ended.';
    });
  }

  Future<Map<String, dynamic>> call(
    String action, [
    Map<String, dynamic> fields = const {},
  ]) async {
    if (!mounted || denied || client.auth.currentUser?.id != user) {
      throw 'denied';
    }
    try {
      final res = await client.functions.invoke(
        'site-media',
        body: {'site': widget.site, 'action': action, ...fields},
      );
      if (!mounted || denied || client.auth.currentUser?.id != user) {
        throw 'denied';
      }
      final data = res.data as Map<String, dynamic>;
      if (data['error'] != null) throw data['error'] as String;
      return data;
    } on FunctionException catch (e) {
      if (e.status == 401 || e.status == 403) revoke();
      rethrow;
    } catch (e) {
      if (e == 'denied') revoke();
      rethrow;
    }
  }

  Future<bool> refresh() async {
    final token = ++generation;
    try {
      final data = await call('list');
      if (!mounted || token != generation || denied) return false;
      setState(() {
        role = data['role'];
        slots = data['slots'];
        items = (data['items'] as List).cast<Map<String, dynamic>>();
        if (!canUpload) pending.clear();
        pending.removeWhere((p) => items.any((m) => m['id'] == p.ticket));
        if (!items.any((m) => m['id'] == expanded && m['deleting'] == false)) {
          expanded = null;
        }
        error = null;
      });
      return true;
    } catch (_) {
      if (mounted && token == generation && !denied) {
        setState(() => error = 'Cannot refresh photographs.');
      }
      return false;
    }
  }

  void toast(String message, {bool success = false}) {
    if (mounted && !denied) {
      AppFeedback.show(
        context,
        message,
        type: success ? AppFeedbackType.success : AppFeedbackType.error,
      );
    }
  }

  Future<bool> ask(
    String message,
    String action, {
    String cancel = 'Cancel',
  }) async {
    if (!mounted || denied) return false;
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => Dialog(
            child: SingleChildScrollView(
              child: AppAlert(
                message: message,
                type: AppAlertType.warning,
                action: Wrap(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: Text(cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: Text(action),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ) ??
        false;
  }

  Future<void> run(Future<void> Function() operation) async {
    if (busy || denied) return;
    generation++;
    setState(() => busy = true);
    try {
      await operation();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(bool camera) async {
    try {
      final photos = await selectPhotos(camera, slots - pending.length);
      if (mounted && !denied) {
        setState(() => pending.addAll(photos.map(_Photo.new)));
      }
    } catch (e) {
      toast(switch (e) {
        'capacity' => 'Selection exceeds the remaining site capacity.',
        'size' => 'Compressed images must be at most 10 MiB each.',
        'original' =>
          'Choose a smaller source image (32 MiB and 48 MP maximum).',
        _ => 'Choose valid JPEG, PNG or WebP images.',
      });
    }
  }

  Future<void> delete(String id) async {
    if (!await ask(
      "Remove this image from the site's photographic documentation?",
      'Delete',
    )) {
      return;
    }
    do {
      try {
        await call('delete', {'id': id});
        await refresh();
        toast('Image deleted.', success: true);
        return;
      } catch (e) {
        await refresh();
        if (e == 'minimum_images') {
          toast(minimumMessage);
          return;
        }
      }
    } while (await ask(
      'Deletion is incomplete. Retry to finish removing the image.',
      'Retry',
    ));
  }

  Future<void> send(_Photo photo) async {
    if (photo.ticket != null) {
      try {
        photo.state = 'Finalization';
        await call('finish', {'id': photo.ticket});
        return;
      } catch (e) {
        if (!['missing', 'expired', 'invalid', 'size'].contains(e)) rethrow;
      }
    }
    photo.state = 'Authorization';
    final ticket = await call('start', {'bytes': photo.bytes.length});
    photo.ticket = ticket['id'];
    setState(() => photo.state = 'Uploading');
    await putPhoto(ticket['url'], photo.bytes, (p) {
      if (mounted && !denied) setState(() => photo.progress = p);
    });
    photo.state = 'Finalization';
    await call('finish', {'id': photo.ticket});
  }

  Future<void> confirm() async {
    if (widget.completing && count + pending.length < 3) {
      toast(minimumMessage);
      return;
    }
    if (!await refresh()) return;
    if (!canUpload) return;
    if (pending.length > slots) {
      toast('Site capacity exceeded. Remove pending images.');
      return;
    }
    if (widget.completing && pending.isEmpty) {
      if (count < 3) {
        toast(minimumMessage);
        return;
      }
      if (await ask(
            'Complete installation using the $count registered photographs?',
            'Complete',
          ) &&
          mounted &&
          !denied) {
        Navigator.pop(context, true);
      }
      return;
    }
    int successes = 0;
    bool probed = false;
    while (pending.isNotEmpty && mounted && !denied) {
      final photo = pending.first;
      setState(() {
        photo.state = 'Uploading';
        photo.progress = 0;
      });
      try {
        await send(photo);
        if (!mounted || denied) return;
        setState(() => pending.remove(photo));
        successes++;
      } catch (e) {
        if (!mounted || denied) return;
        final stage = photo.state;
        final index = successes + 1;
        final detail = e is TransferFailure
            ? e.message
            : '$stage POST failed${e is FunctionException ? " (HTTP ${e.status})" : ""}.';
        final retryable = e is! TransferFailure || e.retryable;
        var report = '';
        setState(() => photo.state = 'Failed');
        if (e is TransferFailure &&
            !probed &&
            role == 'admin' &&
            const String.fromEnvironment('APP_ENV') == 'development') {
          probed = true;
          try {
            final result = await call('diagnose');
            report = '\nStorage check: ${result["report"]}';
          } catch (_) {
            report = '\nStorage check unavailable.';
          }
        }
        if (!await refresh()) return;
        if (!pending.contains(photo)) {
          successes++;
          continue;
        }
        if (e == 'capacity') {
          toast('Site capacity reached.');
          return;
        }
        if (e == 'invalid' || e == 'size') {
          toast('Invalid JPEG or image exceeds 10 MiB.');
          return;
        }
        if (await ask(
          'Image $index · $detail ${retryable ? "Retry available." : "Check configuration before retrying."}$report\n$count registered, ${pending.length} still pending.',
          'Retry',
          cancel: 'Review',
        )) {
          continue;
        }
        if (widget.completing && count < 3) toast(minimumMessage);
        return;
      }
    }
    if (successes > 0) toast('$successes image(s) registered.', success: true);
    if (!await refresh() || !mounted) return;
    if (widget.completing) {
      if (count < 3) {
        toast(minimumMessage);
        return;
      }
      Navigator.pop(context, true);
    }
  }

  Widget thumb(Widget image, String label, Widget? action) => SizedBox(
    width: 140,
    child: Column(
      children: [
        SizedBox(height: 105, width: 140, child: image),
        Text(label),
        ?action,
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    final selected = items.where((i) => i['id'] == expanded).firstOrNull;
    return PopScope(
      canPop: !busy && pending.isEmpty && expanded == null,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !busy) close();
      },
      child: expanded != null && selected != null
          ? Dialog.fullscreen(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: InteractiveViewer(
                      maxScale: 6,
                      child: network(selected),
                    ),
                  ),
                  SafeArea(
                    child: IconButton.filled(
                      onPressed: () => setState(() => expanded = null),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
            )
          : Dialog(
              insetPadding: const EdgeInsets.all(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.completing
                            ? 'Confirm installation'
                            : 'Site photographs',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (error != null)
                        AppAlert(
                          message: error!,
                          action: denied
                              ? null
                              : TextButton(
                                  onPressed: busy ? null : refresh,
                                  child: const Text('Retry'),
                                ),
                        ),
                      if (role == null && error == null)
                        const LinearProgressIndicator(),
                      if (role != null) ...[
                        Text(
                          '$count of 5 registered · $slots available · ${pending.length} selected',
                        ),
                        const Text(
                          'Completion requires at least 3 photographs. Include one from front and back, one from front, and one of the installation assembly.',
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 10,
                          children: [
                            for (final item in items)
                              thumb(
                                item['deleting']
                                    ? const Icon(Icons.pending)
                                    : InkWell(
                                        onTap: busy
                                            ? null
                                            : () => setState(
                                                () => expanded = item['id'],
                                              ),
                                        child: network(item),
                                      ),
                                item['deleting']
                                    ? 'Deletion pending'
                                    : 'Registered',
                                role == 'admin'
                                    ? TextButton(
                                        onPressed: busy
                                            ? null
                                            : () =>
                                                  run(() => delete(item['id'])),
                                        child: Text(
                                          item['deleting']
                                              ? 'Retry deletion'
                                              : 'Delete',
                                        ),
                                      )
                                    : null,
                              ),
                            for (final p in pending)
                              thumb(
                                Image.memory(
                                  p.bytes,
                                  fit: BoxFit.contain,
                                  cacheWidth: 280,
                                ),
                                p.state,
                                Column(
                                  children: [
                                    if (p.state == 'Uploading')
                                      LinearProgressIndicator(
                                        value: p.progress,
                                      ),
                                    TextButton(
                                      onPressed: busy
                                          ? null
                                          : () => setState(
                                              () => pending.remove(p),
                                            ),
                                      child: const Text('Remove'),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (canUpload && slots > pending.length)
                          Wrap(
                            children: [
                              TextButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => run(() => pick(false)),
                                icon: const Icon(Icons.photo_library),
                                label: const Text('Select images'),
                              ),
                              TextButton.icon(
                                onPressed: busy
                                    ? null
                                    : () => run(() => pick(true)),
                                icon: const Icon(Icons.camera_alt),
                                label: const Text('Camera'),
                              ),
                            ],
                          ),
                      ],
                      if (busy) const LinearProgressIndicator(),
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton(
                            onPressed: busy ? null : close,
                            child: const Text('Cancel'),
                          ),
                          if (canUpload &&
                              (pending.isNotEmpty || widget.completing))
                            FilledButton(
                              onPressed: busy ? null : () => run(confirm),
                              child: Text(
                                widget.completing
                                    ? (pending.isEmpty
                                          ? 'Confirm completion'
                                          : 'Upload and complete')
                                    : 'Confirm upload',
                              ),
                            ),
                          if (widget.completing &&
                              canUpload &&
                              pending.isNotEmpty &&
                              count >= 3)
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => run(() async {
                                      if (await refresh() &&
                                          count >= 3 &&
                                          await ask(
                                            'Discard pending selections and complete using $count registered images?',
                                            'Complete',
                                          ) &&
                                          mounted &&
                                          !denied) {
                                        if (context.mounted) {
                                          Navigator.pop(context, true);
                                        }
                                      }
                                    }),
                              child: const Text('Use registered images only'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Future<void> close() async {
    if (expanded != null) {
      setState(() => expanded = null);
      return;
    }
    if (pending.isNotEmpty &&
        !await ask(
          'Discard the pending selection? Registered photographs stay on the site.',
          'Discard',
        )) {
      return;
    }
    if (mounted) Navigator.pop(context, false);
  }

  Widget network(Map<String, dynamic> item) => Image.network(
    item['url'],
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => TextButton(
      onPressed: busy ? null : refresh,
      child: const Text('Reload image'),
    ),
  );
}
