part of 'invite.dart';

/// Builds with the account's code: null while it comes; [retry] is given only when it couldn't be had.
typedef InviteCodeWidgetBuilder = Widget Function(BuildContext context, String? code, VoidCallback? retry);

/// Shows the account's own code, making it the first time it is needed (once for the account's life).
class InviteCodeBuilder extends StatefulWidget {
  /// See [builder].
  const InviteCodeBuilder({super.key, required this.builder});

  /// Called with the code, and again when it changes.
  final InviteCodeWidgetBuilder builder;

  @override
  State<InviteCodeBuilder> createState() => _InviteCodeBuilderState();
}

class _InviteCodeBuilderState extends State<InviteCodeBuilder> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_make());
  }

  Future<void> _make() async {
    if (_failed) setState(() => _failed = false);
    final code = await Invite.i._make();
    if (mounted && code == null) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: Invite.i._code,
    builder: (context, code, _) => widget.builder(context, code, code == null && _failed ? _make : null),
  );
}

extension on Invite {
  /// The account's code: kept on the phone, else the backend's, else a new one made (another tried when one is taken).
  /// Null when it couldn't be had.
  Future<String?> _make() {
    final uid = _uid;
    if (uid == null || _code.value != null) return Future.value(_code.value);
    return _making ??= _find(uid).whenComplete(() => _making = null);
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
