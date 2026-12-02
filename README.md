# invite_kit

Invite friends with a code, for any app and any backend. No external package.

- One code per account, for life: made the first time it is shown, kept on the phone, never read again.
- A friend enters a code once, only while their account is new (`InviteRewards.days`), and never their own.
- The friend is paid at once; the owner is paid when their friends' version rises (or the friend shows in their list),
  once per friend.
- The rewards are read again only when their version rises.

```dart
Invite.init(InviteConfig(remote: MyRemote(), store: MyStore(), firstSignIn: () => ...));
Invite.i.start(uid);                       // signed in (and onboarded)
Invite.i.stop();                           // signed out

InviteCodeBuilder(builder: (context, code, retry, child) => ...);   // the account's code
InviteRewardBuilder(builder: (context, rewards) => ...);     // what a code gives
InviteEligibleBuilder(builder: (context, eligible) => ...);  // may still enter a friend's code
await Invite.i.apply('K7Q2M9XA');          // InviteResult
await Invite.i.friends(after: last);       // a page of friends, newest first
```

The backend must make sure on its own (rules or server) that each payment happens once and for the right amount:
`InviteRemote.join` and `InviteRemote.claim` are each one atomic write.
