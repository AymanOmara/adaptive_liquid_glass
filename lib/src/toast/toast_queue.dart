import 'package:flutter/widgets.dart';

import 'glass_toast_view.dart';
import 'toast_request.dart';

/// Serves one overlay's toasts one at a time; later ones wait. Internal.
class ToastQueue {
  ToastQueue._(this._overlay);

  /// One queue per overlay.
  static final Expando<ToastQueue> _queues = Expando<ToastQueue>();

  /// The queue serving [overlay], made when absent.
  static ToastQueue of(OverlayState overlay) =>
      _queues[overlay] ??= ToastQueue._(overlay);

  final OverlayState _overlay;
  final List<ToastRequest> _pending = <ToastRequest>[];
  ToastRequest? _current;
  OverlayEntry? _entry;

  /// Enqueues [request], showing it straight away when idle.
  void add(ToastRequest request) {
    request.queue = this;
    if (_current == null) {
      _show(request);
    } else {
      _pending.add(request);
    }
  }

  /// Shows [request] next: the waiting toasts are dropped and the shown
  /// one animates out.
  void replace(ToastRequest request) {
    for (final waiting in List.of(_pending)) {
      remove(waiting);
    }
    final current = _current;
    add(request);
    current?.dismiss();
  }

  /// Drops [request] while it still waits, completing it unshown.
  void remove(ToastRequest request) {
    _pending.remove(request);
    request.queue = null;
    request.complete();
  }

  void _show(ToastRequest request) {
    request.queue = null;
    _current = request;
    final view = GlassToastView(
      request: request,
      material: request.material,
      onClosed: () => _closed(request),
      onAbandoned: () => _abandoned(request),
    );
    final entry = OverlayEntry(
      builder: (_) => request.capturedThemes?.wrap(view) ?? view,
    );
    _entry = entry;
    _overlay.insert(entry);
  }

  /// The overlay went away with [request] on it: complete it and the
  /// waiting ones, which can no longer show.
  void _abandoned(ToastRequest request) {
    if (_current != request) return;
    _entry = null;
    _current = null;
    request.complete();
    for (final waiting in List.of(_pending)) {
      remove(waiting);
    }
  }

  void _closed(ToastRequest request) {
    if (_current != request) return;
    final entry = _entry;
    _entry = null;
    _current = null;
    if (entry != null && _overlay.mounted) entry.remove();
    request.complete();
    if (_pending.isNotEmpty) _show(_pending.removeAt(0));
  }
}
