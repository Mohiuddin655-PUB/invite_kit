part of 'invite.dart';

/// Builds with whether the account may still enter a friend's code: none entered yet, on this phone either, and new
/// enough. Told once, then
/// kept: false at once after a code is taken.
class InviteEligibleBuilder extends StatefulWidget {
  /// See [builder].
  const InviteEligibleBuilder({super.key, required this.builder});

  /// Called with the answer (false until it is known), and again when it changes.
  final Widget Function(BuildContext context, bool eligible) builder;

  @override
  State<InviteEligibleBuilder> createState() => _InviteEligibleBuilderState();
}

class _InviteEligibleBuilderState extends State<InviteEligibleBuilder> {
  @override
  void initState() {
    super.initState();
    // The rewards say how new the account must be: asked again when they come or change.
    Invite.i._rewards.addListener(_check);
    _check();
  }

  void _check() => unawaited(Invite.i._checkEligible());

  @override
  void dispose() {
    Invite.i._rewards.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<bool>(valueListenable: Invite.i._eligible, builder: (context, eligible, _) => widget.builder(context, eligible));
}

extension on Invite {
  /// Read from the backend only until it is known for this account: once taken, it is kept as used.
  Future<void> _checkEligible() async {
    final uid = _uid;
    final rewards = _rewards.value;
    if (uid == null || rewards == null || _used || _old(rewards)) {
      _eligible.value = false;
      return;
    }
    if (_eligible.value || _checking) return;
    _checking = true;
    try {
      final joined = await _remote.joined(uid);
      if (_uid != uid) return;
      if (joined) return await _markUsed(uid);
      // Another account on this phone took one: this one may not, but it isn't marked, as the phone may change.
      final phoneUsed = await _remote.deviceUsed();
      if (_uid == uid) _eligible.value = !phoneUsed;
    } on Object catch (error, stack) {
      if (!_remote.unreachable(error)) _config.onError?.call(error, stack, InviteErrors.eligible);
    } finally {
      _checking = false;
    }
  }
}
