import 'invite_remote.dart';

/// Something the package couldn't do, for the app to record: [where] is one of InviteErrors.
typedef InviteErrorReporter = void Function(Object error, StackTrace stack, String where);

/// What the app gives [Invite.init].
class InviteConfig {
  /// See each field.
  const InviteConfig({required this.remote, required this.store, required this.firstSignIn, this.onError});

  /// The backend.
  final InviteRemote remote;

  /// The phone's small store.
  final InviteStore store;

  /// When the signed-in account first signed in; null when unknown.
  final DateTime? Function() firstSignIn;

  /// Told of each failure the package carries on from.
  final InviteErrorReporter? onError;
}
