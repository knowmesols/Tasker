import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../main.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home.dart';

Color _fg() => store.themeMode == 'Dark' ? Colors.white : C.text;
final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

void _openNotice(BuildContext c, Notice n) {
  switch (n.route) {
    case 'today': go(c, '/today'); break;
    case 'project': store.projects.isEmpty ? go(c, '/home') : go(c, '/project', args: store.projects.first.id); break;
    case 'team': go(c, '/team'); break;
    case 'files': go(c, '/files'); break;
    default: go(c, '/home');
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Notifications',
        trailing: SmallLink('Mark all as read', () => store.update(() { for (final n in store.notices) { n.read = true; } })),
        body: Column(children: [
          if (store.notices.isEmpty) Padding(padding: const EdgeInsets.all(40), child: Text('You are all caught up.', style: ts(13, color: C.grey))),
          for (var i = 0; i < store.notices.length; i++) ...[
            Card2(
              color: store.notices[i].read ? null : C.light,
              onTap: () {
                final n = store.notices[i];
                store.update(() => n.read = true);
                _openNotice(context, n);
              },
              child: Row(children: [
                CircleAvatar(radius: 18, backgroundColor: tileFor(i), child: Icon(Icons.notifications_rounded, size: 18, color: accentFor(i))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(store.notices[i].text, style: ts(13, w: store.notices[i].read ? FontWeight.w400 : FontWeight.w600, color: _fg())),
                    const SizedBox(height: 2),
                    Text(store.notices[i].sub, style: ts(11, color: C.grey)),
                  ]),
                ),
                if (!store.notices[i].read) Container(width: 8, height: 8, decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle)),
              ]),
            ),
            gap12,
          ],
          SmallLink('Notification settings', () => go(context, '/notif-settings')),
        ]),
      ),
    );
  }
}

class NotifSettingsScreen extends StatelessWidget {
  const NotifSettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget sw(String label, String hint, String key) => SwitchRow(label, hint, store.setting(key), (v) { store.update(() => store.settings[key] = v); store.setPresence(true); });
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Notification settings',
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Card2(child: Column(children: [
            sw('Task reminders', 'Before a task is due', 'reminders'),
            sw('Daily summary', 'Every morning at 9:00 AM', 'summary'),
            sw('Team activity', 'When teammates make changes', 'team'),
            sw('Comments and shares', 'Files and comments for you', 'comments'),
          ])),
          const SectionTitle('Channels'),
          Card2(child: Column(children: [
            sw('Push notifications', 'On this device', 'push'),
            sw('Email', 'Sent to ${store.user['email']}', 'email'),
          ])),
        ]),
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchState();
}

