part of 'invite.dart';

/// Builds with the account's code: null while it comes; [retry] is given only when it couldn't be had, the same to
/// every builder on screen; [child] is passed through, built once.
typedef InviteCodeWidgetBuilder = Widget Function(BuildContext context, String? code, VoidCallback? retry, Widget? child);

/// Shows the account's own code, making it the first time it is needed (once for the account's life).
class InviteCodeBuilder extends StatefulWidget {
  /// See [builder].
  const InviteCodeBuilder({super.key, required this.builder, this.child});

  /// Called with the code, and again when it changes or couldn't be had.
  final InviteCodeWidgetBuilder builder;

  /// A part that doesn't depend on the code.
  final Widget? child;

  @override
  State<InviteCodeBuilder> createState() => _InviteCodeBuilderState();
}

class _InviteCodeBuilderState extends State<InviteCodeBuilder> {
  @override
  void initState() {
    super.initState();
    _make();
  }

  void _make() => unawaited(Invite.i._make());

  @override
  Widget build(BuildContext context) {
    final invite = Invite.i;
    return ListenableBuilder(
      listenable: Listenable.merge([invite._code, invite._codeFailed]),
      builder: (context, child) {
        final code = invite._code.value;
        return widget.builder(context, code, code == null && invite._codeFailed.value ? _make : null, child);
      },
      child: widget.child,
    );
  }
}

extension on Invite {
  /// The account's code: kept on the phone, else the backend's, else a new one made (another tried when one is taken).
  /// Null when it couldn't be had.
  Future<String?> _make() {
    final uid = _uid;
    if (uid == null || _code.value != null) return Future.value(_code.value);
    if (_making case final making?) return making;
    _codeFailed.value = false;
    return _making = _find(uid)
        .then((code) {
          _codeFailed.value = code == null && _uid == uid;
          return code;
        })
        .whenComplete(() => _making = null);
  }

  Future<String?> _find(String uid) async {
    try {
      var code = await _remote.code(uid);
      for (var tries = 0; code == null && tries < 5; tries++) {
        final made = List.generate(Invite.length, (_) => Invite._letters[Invite._random.nextInt(Invite._letters.length)]).join();
        if (await _remote.create(uid, made)) code = made;
      }
      if (code == null || _uid != uid) return null;
      _code.value = code;
      await _store.write('${InviteKeys.codeOf}$uid', code);
      return code;
    } on Object catch (error, stack) {
      if (!_remote.unreachable(error)) _config.onError?.call(error, stack, InviteErrors.code);
      return null;
    }
  }
}
