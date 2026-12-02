import 'package:flutter/widgets.dart';

import 'invite.dart';
import 'invite_models.dart';

/// Builds with what a code gives: null until the rewards are known, and again whenever they change.
class InviteRewardBuilder extends StatelessWidget {
  /// See [builder].
  const InviteRewardBuilder({super.key, required this.builder});

  /// Called with the rewards.
  final Widget Function(BuildContext context, InviteRewards? rewards) builder;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<InviteRewards?>(valueListenable: Invite.i.rewards, builder: (context, rewards, _) => builder(context, rewards));
}