class _SearchState extends State<SearchScreen> {
  String q = '', kind = 'All';
  final recents = ['Wireframes', 'Competitive Analysis', 'Persona'];
  final ctl = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final lq = q.toLowerCase();
    final projs = store.projects.where((p) => (kind == 'All' || kind == 'Projects') && p.name.toLowerCase().contains(lq)).toList();
    final tasks = store.tasks.where((t) => (kind == 'All' || kind == 'Tasks') && t.title.toLowerCase().contains(lq)).toList();
    final files = store.files.where((f) => (kind == 'All' || kind == 'Files') && f.name.toLowerCase().contains(lq)).toList();
    final none = q.isNotEmpty && projs.isEmpty && tasks.isEmpty && files.isEmpty;
    return Screen(
      title: 'Search',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: ctl,
          autofocus: true,
          onChanged: (v) => setState(() => q = v.trim()),
          style: ts(14),
          decoration: InputDecoration(
            hintText: 'Search tasks, projects, files', hintStyle: ts(14, color: C.off), filled: true, fillColor: Colors.white,
            prefixIcon: const Icon(Icons.search_rounded, color: C.grey),
            suffixIcon: q.isEmpty ? null : IconButton(tooltip: 'Clear', icon: const Icon(Icons.close_rounded), onPressed: () => setState(() { q = ''; ctl.clear(); })),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 2)),
          ),
        ),
        gap12,
        Chips(const ['All', 'Tasks', 'Projects', 'Files'], kind, (v) => setState(() => kind = v)),
        gap16,
        if (q.isEmpty) ...[
          Text('Recent searches', style: ts(13, w: FontWeight.w600, color: _fg())),
          gap8,
          Wrap(spacing: 8, runSpacing: 8, children: [for (final r in recents) ActionChip(label: Text(r, style: ts(12)), onPressed: () => setState(() { q = r; ctl.text = r; }))]),
        ] else if (none) ...[
          Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: Text('No results for "$q"', style: ts(14, color: C.grey)))),
        ] else ...[
          if (tasks.isNotEmpty) ...[
            Text('Tasks', style: ts(13, w: FontWeight.w600, color: _fg())), gap8,
            for (final t in tasks) ...[Card2(onTap: () => go(context, '/task', args: t.id), child: Row(children: [Expanded(child: Text(t.title, style: ts(14, color: _fg()))), statusBadge(t.status)])), gap8],
          ],
          if (projs.isNotEmpty) ...[
            Text('Projects', style: ts(13, w: FontWeight.w600, color: _fg())), gap8,
            for (final p in projs) ...[Card2(onTap: () => go(context, '/project', args: p.id), child: Text(p.name, style: ts(14, color: _fg()))), gap8],
          ],
          if (files.isNotEmpty) ...[
            Text('Files', style: ts(13, w: FontWeight.w600, color: _fg())), gap8,
            for (final f in files) ...[Card2(onTap: () => go(context, '/file', args: f.id), child: Text(f.name, style: ts(14, color: _fg()))), gap8],
          ],
        ],
      ]),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  Widget _row(BuildContext c, IconData i, String t, String route) => Card2(
        onTap: () => go(c, route),
        child: Row(children: [Icon(i, color: C.icon), const SizedBox(width: 14), Expanded(child: Text(t, style: ts(14, w: FontWeight.w500, color: _fg()))), const Icon(Icons.chevron_right_rounded, color: C.grey)]),
      );
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Settings',
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Card2(
            onTap: () => go(context, '/edit-profile'),
            child: Row(children: [
              const UserAvatar(radius: 28),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(store.user['name'] ?? '', style: ts(16, w: FontWeight.w600, color: _fg())), Text(store.user['email'] ?? '', style: ts(12, color: C.grey))])),
              const Icon(Icons.chevron_right_rounded, color: C.grey),
            ]),
          ),
          gap16,
          _row(context, Icons.person_rounded, 'Account', '/edit-profile'), gap12,
          _row(context, Icons.notifications_rounded, 'Notifications', '/notif-settings'), gap12,
          _row(context, Icons.lock_rounded, 'Privacy', '/privacy'), gap12,
          _row(context, Icons.palette_rounded, 'Appearance & language', '/appearance'), gap12,
          _row(context, Icons.help_rounded, 'Help & support', '/help'),
          gap20,
          PrimaryBtn('Log out', danger: true, onTap: () async {
            final ok = await confirmDialog(context, 'Log out?', 'You can log back in any time.', 'Log out');
            if (ok && context.mounted) {
              await store.logout();
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (r) => false);
            }
          }),
        ]),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfileScreen> {
  late final name = TextEditingController(text: store.user['name']);
  late final role = TextEditingController(text: store.user['role']);
  late final emailCtl = TextEditingController(text: store.user['email'] ?? '');
  late final phone = TextEditingController(text: store.user['phone'] ?? '');
  String? error;
  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Edit profile',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Center(child: UserAvatar(radius: 44)),
        gap20,
        Field('Full name', name), gap16,
        Field('Email', emailCtl, readOnly: true, suffix: const Icon(Icons.lock_outline_rounded, size: 18, color: C.grey)), gap16,
        Field('Role', role), gap16,
        Field('Contact number', phone, hint: '+92 300 1234567', keyboard: TextInputType.phone), gap16,
        if (error != null) ...[ErrorBanner(error!), gap16],
        PrimaryBtn('Save changes', onTap: () {
          if (name.text.trim().isEmpty) { setState(() => error = 'Name cannot be empty.'); return; }
          final ph = phone.text.trim();
          if (ph.isNotEmpty && AppStore.normPhone(ph).length < 8) { setState(() => error = 'Enter the number with country code, e.g. +92 300 1234567.'); return; }
          store.updateProfile(name.text.trim(), role.text.trim(), ph);
          Navigator.of(context).pop();
          toast(context, 'Profile saved');
        }),
      ]),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    Widget sw(String label, String hint, String key) => SwitchRow(label, hint, store.setting(key), (v) => store.update(() => store.settings[key] = v));
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Privacy',
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Card2(child: Column(children: [
            sw('Show online status', 'If off, you also cannot see teammates\' status', 'online'),
            sw('Read receipts', 'If off, you also cannot see when others read your messages', 'read'),
            sw('Discoverable by email', 'If off, you cannot add teammates by email either', 'discEmail'),
            sw('Discoverable by contact no.', 'If off, you cannot add teammates by number either', 'discPhone'),
          ])),
          const SectionTitle('Default permission for shared files'),
          Chips(const ['view', 'edit'], '${store.settings['perm']}', (v) => store.update(() => store.settings['perm'] = v), labels: const {'view': 'Can view', 'edit': 'Can edit'}),
          gap20,
          PrimaryBtn('Clear data on this device', danger: true, onTap: () async {
            final ok = await confirmDialog(context, 'Clear data on this device?', 'Removes projects, tasks and files from this phone. Your account stays.', 'Clear');
            if (ok && context.mounted) {
              await store.resetAll();
              if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false);
            }
          }),
        ]),
      ),
    );
  }
}

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Appearance & language',
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Theme', style: ts(13, w: FontWeight.w600, color: _fg())),
          gap8,
          Chips(const ['Light', 'Dark', 'System'], store.themeMode, (v) => store.update(() => store.themeMode = v)),
          const SectionTitle('Language'),
          Card2(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final l in const ['English', 'Urdu', 'Arabic', 'Spanish', 'French'])
                ListTile(
                  title: Text(l, style: ts(14, color: _fg())),
                  trailing: store.language == l ? const Icon(Icons.check_rounded, color: C.primary) : null,
                  onTap: () => store.update(() => store.language = l),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpState();
}

