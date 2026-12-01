import 'package:flutter/foundation.dart';

import 'feature_gate.dart';

/// The route extra for `/pro`.
///
/// It carries *why* the paywall opened as a typed [LockReason], never as a
/// string. The route can therefore switch on it exhaustively, and a removed
/// reason cannot survive as a stale `reason.name` somewhere in a screen.
@immutable
class ProArgs {
  const ProArgs({this.reason});

  /// What the user tried to do, or null when they opened the paywall directly.
  final LockReason? reason;

  /// Reads a route extra safely: a restored route (no extra) means "no reason".
  static ProArgs from(Object? extra) =>
      extra is ProArgs ? extra : const ProArgs();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ProArgs && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;

  @override
  String toString() => 'ProArgs(${reason?.name ?? 'no reason'})';
}
