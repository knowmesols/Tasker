import 'package:flutter/material.dart';
import '../main.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

Color _fg() => store.themeMode == 'Dark' ? Colors.white : C.text;
Color _typeBg(String t) => t == 'PDF' ? const Color(0xFFFFE0EE) : t == 'FIG' ? const Color(0xFFDDF7F8) : const Color(0xFFD2F2F4);
Color _typeFg(String t) => t == 'PDF' ? const Color(0xFFB0235F) : C.okFg;
String get _me => store.user['name'] ?? 'You';

Widget typeTile(String t) => Container(
      width: 38, height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: _typeBg(t), borderRadius: BorderRadius.circular(10)),
      child: Text(t, style: ts(10, w: FontWeight.w600, color: _typeFg(t))),
    );

class FilesScreen extends StatefulWidget {
  const FilesScreen({super.key});
  @override
  State<FilesScreen> createState() => _FilesState();
}

class _FilesState extends State<FilesScreen> {
  String tab = 'My files', kind = 'All', q = '', sort = 'Newest';
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        var list = store.files.where((f) {
          final mine = f.owner == _me;
          final sharedWithMe = !mine && f.shared.containsKey(_me);
          if (tab == 'My files' ? !mine : !sharedWithMe) return false;
          if (kind != 'All' && f.type != kind) return false;
          if (q.isNotEmpty && !f.name.toLowerCase().contains(q.toLowerCase())) return false;
          return true;
        }).toList();
        if (sort == 'Name') list.sort((a, b) => a.name.compareTo(b.name));
        if (sort == 'Newest') list = list.reversed.toList();
        return Screen(
          title: 'Documents',
          back: false,
          nav: const AppNav(2),
          trailing: IconButton(tooltip: 'Notifications', icon: Icon(Icons.notifications_rounded, color: _fg()), onPressed: () => go(context, '/notifications')),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => q = v),
                  style: ts(14),
                  decoration: InputDecoration(
                    hintText: 'Search files', hintStyle: ts(14, color: C.off), filled: true, fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.search_rounded, color: C.grey),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 2)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: C.primary,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => go(context, '/upload'), child: const SizedBox(width: 50, height: 50, child: Icon(Icons.upload_rounded, color: Colors.white))),
              ),
            ]),
            gap16,
            Chips(const ['My files', 'Shared with me'], tab, (v) => setState(() => tab = v)),
            gap12,
            Row(children: [
              Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Chips(const ['All', 'PDF', 'DOC', 'FIG'], kind, (v) => setState(() => kind = v)))),
              PopupMenuButton<String>(
                tooltip: 'Sort',
                icon: const Icon(Icons.sort_rounded, color: C.dark),
                onSelected: (v) => setState(() => sort = v),
                itemBuilder: (_) => const [PopupMenuItem(value: 'Newest', child: Text('Newest first')), PopupMenuItem(value: 'Name', child: Text('Name (A-Z)'))],
              ),
            ]),
            gap16,
            if (list.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: Text('No files here yet.', style: ts(13, color: C.grey)))),
            for (final f in list) ...[
              Card2(
                onTap: () => go(context, '/file', args: f.id),
                child: Row(children: [
                  typeTile(f.type),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w: FontWeight.w500, color: _fg())),
                      Text(f.owner == _me ? '${f.size} · ${f.shared.isEmpty ? 'Only you' : 'Shared with ${f.shared.length}'}' : '${f.size} · from ${f.owner}', style: ts(11, color: C.grey)),
                    ]),
                  ),
                  if (f.owner == _me)
                    IconButton(tooltip: 'Share', icon: const Icon(Icons.share_rounded, color: C.dark, size: 20), onPressed: () => go(context, '/share', args: f.id))
                  else
                    Badge2(f.shared[_me] == 'edit' ? 'Can edit' : 'Can view', C.light, C.okFg),
                ]),
              ),
              gap12,
            ],
          ]),
        );
      },
    );
  }
}

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});
  @override
  State<UploadScreen> createState() => _UploadState();
}

class _UploadState extends State<UploadScreen> {
  String? picked;
  bool bad = false;
  int n = 0;
  bool cancelled = false, retried = false, share = true;
  late String project = store.projects.first.id;

  static const outcomes = [
    ['Design brief.pdf', '1.2 MB', 'ok'],
    ['Archive.zip is 82 MB. The limit is 50 MB.', '', 'bad'],
    ['Clip.mov is not supported. Use PDF, DOC, XLS or FIG.', '', 'bad'],
  ];

