import 'package:flutter/foundation.dart' show Listenable;

import 'invite_models.dart';

/// The app's backend: plain reads and writes, each kept to what one step needs. The package decides when each runs.
/// A method throws when the backend can't be reached or refuses; [unreachable] tells the two apart.
abstract interface class InviteRemote {
  /// The config's version, raised whenever the rewards change; null until known.
  int? get rewardsVersion;

  /// [uid]'s friends' version, raised by each friend who enters their code; null until known.
  int? friendsVersion(String uid);

  /// Told whenever either version may have changed.
  Listenable get changes;

  /// The rewards from the backend's config; null when there is none.
  Future<InviteRewards?> rewards();

  /// [uid]'s code as the backend keeps it; null when they have none yet.
  Future<String?> code(String uid);

  /// [code] made [uid]'s, for good, with nothing used. False when another account has it already.
  Future<bool> create(String uid, String code);

  /// Who owns [code]; null when there is no such code.
  Future<InviteOwner?> owner(String code);

  /// [uid] entered a code already.
  Future<bool> joined(String uid);

  /// This phone entered a code already, with any account.
  Future<bool> deviceUsed();

  /// [owner] joined with [uid]'s code. False when not, or when [uid] may not tell.
  Future<bool> joinedWith(String owner, String uid);

  /// [uid] joins with [code] in one write: their friend record for [owner] (worth [InviteRewards.owner] to them),
  /// [code]'s uses raised, this phone marked as used, and [InviteRewards.friend] added to [uid]'s points; then [owner] told (their friends' version).
  Future<void> join(String uid, String code, InviteOwner owner, InviteRewards rewards);

  /// [uid]'s friends not paid for yet.
  Future<List<InviteFriend>> pending(String uid);

  /// [friend]'s points added to [uid]'s and the friend marked paid, in one write.
  Future<void> claim(String uid, InviteFriend friend);

  /// [uid]'s friends, newest first, after [after] when given, at most [limit].
  Future<List<InviteFriend>> friends(String uid, {InviteFriend? after, required int limit});

  /// [error] only says the backend couldn't be reached, not that it refused.
  bool unreachable(Object error);
}

/// Small values kept on the phone, by key.
abstract interface class InviteStore {
  /// [key]'s value; null when there is none.
  String? read(String key);

  /// [value] kept as [key]; null removes it.
  Future<void> write(String key, String? value);
}
