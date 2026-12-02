/// Invite friends with a code, for any app and any backend: [Invite] (one code per account for life, a friend's code
/// entered once, both rewarded once, the friends who joined), [InviteCodeBuilder] (the account's code on screen),
/// [InviteRewardBuilder] (what a code gives), [InviteEligibleBuilder] (a friend's code may still be entered), and the
/// backend behind [InviteRemote]. See README.md.
library;

export 'keys/invite_keys.dart';
export 'src/invite.dart';
export 'src/invite_config.dart';
export 'src/invite_models.dart';
export 'src/invite_remote.dart';
export 'src/invite_reward_builder.dart';
