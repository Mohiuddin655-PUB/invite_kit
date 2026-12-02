import 'dart:async' show unawaited;
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:math' show Random;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

import '../keys/invite_keys.dart';
import 'invite_config.dart';
import 'invite_models.dart';
import 'invite_remote.dart';

part 'invite_code_builder.dart';
part 'invite_eligible_builder.dart';

/// Invite friends with a code: the account's one code for life, a friend's code entered once, and the friends who
/// joined. [init] once, then [i]; [start] at sign-in, [stop] at sign-out.
class Invite {
  Invite._(this._config) : _rewards = ValueNotifier(InviteRewards.fromJson(_decode(_config.store.read(InviteKeys.rewards))));

  static Invite? _instance;

  /// The one started by [init].
  static Invite get i => _instance ?? (throw StateError('Invite.init has not been called'));

  /// Starts the package with the app's [config]; once.
  static void init(InviteConfig config) {
    if (_instance != null) throw StateError('Invite.init was called twice');
    _instance = Invite._(config);
  }

  /// Codes are this long, of these letters: no 0, O, 1 or I, which look alike.
  static const length = 8;
  static const _letters = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  static final _random = Random.secure();

  final InviteConfig _config;
  final ValueNotifier<InviteRewards?> _rewards;
  final _code = ValueNotifier<String?>(null);
  final _codeFailed = ValueNotifier<bool>(false);
  String? _uid;
  bool _used = false;
  final _eligible = ValueNotifier<bool>(false);
  bool _checking = false;
  bool _loadingRewards = false;
  Future<String?>? _making;
  Future<void>? _claiming;

  InviteRemote get _remote => _config.remote;
  InviteStore get _store => _config.store;

  /// What a code gives; null until known.
  ValueListenable<InviteRewards?> get rewards => _rewards;

  /// The account's code; null until it is made or found (InviteCodeBuilder makes it).
  ValueListenable<String?> get code => _code;

  /// [uid] signed in: their kept code shown, the rewards read again when changed, and friends paid for as they join.
  void start(String uid) {
    if (_uid == uid) return;
    stop();
    _uid = uid;
    _code.value = _store.read('${InviteKeys.codeOf}$uid');
    _used = _store.read('${InviteKeys.usedOf}$uid') != null;
    _remote.changes.addListener(_sync);
    _sync();
  }

  /// Signed out: nothing more read or written.
  void stop() {
    _remote.changes.removeListener(_sync);
    _uid = null;
    _code.value = null;
    _codeFailed.value = false;
    _used = false;
    _eligible.value = false;
  }

  /// A friend's [code] entered (any case, spaces dropped): the friend's points added once it is taken.
  Future<InviteResult> apply(String code) async {
    final uid = _uid;
    final rewards = _rewards.value;
    final clean = code.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (uid == null || rewards == null) return InviteResult.failed;
    if (clean.length != length || clean.split('').any((c) => !_letters.contains(c))) return InviteResult.invalid;
    if (clean == _code.value) return InviteResult.own;
    if (_used) return InviteResult.used;
    if (_old(rewards)) return InviteResult.expired;
    InviteOwner? owner;
    try {
      owner = await _remote.owner(clean);
      if (owner == null) return InviteResult.invalid;
      if (owner.uid == uid) return InviteResult.own;
      if (owner.uses >= rewards.max) return InviteResult.full;
      if (await _remote.joined(uid)) {
        await _markUsed(uid);
        return InviteResult.used;
      }
      await _remote.join(uid, clean, owner, rewards);
      await _markUsed(uid);
      return InviteResult.applied;
    } on Object catch (error, stack) {
      if (_remote.unreachable(error)) return InviteResult.offline;
      // Refused: read only now, so a code that is taken costs nothing more.
      if (await _refusal(owner, uid) case final why?) return why;
      _config.onError?.call(error, stack, InviteErrors.apply);
      return InviteResult.failed;
    }
  }

  /// The friends who joined, newest first, after [after], at most [limit]. Throws when they can't be read.
  Future<List<InviteFriend>> friends({InviteFriend? after, int limit = 20}) async {
    final uid = _uid;
    if (uid == null) return const [];
    final page = await _remote.friends(uid, after: after, limit: limit);
    // A friend whose app couldn't tell the owner is still paid for once seen here.
    if (page.any((f) => !f.paid)) _claim(force: true);
    return page;
  }

  /// Why the backend refused [uid]: [owner] joined with [uid]'s code, or this phone took one; null when neither.
  Future<InviteResult?> _refusal(InviteOwner? owner, String uid) async {
    try {
      if (owner != null && await _remote.joinedWith(owner.uid, uid)) return InviteResult.mutual;
      if (await _remote.deviceUsed()) return InviteResult.used;
    } on Object {
      // Unknown: reported as a failure.
    }
    return null;
  }

  bool _old(InviteRewards rewards) {
    final first = _config.firstSignIn();
    return first != null && DateTime.now().difference(first) > Duration(days: rewards.days);
  }

  Future<void> _markUsed(String uid) async {
    if (_uid != uid) return;
    _used = true;
    _eligible.value = false;
    await _store.write('${InviteKeys.usedOf}$uid', '1');
  }

  void _sync() {
    unawaited(_loadRewards());
    _claim();
  }

  /// Read again only when the config's version is newer than the kept copy's.
  Future<void> _loadRewards() async {
    final version = _remote.rewardsVersion;
    final kept = int.tryParse(_store.read(InviteKeys.rewardsVersion) ?? '');
    if (version == null || _loadingRewards || (_rewards.value != null && kept != null && kept >= version)) return;
    _loadingRewards = true;
    try {
      final rewards = await _remote.rewards();
      if (rewards != null) {
        _rewards.value = rewards;
        await _store.write(InviteKeys.rewards, jsonEncode(rewards.toJson()));
        await _store.write(InviteKeys.rewardsVersion, '$version');
      }
    } on Object catch (error, stack) {
      if (!_remote.unreachable(error)) _config.onError?.call(error, stack, InviteErrors.rewards);
    }
    _loadingRewards = false;
  }

  /// Friends not paid for yet are paid, one write each, when the friends' version passed the one paid up to ([force]:
  /// whatever it is); a version raised meanwhile is paid next.
  void _claim({bool force = false}) {
    final uid = _uid;
    final version = uid == null ? null : _remote.friendsVersion(uid);
    if (uid == null || _claiming != null) return;
    final paid = int.tryParse(_store.read('${InviteKeys.paidOf}$uid') ?? '') ?? 0;
    if (!force && (version == null || version <= paid)) return;
    _claiming = () async {
      try {
        for (final friend in await _remote.pending(uid)) {
          await _remote.claim(uid, friend);
        }
        if (version != null && _uid == uid) await _store.write('${InviteKeys.paidOf}$uid', '$version');
      } on Object catch (error, stack) {
        if (!_remote.unreachable(error)) _config.onError?.call(error, stack, InviteErrors.claim);
        return;
      } finally {
        _claiming = null;
      }
      _claim();
    }();
  }

  static Map<String, Object?>? _decode(String? text) {
    if (text == null) return null;
    try {
      return (jsonDecode(text) as Map).cast<String, Object?>();
    } on Object catch (_) {
      return null;
    }
  }
}
