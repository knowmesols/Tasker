import 'dart:io';
import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../main.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'home.dart';
import 'tasks.dart';

Color _fg() => store.themeMode == 'Dark' ? Colors.white : C.text;

ImageProvider projectLogo(String path) {
  if (path.isNotEmpty && File(path).existsSync()) return FileImage(File(path));
  return const AssetImage('assets/app_logo.png');
}


class AddProjectScreen extends StatefulWidget {
  const AddProjectScreen({super.key});
  @override
  State<AddProjectScreen> createState() => _AddProjectState();
}

class _AddProjectState extends State<AddProjectScreen> {
  final name = TextEditingController();
  final desc = TextEditingController();
  String group = 'Work';
  String start = todayIso(), end = isoDate(DateTime.now().add(const Duration(days: 30)));
  String logoPath = '';
  String? error;

  static String _label(String iso) {
    final p = DateTime.parse(iso);
    return '${p.day} ${monthNames[p.month - 1]}, ${p.year}';
  }

  Future<void> _pickLogo() async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_library_rounded, color: C.primary), title: const Text('Choose from gallery'), onTap: () => Navigator.pop(c, ImageSource.gallery)),
          ListTile(leading: const Icon(Icons.photo_camera_rounded, color: C.primary), title: const Text('Take a photo'), onTap: () => Navigator.pop(c, ImageSource.camera)),
          if (logoPath.isNotEmpty) ListTile(leading: const Icon(Icons.restart_alt_rounded, color: C.primary), title: const Text('Use Tasker logo'), onTap: () { Navigator.pop(c); setState(() => logoPath = ''); }),
        ]),
      ),
    );
    if (src == null) return;
    try {
      final x = await ImagePicker().pickImage(source: src, maxWidth: 800, imageQuality: 85);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final dest = '${dir.path}/logo-${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(x.path).copy(dest);
      if (mounted) setState(() => logoPath = dest);
    } catch (e) {
      if (mounted) setState(() => error = 'Could not load the image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Add Project',
      trailing: IconButton(tooltip: 'Notifications', icon: Icon(Icons.notifications_rounded, color: _fg()), onPressed: () => go(context, '/notifications')),
      bottom: PrimaryBtn('Add Project', onTap: () {
        if (name.text.trim().isEmpty) {
          setState(() => error = 'Enter a project name before adding it.');
          return;
        }
        if (end.compareTo(start) < 0) {
          setState(() => error = 'End date cannot be before the start date.');
          return;
        }
        final p = Project(store.newId('p'), name.text.trim(), group, desc.text.trim(), _label(start), _label(end), logo: logoPath);
        store.update(() {
          store.projects.add(p);
          store.activity.insert(0, {'who': store.user['name']!, 'what': 'created the project ${p.name}', 'when': 'Just now'});
        });
        Navigator.of(context).pushNamedAndRemoveUntil('/project', (r) => r.settings.name == '/home', arguments: p.id);
      }),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DropField<String>('Task Group', group, {'Work': 'Work', 'Personal': 'Personal', 'Study': 'Study'}, (v) => setState(() => group = v)),
        gap16,
        Field('Project Name', name, hint: 'Grocery Shopping App'),
        gap16,
        if (error != null) ...[ErrorBanner(error!), gap16],
        Field('Description', desc, lines: 4, hint: 'What is this project about?'),
        gap16,
        DateField('Start Date', start, (v) => setState(() { start = v; if (end.compareTo(start) < 0) end = start; })),
        gap16,
        DateField('End Date', end, (v) => setState(() => end = v), first: DateTime.parse(start)),
        gap16,
        Card2(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            CircleAvatar(radius: 22, backgroundImage: projectLogo(logoPath)),
            const SizedBox(width: 12),
            Expanded(child: Text(logoPath.isEmpty ? 'Project logo (Tasker default)' : 'Custom logo selected', style: ts(14, w: FontWeight.w600, color: _fg()))),
            SmallLink('Change Logo', _pickLogo),
          ]),
        ),
      ]),
    );
  }
}

class AllProjectsScreen extends StatefulWidget {
  const AllProjectsScreen({super.key});
  @override
  State<AllProjectsScreen> createState() => _AllProjectsState();
}