  void _pick() {
    final o = outcomes[n % 3];
    setState(() {
      bad = o[2] == 'bad';
      picked = bad ? o[0] : 'Selected: ${o[0]} (${o[1]})';
      if (!bad) _selected = [o[0], o[1]];
      n++;
    });
  }

  List<String>? _selected;

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Upload File',
      bottom: PrimaryBtn(share ? 'Upload and share' : 'Upload', onTap: () {
        if (_selected == null) {
          setState(() { picked = 'Choose a file first.'; bad = true; });
          return;
        }
        final f = FileItem(store.newId('f'), _selected![0], _selected![0].split('.').last.toUpperCase() == 'PDF' ? 'PDF' : 'DOC', _me, project, _selected![1]);
        store.update(() => store.files.add(f));
        if (share) {
          Navigator.of(context).pushReplacementNamed('/share', arguments: f.id);
        } else {
          Navigator.of(context).pop();
        }
      }),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.75), border: Border.all(color: const Color(0xFF5ED0D8), width: 2), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: C.light, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.upload_rounded, color: C.dark, size: 26)),
            gap8,
            Text('Choose a file to upload', style: ts(14, w: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('PDF, DOC, XLS and FIG, up to 50 MB', style: ts(11, color: C.grey)),
            gap12,
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SmallLink('Browse files', _pick),
              const SizedBox(width: 10),
              SmallLink('Take photo', () => setState(() { picked = 'Captured: Photo 2041.jpg (2.4 MB)'; bad = false; _selected = ['Photo 2041.jpg', '2.4 MB']; })),
            ]),
            if (picked != null) ...[gap12, bad ? ErrorBanner(picked!) : OkBanner(picked!)],
          ]),
        ),
        SectionTitle('Uploading'),
        if (!cancelled)
          Card2(
            child: Column(children: [
              Row(children: [
                Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFDDF7F8), borderRadius: BorderRadius.circular(10)), child: Text('FIG', style: ts(10, w: FontWeight.w600, color: C.okFg))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Wireframes v3.fig', style: ts(14, w: FontWeight.w500)), Text('9.5 of 14 MB · 68%', style: ts(11, color: C.grey))])),
                IconButton(tooltip: 'Cancel upload', icon: const Icon(Icons.close_rounded, size: 18, color: C.dark), onPressed: () => setState(() => cancelled = true)),
              ]),
              gap8,
              ClipRRect(borderRadius: BorderRadius.circular(3), child: const LinearProgressIndicator(value: 0.68, minHeight: 6, backgroundColor: C.light, color: C.primary)),
            ]),
          )
        else
          const ErrorBanner('Upload cancelled: Wireframes v3.fig'),
        gap12,
        Card2(
          child: Row(children: [
            Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFD2F2F4), borderRadius: BorderRadius.circular(10)), child: Text('XLS', style: ts(10, w: FontWeight.w600, color: C.okFg))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Budget 2022.xlsx', style: ts(14, w: FontWeight.w500)), Text(retried ? '1.8 MB · Uploaded' : 'Upload failed. Check your connection', style: ts(11, color: retried ? C.grey : C.errFg))])),
            if (!retried) SmallLink('Retry', () => setState(() => retried = true)),
          ]),
        ),
        gap16,
        DropFieldSimple(project, (v) => setState(() => project = v)),
        gap12,
        Card2(child: SwitchRow('Share with team after upload', share ? 'Sara, Omar and Hina will be notified' : 'Only you can see it', share, (v) => setState(() => share = v))),
      ]),
    );
  }
}

class DropFieldSimple extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const DropFieldSimple(this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) => Card2(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: value,
            style: ts(14, w: FontWeight.w600),
            items: [for (final p in store.projects) DropdownMenuItem(value: p.id, child: Text('Add to: ${p.name}', overflow: TextOverflow.ellipsis))],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      );
}

class ShareScreen extends StatefulWidget {
  final String fileId;
  const ShareScreen({super.key, required this.fileId});
  @override
  State<ShareScreen> createState() => _ShareState();
}

class _ShareState extends State<ShareScreen> {
  late FileItem f = store.files.firstWhere((e) => e.id == widget.fileId);
  late Set<String> chosen = f.shared.keys.toSet();
  late String perm = 'edit';
  String expiry = 'Never';
  bool copied = false, sent = false, tried = false;
  final msg = TextEditingController(text: 'Here are the latest files. Let me know what you think.');

