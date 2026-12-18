import 'package:flutter/material.dart';
import '../main.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

Color tileFor(int i) => const [Color(0xFFFFE0EE), Color(0xFFDDF7F8), Color(0xFFFFE8D2), Color(0xFFFFF3B8), Color(0xFFE3F0FF)][i % 5];
Color accentFor(int i) => const [Color(0xFFFF4F9A), C.icon, Color(0xFFFF8A1F), Color(0xFFE0A800), Color(0xFF0A84FF)][i % 5];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final dark = store.themeMode == 'Dark';
        final fg = dark ? Colors.white : C.text;
        final todayTasks = store.tasks.where((t) => t.date == '2022-05-25').toList();
        final done = todayTasks.where((t) => t.status == 'Done').length;
        final pct = todayTasks.isEmpty ? 0 : (done * 100 / todayTasks.length).round();
        final unread = store.notices.any((n) => !n.read);
        return Screen(
          back: false,
          nav: const AppNav(0),
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              GestureDetector(
                onTap: () => go(context, '/settings'),
                child: const CircleAvatar(radius: 23, backgroundImage: AssetImage('assets/avatar.png')),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Hello!', style: ts(13, color: fg)),
                  Text(store.user['name'] ?? '', style: ts(19, w: FontWeight.w600, color: fg), overflow: TextOverflow.ellipsis),
                ]),
              ),
              IconButton(tooltip: 'Search', icon: Icon(Icons.search_rounded, color: fg), onPressed: () => go(context, '/search')),
              IconButton(
                tooltip: 'Notifications',
                icon: Stack(children: [
                  Icon(Icons.notifications_rounded, color: fg),
                  if (unread) Positioned(right: 0, top: 0, child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: C.primary, shape: BoxShape.circle))),
                ]),
                onPressed: () => go(context, '/notifications'),
              ),
            ]),
            gap20,
            Container(
              height: 146,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: C.primary, borderRadius: BorderRadius.circular(24), boxShadow: const [BoxShadow(color: Color(0x99087F89), blurRadius: 30, offset: Offset(0, 18), spreadRadius: -18)]),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(pct >= 80 ? "Your today's task\nalmost done!" : "Your today's task\nin progress", style: ts(14, color: Colors.white, h: 1.35)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => go(context, '/today'),
                      child: Container(
                        height: 34, width: 111,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: const Color(0xFFE8FBFC), borderRadius: BorderRadius.circular(10)),
                        child: Text('View Task', style: ts(13, w: FontWeight.w600, color: C.dark)),
                      ),
                    ),
                  ]),
                ),
                SizedBox(
                  width: 76, height: 76,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(width: 76, height: 76, child: CircularProgressIndicator(value: pct / 100, strokeWidth: 7, color: Colors.white, backgroundColor: Colors.white24, strokeCap: StrokeCap.round)),
                    Text('$pct%', style: ts(12, w: FontWeight.w500, color: Colors.white)),
                  ]),
                ),
              ]),
            ),
            SectionTitle('In Progress', trailing: GestureDetector(onTap: () => go(context, '/projects'), child: Text('See all', style: ts(12, w: FontWeight.w500, color: C.dark)))),
            SizedBox(
              height: 115,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < store.projects.length && i < 4; i++) _progressCard(context, store.projects[i], i),
              ]),
            ),
            SectionTitle('Task Groups', trailing: GestureDetector(onTap: () => go(context, '/projects'), child: Text('See all', style: ts(12, w: FontWeight.w500, color: C.dark)))),
            for (var i = 0; i < store.projects.length; i++) ...[
              _groupRow(context, store.projects[i], i),
              gap12,
            ],
          ]),
        );
      },
    );
  }

  Widget _progressCard(BuildContext context, Project p, int i) {
    final pr = store.progress(p.id);
    return GestureDetector(
      onTap: () => go(context, '/project', args: p.id),
      child: Container(
        width: 202,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: [const Color(0xFFE3F0FF), const Color(0xFFFFE4DA)][i % 2], borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.group == 'Work' ? 'Office Project' : p.group == 'Personal' ? 'Personal Project' : 'Study', style: ts(11, color: C.text2)),
          const SizedBox(height: 8),
          Expanded(child: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(14, w: FontWeight.w500, color: C.text, h: 1.3))),
          ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(value: pr / 100, minHeight: 6, backgroundColor: Colors.white, color: i % 2 == 0 ? const Color(0xFF0A84FF) : const Color(0xFFFF6B3D))),
        ]),
      ),
    );
  }

  Widget _groupRow(BuildContext context, Project p, int i) {
    final n = store.tasks.where((t) => t.projectId == p.id).length;
    final pr = store.progress(p.id);
    return Card2(
      onTap: () => go(context, '/project', args: p.id),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: tileFor(i), borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.work_rounded, size: 18, color: accentFor(i)),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w: FontWeight.w500, color: store.themeMode == 'Dark' ? Colors.white : C.text)),
            Text('$n Tasks', style: ts(11, color: C.grey)),
          ]),
        ),
        SizedBox(
          width: 42, height: 42,
          child: Stack(alignment: Alignment.center, children: [
            CircularProgressIndicator(value: pr / 100, strokeWidth: 4, color: accentFor(i), backgroundColor: tileFor(i), strokeCap: StrokeCap.round),
            Text('$pr%', style: ts(10, w: FontWeight.w500, color: store.themeMode == 'Dark' ? Colors.white : C.text)),
          ]),
        ),
      ]),
    );
  }
}