class _AllProjectsState extends State<AllProjectsScreen> {
  String tab = 'All';
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.projects.where((p) {
          final pr = store.progress(p.id);
          return tab == 'All' || (tab == 'Completed' ? pr == 100 : pr < 100);
        }).toList();
        return Screen(
          title: 'All projects',
          bottom: PrimaryBtn('New project', onTap: () => go(context, '/add-project')),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Chips(const ['All', 'Active', 'Completed'], tab, (v) => setState(() => tab = v)),
            gap16,
            if (list.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Center(child: Text('No projects here yet.', style: ts(13, color: C.grey)))),
            for (var i = 0; i < list.length; i++) ...[
              Card2(
                onTap: () => go(context, '/project', args: list[i].id),
                child: Row(children: [
                  Container(
                    width: 38, height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: tileFor(i), borderRadius: BorderRadius.circular(12)),
                    child: Text(list[i].name[0].toUpperCase(), style: ts(12, w: FontWeight.w600)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(list[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w: FontWeight.w500, color: _fg())),
                      const SizedBox(height: 6),
                      ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: store.progress(list[i].id) / 100, minHeight: 5, backgroundColor: C.light, color: C.primary)),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Text('${store.progress(list[i].id)}%', style: ts(11, color: C.grey)),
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

class ProjectScreen extends StatelessWidget {
  final String projectId;
  const ProjectScreen({super.key, required this.projectId});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final p = store.projectById(projectId);
        if (p == null) return const Screen(title: 'Project Details', body: Text('This project no longer exists.'));
        final tasks = store.tasks.where((t) => t.projectId == p.id).toList();
        final done = tasks.where((t) => t.status == 'Done').length;
        final pr = store.progress(p.id);
        return Screen(
          title: 'Project Details',
          trailing: IconButton(tooltip: 'Notifications', icon: Icon(Icons.notifications_rounded, color: _fg()), onPressed: () => go(context, '/notifications')),
          bottom: PrimaryBtn('Add Task', onTap: () => go(context, '/add-task', args: p.id)),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Card2(
              child: Row(children: [
                CircleAvatar(radius: 24, backgroundImage: projectLogo(p.logo)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: ts(16, w: FontWeight.w600, color: _fg())),
                    const SizedBox(height: 4),
                    Badge2(p.group, const Color(0xFFFFE0EE), const Color(0xFFB0235F)),
                  ]),
                ),
              ]),
            ),
            gap16,
            Container(
              height: 120,
              padding: const EdgeInsets.symmetric(horizontal: 22),
              decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(24)),
              child: Row(children: [
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Overall progress', style: ts(12, color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text('$done of ${tasks.length} tasks', style: ts(22, w: FontWeight.w600, color: Colors.white)),
                    Text('done so far', style: ts(12, color: Colors.white70)),
                  ]),
                ),
                SizedBox(
                  width: 76, height: 76,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(width: 76, height: 76, child: CircularProgressIndicator(value: pr / 100, strokeWidth: 7, color: Colors.white, backgroundColor: Colors.white24, strokeCap: StrokeCap.round)),
                    Text('$pr%', style: ts(12, w: FontWeight.w500, color: Colors.white)),
                  ]),
                ),
              ]),
            ),
            gap16,
            Row(children: [
              Expanded(child: _date('Start Date', p.start)),
              const SizedBox(width: 12),
              Expanded(child: _date('End Date', p.end)),
            ]),
            gap16,
            Card2(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Description', style: ts(11, color: C.grey)),
                const SizedBox(height: 8),
                Text(p.description.isEmpty ? 'No description.' : p.description, style: ts(12, color: _fg(), h: 1.5)),
              ]),
            ),
            SectionTitle('Tasks (${tasks.length})', trailing: SmallLink('Activity', () => go(context, '/activity'))),
            if (tasks.isEmpty) Text('No tasks yet. Tap Add Task to create one.', style: ts(13, color: C.grey)),
            for (final t in tasks) ...[
              Card2(
                onTap: () => go(context, '/task', args: t.id),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.title, style: ts(14, w: FontWeight.w500, color: _fg())),
                      const SizedBox(height: 4),
                      Text(t.time, style: ts(11, color: const Color(0xFF15803D))),
                    ]),
                  ),
                  statusBadge(t.status),
                ]),
              ),
              gap12,
            ],
          ]),
        );
      },
    );
  }

  Widget _date(String k, String v) => Card2(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          const Icon(Icons.calendar_month_rounded, color: C.icon, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(k, style: ts(11, color: C.grey)), Text(v, style: ts(12, w: FontWeight.w500, color: _fg()))])),
        ]),
      );
}

class ProjectActivityScreen extends StatelessWidget {
  const ProjectActivityScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Activity',
        body: Card2(
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (var i = 0; i < store.activity.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(border: i < store.activity.length - 1 ? const Border(bottom: BorderSide(color: C.divider)) : null),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(radius: 18, backgroundColor: tileFor(i), child: Text(store.activity[i]['who']!.split(' ').map((e) => e[0]).take(2).join(), style: ts(12, w: FontWeight.w600))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text.rich(TextSpan(children: [TextSpan(text: store.activity[i]['who']!, style: ts(13, w: FontWeight.w600, color: _fg())), TextSpan(text: ' ${store.activity[i]['what']}', style: ts(13, color: _fg()))])),
                      const SizedBox(height: 2),
                      Text(store.activity[i]['when']!, style: ts(11, color: C.grey)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

class SuccessScreen extends StatelessWidget {
  final String? projectId;
  const SuccessScreen({super.key, this.projectId});
  @override
  Widget build(BuildContext context) {
    return Screen(
      back: false,
      scroll: false,
      body: Column(children: [
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 96, height: 96,
              decoration: const BoxDecoration(color: C.light, shape: BoxShape.circle),
              child: Center(child: Container(width: 64, height: 64, decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle), child: const Icon(Icons.check_rounded, color: Colors.white, size: 34))),
            ),
            const SizedBox(height: 24),
            Text('Task added', style: ts(24, w: FontWeight.w600)),
            gap12,
            Text('Your task was added to the project and your team has been notified.', textAlign: TextAlign.center, style: ts(14, color: C.grey, h: 1.5)),
          ]),
        ),
        PrimaryBtn('View project', onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/project', (r) => r.settings.name == '/home', arguments: projectId ?? (store.projects.isEmpty ? null : store.projects.first.id))),
        gap12,
        PrimaryBtn('Back to home', secondary: true, onTap: () => Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false)),
      ]),
    );
  }
}