  @override
  Widget build(BuildContext context) {
    final people = members.where((m) => m.name != _me).toList();
    if (sent) {
      return Screen(
        title: 'Share File',
        back: false,
        body: Card2(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 28),
          child: Column(children: [
            Container(width: 72, height: 72, decoration: const BoxDecoration(color: C.light, shape: BoxShape.circle), child: Center(child: Container(width: 48, height: 48, decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.white)))),
            gap16,
            Text('File shared', style: ts(20, w: FontWeight.w600, color: _fg())),
            gap8,
            Text('${chosen.length == 1 ? chosen.first : '${chosen.first} and ${chosen.length - 1} ${chosen.length == 2 ? 'other' : 'others'}'} can now ${perm == 'edit' ? 'edit' : 'view'} ${f.name}.', textAlign: TextAlign.center, style: ts(13, color: C.text2, h: 1.5)),
            const SizedBox(height: 24),
            PrimaryBtn('Done', onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/files', (r) => r.settings.name == '/home')),
          ]),
        ),
      );
    }
    return Screen(
      title: 'Share File',
      bottom: PrimaryBtn(chosen.isEmpty ? 'Share' : 'Share with ${chosen.length} ${chosen.length == 1 ? 'person' : 'people'}', onTap: () {
        if (chosen.isEmpty) {
          setState(() => tried = true);
          return;
        }
        store.update(() {
          for (final n in chosen) { f.shared[n] = perm; }
          f.shared.removeWhere((k, v) => !chosen.contains(k));
          store.activity.insert(0, {'who': _me, 'what': 'shared ${f.name}', 'when': 'Just now'});
        });
        setState(() => sent = true);
      }),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Card2(child: Row(children: [typeTile(f.type), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.name, style: ts(14, w: FontWeight.w500, color: _fg())), Text(f.size, style: ts(11, color: C.grey))]))])),
        SectionTitle('Share with'),
        Card2(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < people.length; i++)
              CheckboxListTile(
                value: chosen.contains(people[i].name),
                onChanged: (v) => setState(() => v == true ? chosen.add(people[i].name) : chosen.remove(people[i].name)),
                activeColor: C.primary,
                controlAffinity: ListTileControlAffinity.trailing,
                secondary: CircleAvatar(backgroundColor: tileColor(i), child: Text(people[i].initials, style: ts(13, w: FontWeight.w600))),
                title: Text(people[i].name, style: ts(14, w: FontWeight.w500, color: _fg())),
                subtitle: Text(people[i].role, style: ts(11, color: C.grey)),
              ),
          ]),
        ),
        if (tried && chosen.isEmpty) ...[gap12, const ErrorBanner('Choose at least one person to share this file with.')],
        SectionTitle('Permission'),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: C.light, borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            for (final p in const ['view', 'edit'])
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => perm = p),
                  child: Container(height: 34, alignment: Alignment.center, decoration: BoxDecoration(color: perm == p ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(10)), child: Text(p == 'view' ? 'Can view' : 'Can edit', style: ts(12, w: FontWeight.w500, color: perm == p ? C.dark : C.text2))),
                ),
              ),
          ]),
        ),
        gap16,
        Field('Message (optional)', msg, lines: 3),
        gap16,
        Card2(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.link_rounded, color: C.dark),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Anyone in your team', style: ts(14, w: FontWeight.w500, color: _fg())), Text('with the link', style: ts(11, color: C.grey))])),
              SmallLink(copied ? 'Link copied' : 'Copy link', () => setState(() => copied = true)),
            ]),
            gap12,
            Text('Link expires', style: ts(11, color: C.grey)),
            gap8,
            Chips(const ['Never', '24 hours', '7 days'], expiry, (v) => setState(() => expiry = v)),
            gap8,
            Text(expiry == 'Never' ? 'The link works until you stop sharing.' : 'The link stops working after $expiry.', style: ts(11, color: C.grey)),
          ]),
        ),
      ]),
    );
  }

  Color tileColor(int i) => const [Color(0xFFFFD9EA), Color(0xFFDDF0FC), Color(0xFFFFF1B8)][i % 3];
}

class FileDetailsScreen extends StatefulWidget {
  final String fileId;
  const FileDetailsScreen({super.key, required this.fileId});
  @override
  State<FileDetailsScreen> createState() => _FileDetailsState();
}

