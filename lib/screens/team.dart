import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../main.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home.dart';

Color _fg() => store.themeMode == 'Dark' ? Colors.white : C.text;
String presenceText(String peerUid) {
  final on = store.isOnline(peerUid);
  if (on == null) return '';
  if (on) return 'Online';
  final t = store.lastSeen(peerUid);
  if (t == null) return 'Offline';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final mm = t.minute.toString().padLeft(2, '0');
  return 'Last seen ${t.day}/${t.month} $h:$mm ${t.hour >= 12 ? 'PM' : 'AM'}';
}

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class TeamScreen extends StatelessWidget {
  const TeamScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: store, builder: (context, _) => _body(context));
  }

  Widget _body(BuildContext context) {
    return Screen(
      title: 'Team',
      back: false,
      nav: const AppNav(3),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < store.team.length; i++) ...[
          Card2(
            onTap: () => go(context, '/member', args: i),
            child: Row(children: [
              CircleAvatar(radius: 24, backgroundColor: tileFor(i), child: Text(store.team[i].initials, style: ts(14, w: FontWeight.w600))),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i == 0 ? '${store.team[i].name} (You)' : store.team[i].name, style: ts(14, w: FontWeight.w600, color: _fg())),
                  Text(store.team[i].role, style: ts(12, color: C.grey)),
                  if (i > 0 && presenceText(store.team[i].uid).isNotEmpty)
                    Text(presenceText(store.team[i].uid), style: ts(11, color: store.isOnline(store.team[i].uid) == true ? C.primary : C.grey)),
                ]),
              ),
              if (i > 0 && store.team[i].uid.isNotEmpty)
                IconButton(tooltip: 'Message', icon: const Icon(Icons.chat_bubble_outline_rounded, color: C.icon), onPressed: () => go(context, '/chat', args: store.team[i]))
              else
                Text('${store.team[i].tasks} tasks', style: ts(11, color: C.grey)),
            ]),
          ),
          gap12,
        ],
        gap8,
        PrimaryBtn('Add teammate', onTap: () => go(context, '/invite')),
      ]),
    );
  }
}

class MemberScreen extends StatefulWidget {
  final int initial;
  const MemberScreen({super.key, this.initial = 1});
  @override
  State<MemberScreen> createState() => _MemberState();
}

class _MemberState extends State<MemberScreen> {
  late int i = widget.initial.clamp(0, store.team.length - 1);
  @override
  Widget build(BuildContext context) {
    if (store.team.length < 2) {
      return Screen(title: 'Member', body: Column(children: [Text('No teammates yet. Invite someone from the Team tab.', style: ts(13, color: C.grey)), gap16, PrimaryBtn('Add teammate', onTap: () => Navigator.of(context).pushReplacementNamed('/invite'))]));
    }
    if (i < 1) i = 1;
    final m = store.team[i];
    return ListenableBuilder(listenable: store, builder: (context, _) => Screen(
      title: 'Member',
      body: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var k = 1; k < store.team.length; k++)
            GestureDetector(
              onTap: () => setState(() => i = k),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i == k ? C.primary : Colors.transparent, width: 2)),
                child: CircleAvatar(radius: 18, backgroundColor: tileFor(k), child: Text(store.team[k].initials, style: ts(11, w: FontWeight.w600))),
              ),
            ),
        ]),
        gap20,
        CircleAvatar(radius: 44, backgroundColor: tileFor(i), child: Text(m.initials, style: ts(26, w: FontWeight.w600))),
        gap12,
        Text(m.name, style: ts(20, w: FontWeight.w600, color: _fg())),
        Text(m.role, style: ts(13, color: C.grey)),
        if (presenceText(m.uid).isNotEmpty) Text(presenceText(m.uid), style: ts(12, color: store.isOnline(m.uid) == true ? C.primary : C.grey)),
        gap20,
        Row(children: [
          for (final s in [['Tasks', m.tasks], ['Projects', m.projects], ['Files', m.files]]) ...[
            Expanded(child: Card2(padding: const EdgeInsets.symmetric(vertical: 14), child: Column(children: [Text('${s[1]}', style: ts(20, w: FontWeight.w600, color: C.primary)), Text(s[0] as String, style: ts(11, color: C.grey))]))),
            if (s[0] != 'Files') const SizedBox(width: 10),
          ],
        ]),
        gap16,
        Card2(child: Row(children: [const Icon(Icons.mail_rounded, color: C.icon), const SizedBox(width: 12), Expanded(child: Text(m.email, style: ts(13, color: _fg())))])),
        gap20,
        if (m.uid.isNotEmpty) PrimaryBtn('Message', onTap: () => go(context, '/chat', args: m)),
      ]),
    ));
  }
}

