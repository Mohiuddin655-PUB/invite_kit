/// The phone's keys the package keeps its values under; per-account ones end with the uid.
abstract final class InviteKeys {
  /// The rewards' copy.
  static const rewards = 'invite_rewards';

  /// The config version the rewards' copy came from.
  static const rewardsVersion = 'invite_rewards_version';

  /// The account's code.
  static const codeOf = 'invite_code_';

  /// The account entered a code.
  static const usedOf = 'invite_used_';

  /// The friends' version last paid up to.
  static const paidOf = 'invite_paid_';
}

/// Where a failure the package carried on from happened.
abstract final class InviteErrors {
  /// Reading the rewards.
  static const rewards = 'invite rewards';

  /// Finding or making the account's code.
  static const code = 'invite code';

  /// Telling whether a friend's code may still be entered.
  static const eligible = 'invite eligible';

  /// Entering a friend's code.
  static const apply = 'invite apply';

  /// Getting paid for friends.
  static const claim = 'invite claim';

  /// Reading the friends.
  static const friends = 'invite friends';
}