class _FileDetailsState extends State<FileDetailsScreen> {
  bool renaming = false, saved = false, renameBad = false;
  final nameCtl = TextEditingController();
  final comment = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final matches = store.files.where((e) => e.id == widget.fileId);
        if (matches.isEmpty) return const Screen(title: 'File Details', body: Text('This file no longer exists.'));
        final f = matches.first;
        final mine = f.owner == _me;
        return Screen(
          title: 'File Details',
          bottom: Row(children: [
            SizedBox(width: 120, child: PrimaryBtn(saved ? 'Saved' : 'Download', secondary: true, onTap: () { setState(() => saved = true); toast(context, 'Saved ${f.name} to this device (demo)'); })),
            const SizedBox(width: 12),
            if (mine) Expanded(child: PrimaryBtn('Share', onTap: () => go(context, '/share', args: f.id))),
          ]),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 150,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(height: 10, width: 120, decoration: BoxDecoration(color: Colors.white54, borderRadius: BorderRadius.circular(5))),
                gap8,
                Container(height: 56, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12))),
                gap8,
                Row(children: [for (final o in [0.35, 0.18, 0.35]) Expanded(child: Container(height: 40, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: Colors.white.withOpacity(o), borderRadius: BorderRadius.circular(10))))]),
              ]),
            ),
            gap16,
            if (!renaming)
              Row(children: [
                Expanded(child: Text(f.name, style: ts(18, w: FontWeight.w600, color: _fg()))),
                if (mine) SmallLink('Rename', () => setState(() { renaming = true; nameCtl.text = f.name; })),
              ])
            else ...[
              Row(children: [
                Expanded(child: TextField(controller: nameCtl, style: ts(14), decoration: InputDecoration(isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
                const SizedBox(width: 8),
                SmallLink('Save', () {
                  final n = nameCtl.text.trim();
                  if (n.isEmpty) { setState(() => renameBad = true); return; }
                  store.update(() => f.name = n);
                  setState(() { renaming = false; renameBad = false; });
                }),
              ]),
              if (renameBad) ...[gap8, const ErrorBanner('File name cannot be empty.')],
            ],
            const SizedBox(height: 4),
            Text('${f.size} · Updated 2 hr ago', style: ts(12, color: C.grey)),
            gap16,
            Card2(
              padding: EdgeInsets.zero,
              child: Column(children: [
                _kv('Owner', f.owner == _me ? '$_me (You)' : f.owner, true),
                _kv('Project', store.projectById(f.projectId)?.name ?? '-', true),
                _kv('Created', '12 May, 2022', false),
              ]),
            ),
            SectionTitle('Shared with', trailing: mine ? SmallLink('Manage', () => go(context, '/share', args: f.id)) : null),
            if (f.shared.isEmpty) Text('Not shared with anyone yet.', style: ts(13, color: C.grey)),
            if (f.shared.isNotEmpty)
              Card2(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final e in f.shared.entries)
                    ListTile(
                      leading: CircleAvatar(backgroundColor: const Color(0xFFFFD9EA), child: Text(e.key.split(' ').map((x) => x[0]).take(2).join(), style: ts(13, w: FontWeight.w600))),
                      title: Text(e.key, style: ts(14, w: FontWeight.w500, color: _fg())),
                      trailing: Badge2(e.value == 'edit' ? 'Can edit' : 'Can view', C.okBg, C.okFg),
                    ),
                ]),
              ),
            SectionTitle('Comments'),
            for (final c in f.comments) ...[
              Card2(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Text(c['who']!, style: ts(12, w: FontWeight.w600, color: _fg())), const Spacer(), Text(c['when']!, style: ts(11, color: C.grey))]),
                  const SizedBox(height: 4),
                  Text(c['text']!, style: ts(13, color: C.text2, h: 1.5)),
                ]),
              ),
              gap8,
            ],
            Row(children: [
              Expanded(child: TextField(controller: comment, style: ts(13), decoration: InputDecoration(hintText: 'Add a comment', isDense: true, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border))))),
              const SizedBox(width: 8),
              SmallLink('Post', () {
                final t = comment.text.trim();
                if (t.isEmpty) return;
                store.update(() => f.comments.add({'who': 'You', 'when': 'Just now', 'text': t}));
                comment.clear();
              }),
            ]),
            if (mine) ...[
              gap20,
              PrimaryBtn('Delete file', danger: true, onTap: () async {
                final ok = await confirmDialog(context, 'Delete ${f.name}?', 'People it was shared with will lose access.', 'Delete');
                if (ok && context.mounted) {
                  store.update(() => store.files.removeWhere((e) => e.id == f.id));
                  Navigator.of(context).pop();
                }
              }),
            ],
          ]),
        );
      },
    );
  }

  Widget _kv(String k, String v, bool line) => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(border: line ? const Border(bottom: BorderSide(color: C.divider)) : null),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(k, style: ts(12, color: C.grey)), Flexible(child: Text(v, textAlign: TextAlign.right, style: ts(13, w: FontWeight.w500, color: _fg())))]),
      );
}