class _HelpState extends State<HelpScreen> {
  int open = -1;
  final msg = TextEditingController();
  String? error;
  bool sent = false;
  static const faqs = [
    ['How do I add a task?', 'Open a project and tap Add Task, or use the + button in the bottom bar.'],
    ['How do I share a file?', 'Open Documents, tap the share icon on a file, choose people and a permission.'],
    ['Where is my data stored?', 'Everything is stored on this device only. Resetting data in Privacy clears it.'],
    ['How do I change the theme?', 'Go to Settings, then Appearance & language.'],
  ];
  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Help & support',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < faqs.length; i++) ...[
          Card2(
            onTap: () => setState(() => open = open == i ? -1 : i),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(faqs[i][0], style: ts(14, w: FontWeight.w500, color: _fg()))), Icon(open == i ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: C.grey)]),
              if (open == i) ...[gap8, Text(faqs[i][1], style: ts(13, color: C.text2, h: 1.5))],
            ]),
          ),
          gap8,
        ],
        const SectionTitle('Contact support'),
        if (sent) const OkBanner('Message sent. We will reply by email.') else ...[
          Field('Your message', msg, lines: 4),
          gap12,
          if (error != null) ...[ErrorBanner(error!), gap12],
          PrimaryBtn('Send message', onTap: () {
            if (msg.text.trim().isEmpty) { setState(() => error = 'Write a message first.'); return; }
            setState(() { sent = true; error = null; });
          }),
        ],
      ]),
    );
  }
}

class _StateScreen extends StatelessWidget {
  final IconData icon;
  final String title, body, action, route;
  const _StateScreen(this.icon, this.title, this.body, this.action, this.route);
  @override
  Widget build(BuildContext context) => Screen(
        scroll: false,
        body: Column(children: [
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 96, height: 96, decoration: const BoxDecoration(color: C.light, shape: BoxShape.circle), child: Icon(icon, size: 44, color: C.primary)),
              const SizedBox(height: 24),
              Text(title, style: ts(22, w: FontWeight.w600, color: _fg())),
              gap12,
              Text(body, textAlign: TextAlign.center, style: ts(14, color: C.grey, h: 1.5)),
            ]),
          ),
          PrimaryBtn(action, onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => false)),
        ]),
      );
}

class EmptyScreen extends StatelessWidget {
  const EmptyScreen({super.key});
  @override
  Widget build(BuildContext context) => const _StateScreen(Icons.inbox_rounded, 'Nothing here yet', 'Create your first project to get started.', 'Add project', '/add-project');
}

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});
  @override
  Widget build(BuildContext context) => const _StateScreen(Icons.wifi_off_rounded, 'You are offline', 'Check your connection and try again.', 'Try again', '/loading');
}

class ErrorScreen extends StatelessWidget {
  const ErrorScreen({super.key});
  @override
  Widget build(BuildContext context) => const _StateScreen(Icons.error_outline_rounded, 'Something went wrong', 'An unexpected error occurred. Please try again.', 'Back to home', '/home');
}