class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key});
  @override
  State<InviteScreen> createState() => _InviteState();
}

class _InviteState extends State<InviteScreen> {
  final email = TextEditingController();
  final phone = TextEditingController();
  String role = 'Member';
  String? error;
  bool sent = false, busy = false, phoneBusy = false, fbBusy = false, fbLoaded = false;
  List<Member> fbFriends = [];
  String? fbError;
  String sentTo = '';
  Future<void> _pickContact() async {
    try {
      final dynamic c = await FlutterNativeContactPicker().selectContact();
      if (c == null) return;
      final dynamic nums = c.phoneNumbers;
      final String n = (nums is List && nums.isNotEmpty) ? '${nums.first}' : '';
      if (!mounted) return;
      if (n.isEmpty) { setState(() => error = 'That contact has no phone number.'); return; }
      setState(() { phone.text = n; error = null; });
    } catch (_) {
      if (mounted) setState(() => error = 'Could not open your contacts.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (sent) {
      return Screen(
        title: 'Add teammate',
        body: Column(children: [
          OkBanner('$sentTo was added to your team.'),
          gap20,
          PrimaryBtn('Invite another', secondary: true, onTap: () => setState(() { sent = false; email.clear(); })),
          gap12,
          PrimaryBtn('Done', onTap: () => Navigator.of(context).pop()),
        ]),
      );
    }
    return Screen(
      title: 'Add teammate',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Field('Email address', email, hint: 'name@company.com', keyboard: TextInputType.emailAddress),
        gap16,
        Text('Role', style: ts(13, w: FontWeight.w500, color: C.text2)),
        gap8,
        Chips(const ['Member', 'Admin', 'Viewer'], role, (v) => setState(() => role = v)),
        gap16,
        if (error != null) ...[ErrorBanner(error!), gap16],
        PrimaryBtn(busy ? 'Looking up...' : 'Add to team', onTap: busy ? null : () async {
          final e = email.text.trim();
          if (e.isEmpty) {
            setState(() => error = 'Enter an email address.');
            return;
          }
          if (!_emailRe.hasMatch(e)) {
            setState(() => error = 'Enter a valid email address.');
            return;
          }
          if (!store.setting('discEmail')) {
            setState(() => error = 'Turn on "Discoverable by email" in Privacy to add teammates by email.');
            return;
          }
          if (store.team.any((m) => m.email.toLowerCase() == e.toLowerCase())) {
            setState(() => error = 'That person is already on your team.');
            return;
          }
          setState(() { busy = true; error = null; });
          Member? found;
          try {
            found = await store.findUser(e);
          } catch (_) {
            if (mounted) setState(() { busy = false; error = 'Could not reach the server. Check your connection.'; });
            return;
          }
          if (!mounted) return;
          if (found == null) {
            setState(() { busy = false; error = 'No Tasker account uses that email yet. Ask them to sign up first.'; });
            return;
          }
          final m = Member(found.name, role, found.email, 0, 0, 0, uid: found.uid);
          store.update(() => store.team.add(m));
          setState(() { busy = false; sent = true; sentTo = found!.name; });
        }),
        gap20,
        Field('Or contact number', phone, hint: '+92 300 1234567', keyboard: TextInputType.phone,
            suffix: IconButton(tooltip: 'Choose from contacts', icon: const Icon(Icons.contacts_rounded, color: C.primary), onPressed: _pickContact)),
        gap12,
        PrimaryBtn(phoneBusy ? 'Looking up...' : 'Add by number', secondary: true, onTap: phoneBusy ? null : () async {
          final n = AppStore.normPhone(phone.text);
          if (n.length < 8) { setState(() => error = 'Enter the number with country code, e.g. +92 300 1234567.'); return; }
          if (!store.setting('discPhone')) { setState(() => error = 'Turn on "Discoverable by contact no." in Privacy to add teammates by number.'); return; }
          setState(() { phoneBusy = true; error = null; });
          Member? found;
          try { found = await store.findByPhone(phone.text); } catch (_) {
            if (mounted) setState(() { phoneBusy = false; error = 'Could not reach the server. Check your connection.'; });
            return;
          }
          if (!mounted) return;
          if (found == null) { setState(() { phoneBusy = false; error = 'No Tasker user can be found with that number.'; }); return; }
          if (store.team.any((m) => m.uid == found!.uid)) { setState(() { phoneBusy = false; error = 'That person is already on your team.'; }); return; }
          final m = Member(found.name, role, found.email, 0, 0, 0, uid: found.uid);
          store.update(() => store.team.add(m));
          setState(() { phoneBusy = false; sent = true; sentTo = found!.name; });
        }),
        gap20,
        Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 22, height: 22, alignment: Alignment.center, decoration: const BoxDecoration(color: Color(0xFF1877F2), shape: BoxShape.circle), child: const Text('f', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, height: 1.15))),
              const SizedBox(width: 10),
              Expanded(child: Text('Add from Facebook friends', style: ts(14, w: FontWeight.w600, color: _fg()))),
            ]),
            gap8,
            Text('Facebook only shows friends who also use Tasker and signed in with Facebook.', style: ts(11, color: C.grey, h: 1.4)),
            gap12,
            if (!fbLoaded) PrimaryBtn(fbBusy ? 'Loading...' : 'Show Facebook friends', secondary: true, onTap: fbBusy ? null : () async {
              setState(() { fbBusy = true; fbError = null; });
              final res = await store.facebookFriendsOnTasker();
              if (!mounted) return;
              setState(() { fbBusy = false; fbLoaded = res.$2 == null; fbFriends = res.$1; fbError = res.$2; });
            }),
            if (fbError != null) ...[gap8, ErrorBanner(fbError!)],
            if (fbLoaded && fbFriends.isEmpty) Text('None of your Facebook friends are on Tasker yet.', style: ts(12, color: C.grey)),
            for (final f in fbFriends)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(backgroundColor: C.light, child: Text(f.initials, style: ts(12, w: FontWeight.w600))),
                title: Text(f.name, style: ts(13, w: FontWeight.w500, color: _fg())),
                trailing: store.team.any((m) => m.uid == f.uid)
                    ? Text('Added', style: ts(11, color: C.grey))
                    : SmallLink('Add', () => store.update(() => store.team.add(Member(f.name, role, f.email, 0, 0, 0, uid: f.uid)))),
              ),
          ]),
        ),
      ]),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final Member peer;
  const ChatScreen({super.key, required this.peer});
  @override
  State<ChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ChatScreen> {
  final ctl = TextEditingController();
  @override
  void initState() {
    super.initState();
    store.openChat(widget.peer.uid).catchError((_) {});
  }

  void _send() {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    store.sendMessage(widget.peer.uid, t);
    ctl.clear();
  }

  String _time(Timestamp? t) {
    if (t == null) return '';
    final d = t.toDate();
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    final peer = widget.peer;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final status = presenceText(peer.uid);
        return Screen(
          title: status.isEmpty ? peer.name : '${peer.name} · $status',
          bottom: Row(children: [
            Expanded(child: TextField(controller: ctl, onSubmitted: (_) => _send(), style: ts(14), decoration: InputDecoration(hintText: 'Message ${peer.name}', filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: C.border))))),
            const SizedBox(width: 8),
            IconButton.filled(tooltip: 'Send', style: IconButton.styleFrom(backgroundColor: C.primary), onPressed: _send, icon: const Icon(Icons.send_rounded, color: Colors.white)),
          ]),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: store.chatStream(peer.uid),
            builder: (context, snap) {
              if (snap.hasError) return Text('Could not load messages. Check your connection.', style: ts(13, color: C.grey));
              final docs = snap.data?.docs ?? [];
              if (docs.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => store.markRead(peer.uid, docs));
              if (docs.isEmpty) return Padding(padding: const EdgeInsets.only(top: 40), child: Center(child: Text('No messages yet. Say hello!', style: ts(13, color: C.grey))));
              return Column(children: [
                for (final d in docs) _bubble(d.data()),
              ]);
            },
          ),
        );
      },
    );
  }

  Widget _bubble(Map<String, dynamic> m) {
    final mine = m['from'] == store.uid;
    final read = mine && store.setting('read') && m['readAt'] != null;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 270),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: mine ? C.primary : Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Align(alignment: Alignment.centerLeft, child: Text('${m['text']}', style: ts(13, color: mine ? Colors.white : C.text, h: 1.4))),
          const SizedBox(height: 2),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(_time(m['ts'] as Timestamp?), style: ts(10, color: mine ? Colors.white70 : C.grey)),
            if (mine) ...[
              const SizedBox(width: 4),
              Icon(m['ts'] == null ? Icons.access_time_rounded : (read ? Icons.done_all_rounded : Icons.done_rounded), size: 14, color: read ? const Color(0xFF7DD3FC) : Colors.white70),
            ],
          ]),
        ]),
      ),
    );
  }
}
