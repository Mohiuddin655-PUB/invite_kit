/// What a code gives, as the backend's config says.
class InviteRewards {
  /// See each field.
  const InviteRewards({required this.friend, required this.owner, required this.days, required this.max});

  /// Points the friend gets for entering a code.
  final int friend;

  /// Points the code's owner gets for each friend.
  final int owner;

  /// A code may be entered only within this many days of the account's first sign-in.
  final int days;

  /// The most friends one code may bring.
  final int max;

  /// The copy kept on the phone; null when it isn't one.
  static InviteRewards? fromJson(Map<String, Object?>? json) => switch (json) {
    {'friend': final int friend, 'owner': final int owner, 'days': final int days, 'max': final int max} => InviteRewards(
      friend: friend,
      owner: owner,
      days: days,
      max: max,
    ),
    _ => null,
  };

  /// Kept on the phone as this.
  Map<String, Object?> toJson() => {'friend': friend, 'owner': owner, 'days': days, 'max': max};
}

/// A code's owner, as the backend keeps the code.
class InviteOwner {
  /// See each field.
  const InviteOwner({required this.uid, required this.uses});

  /// The account the code belongs to.
  final String uid;

  /// How many friends entered it so far.
  final int uses;
}

/// Someone who joined with the account's code: their account only; the app shows who they are from their profile.
class InviteFriend {
  /// See each field.
  const InviteFriend({required this.id, required this.at, required this.points, required this.paid});

  /// Their account.
  final String id;

  /// When they joined.
  final DateTime at;

  /// The points the owner gets, or got, for them.
  final int points;

  /// The owner got [points] already.
  final bool paid;
}

/// How entering a friend's code ended.
enum InviteResult {
  /// Taken: the friend's points are in the wallet.
  applied,

  /// No such code.
  invalid,

  /// This account entered a code already.
  used,

  /// The account's own code.
  own,

  /// The account is too old to enter one.
  expired,

  /// The code brought as many friends as it may.
  full,

  /// The code's owner joined with this account's code: two accounts can't pay each other.
  mutual,

  /// The backend couldn't be reached.
  offline,

  /// Anything else went wrong.
  failed,
}
