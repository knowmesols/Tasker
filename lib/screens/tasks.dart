import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../main.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _statuses = ['To-do', 'In Progress', 'Done'];
const _statusLabel = {'To-do': 'To-do', 'In Progress': 'In Progress', 'Done': 'Completed'};
List<String> get _dates {
  final n = DateTime.now();
  return [for (var i = -2; i < 12; i++) isoDate(DateTime(n.year, n.month, n.day + i))];
}

String _dateLabel(String d) {
  final p = DateTime.tryParse(d);
  return p == null ? d : '${p.day} ${monthNames[p.month - 1]}, ${p.year}';
}

Color _fg() => store.themeMode == 'Dark' ? Colors.white : C.text;

String _monthLabel(String d) {
  final p = DateTime.parse(d);
  return '${monthNames[p.month - 1]} ${p.year}';
}

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});
  @override
  State<TodayScreen> createState() => _TodayState();
}

class _TodayState extends State<TodayScreen> {
  String day = todayIso();
  String filter = 'All';
  final days = _dates.take(9).toList();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = store.tasks.where((t) => t.date == day && (filter == 'All' || t.status == filter)).toList();
        return Screen(
          title: "Today's Tasks",
          back: false,
          nav: const AppNav(1),
          trailing: IconButton(tooltip: 'Notifications', icon: Icon(Icons.notifications_rounded, color: _fg()), onPressed: () => go(context, '/notifications')),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(_monthLabel(day), style: ts(13, w: FontWeight.w600, color: _fg())),
              const Spacer(),
              SmallLink('Month view', () => go(context, '/calendar')),
            ]),
            gap12,
            SizedBox(
              height: 78,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final d in days)
                  GestureDetector(
                    onTap: () => setState(() => day = d),
                    child: Container(
                      width: 64,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(color: d == day ? C.primary : Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: softShadow()),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(monthNames[DateTime.parse(d).month - 1].substring(0, 3), style: ts(11, color: d == day ? Colors.white : C.text)),
                        Text('${DateTime.parse(d).day}', style: ts(20, w: FontWeight.w600, color: d == day ? Colors.white : C.text)),
                        Text(weekdayShort[DateTime.parse(d).weekday - 1], style: ts(11, color: d == day ? Colors.white : C.text)),
                      ]),
                    ),
                  ),
              ]),
            ),
            gap16,
            Chips(const ['All', 'To-do', 'In Progress', 'Done'], filter, (v) => setState(() => filter = v), labels: const {'Done': 'Completed'}),
            gap16,
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Column(children: [
                    Text('No tasks here yet.', style: ts(13, color: C.grey)),
                    TextButton(onPressed: () => go(context, '/add-task'), child: Text('Add a task', style: ts(12, w: FontWeight.w500, color: C.dark))),
                  ]),
                ),
              ),
            for (final t in list) ...[
              Card2(
                onTap: () => go(context, '/task', args: t.id),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(store.projectById(t.projectId)?.name ?? '', style: ts(12, color: C.grey)),
                      const SizedBox(height: 5),
                      Text(t.title, style: ts(15, w: FontWeight.w500, color: _fg())),
                      const SizedBox(height: 9),
                      Row(children: [const Icon(Icons.access_time_filled_rounded, size: 13, color: Color(0xFF86D99F)), const SizedBox(width: 6), Text(t.time, style: ts(12, color: const Color(0xFF15803D)))]),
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
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarState();
}

class _CalendarState extends State<CalendarScreen> {
  int vy = DateTime.now().year, vm = DateTime.now().month;
  int sy = DateTime.now().year, sm = DateTime.now().month, sd = DateTime.now().day;
  static const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  String _key(int y, int m, int d) => '$y-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final first = DateTime(vy, vm, 1).weekday % 7; // Sunday = 0
    final count = DateTime(vy, vm + 1, 0).day;
    final sel = _key(sy, sm, sd);
    final dayTasks = store.tasks.where((t) => t.date == sel).toList();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Screen(
        title: 'Calendar',
        body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _arrow(Icons.chevron_left_rounded, () => setState(() { vm--; if (vm < 1) { vm = 12; vy--; } })),
            Text('${names[vm - 1]} $vy', style: ts(17, w: FontWeight.w600, color: _fg())),
            _arrow(Icons.chevron_right_rounded, () => setState(() { vm++; if (vm > 12) { vm = 1; vy++; } })),
          ]),
          gap16,
          Card2(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            child: Column(children: [
              Row(children: [for (final d in ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']) Expanded(child: Center(child: Text(d, style: ts(11, color: C.grey))))]),
              const SizedBox(height: 6),
              for (var r = 0; r < 6; r++)
                Row(children: [
                  for (var c = 0; c < 7; c++) _cell(r * 7 + c - first + 1, count),
                ]),
            ]),
          ),
          SectionTitle('$sd ${names[sm - 1]}', trailing: SmallLink('+ Add task', () => go(context, '/add-task'))),
          if (dayTasks.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 20), child: Center(child: Text('Nothing scheduled for this day.', style: ts(13, color: C.grey)))),
          for (final t in dayTasks) ...[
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
      ),
    );
  }

  Widget _arrow(IconData i, VoidCallback f) => Material(
        color: C.light,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(borderRadius: BorderRadius.circular(14), onTap: f, child: SizedBox(width: 44, height: 44, child: Icon(i, color: C.dark))),
      );

  Widget _cell(int dayNum, int count) {
    final inMonth = dayNum >= 1 && dayNum <= count;
    final selected = inMonth && sy == vy && sm == vm && sd == dayNum;
    final has = inMonth && store.tasks.any((t) => t.date == _key(vy, vm, dayNum));
    return Expanded(
      child: GestureDetector(
        onTap: inMonth ? () => setState(() { sy = vy; sm = vm; sd = dayNum; }) : null,
        child: Container(
          height: 40,
          margin: const EdgeInsets.symmetric(vertical: 1, horizontal: 2),
          decoration: BoxDecoration(color: selected ? C.primary : Colors.transparent, borderRadius: BorderRadius.circular(12)),
          child: Stack(alignment: Alignment.center, children: [
            Text(inMonth ? '$dayNum' : '', style: ts(13, w: FontWeight.w500, color: selected ? Colors.white : C.text)),
            if (has) Positioned(bottom: 5, child: Container(width: 4, height: 4, decoration: BoxDecoration(color: selected ? Colors.white : C.icon, shape: BoxShape.circle))),
          ]),
        ),
      ),
    );
  }
}

class TaskDetailsScreen extends StatelessWidget {
  final String taskId;
  const TaskDetailsScreen({super.key, required this.taskId});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final matches = store.tasks.where((e) => e.id == taskId);
        if (matches.isEmpty) return const Screen(title: 'Task details', body: Text('This task no longer exists.'));
        final t = matches.first;
        final done = t.subs.where((s) => s['d'] == true).length;
        return Screen(
          title: 'Task details',
          trailing: TextButton(onPressed: () => go(context, '/edit-task', args: t.id), child: Text('Edit', style: ts(13, w: FontWeight.w600, color: C.dark))),
          bottom: Row(children: [
            Expanded(child: PrimaryBtn('Project', secondary: true, onTap: () => go(context, '/project', args: t.projectId))),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: PrimaryBtn(t.status == 'Done' ? 'Completed' : 'Mark all complete', onTap: () {
                store.update(() {
                  for (final s in t.subs) { s['d'] = true; }
                  t.status = 'Done';
                });
              }),
            ),
          ]),
          body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Card2(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(store.projectById(t.projectId)?.name ?? '', style: ts(12, color: C.grey)),
                const SizedBox(height: 6),
                Text(t.title, style: ts(20, w: FontWeight.w600, color: _fg())),
                gap12,
                Row(children: [statusBadge(t.status), const SizedBox(width: 8), const Badge2('Today', Color(0xFFDCFCE7), C.okFg)]),
                gap16,
                Row(children: [
                  Expanded(child: _kv('Time', t.time)),
                  Expanded(child: _kv('Due', _dateLabel(t.date))),
                ]),
              ]),
            ),
            SectionTitle('Description'),
            Text(t.description.isEmpty ? 'No description.' : t.description, style: ts(13, color: C.text2, h: 1.6)),
            SectionTitle('Subtasks ${t.subs.isEmpty ? '' : '($done/${t.subs.length})'}'),
            if (t.subs.isEmpty) Text('No subtasks yet.', style: ts(13, color: C.grey)),
            for (var i = 0; i < t.subs.length; i++) ...[
              Card2(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                onTap: () => store.update(() {
                  t.subs[i]['d'] = !(t.subs[i]['d'] == true);
                  final all = t.subs.every((s) => s['d'] == true);
                  final any = t.subs.any((s) => s['d'] == true);
                  t.status = all ? 'Done' : any ? 'In Progress' : 'To-do';
                }),
                child: Row(children: [
                  Container(
                    width: 22, height: 22,
                    decoration: BoxDecoration(color: t.subs[i]['d'] == true ? C.primary : Colors.white, border: Border.all(color: C.primary, width: 2), borderRadius: BorderRadius.circular(7)),
                    child: t.subs[i]['d'] == true ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(t.subs[i]['t'] as String, style: ts(13, color: _fg()).copyWith(decoration: t.subs[i]['d'] == true ? TextDecoration.lineThrough : null)))),
                ]),
              ),
              gap8,
            ],
            gap8,
            AddSubRow(onAdd: (x) => store.update(() {
              t.subs.add({'t': x, 'd': false});
              if (t.status == 'Done') t.status = 'In Progress';
            })),
          ]),
        );
      },
    );
  }

  Widget _kv(String k, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: ts(11, color: C.grey)),
        Text(v, style: ts(14, w: FontWeight.w500, color: _fg())),
      ]);
}

class EditTaskScreen extends StatefulWidget {
  final String taskId;
  const EditTaskScreen({super.key, required this.taskId});
  @override
  State<EditTaskScreen> createState() => _EditTaskState();
}

class _EditTaskState extends State<EditTaskScreen> {
  late Task t;
  final title = TextEditingController();
  final desc = TextEditingController();
  late String project, date, time, status;
  late List<Map<String, dynamic>> subs;
  String? error;

  @override
  void initState() {
    super.initState();
    t = store.tasks.firstWhere((e) => e.id == widget.taskId);
    title.text = t.title;
    desc.text = t.description;
    project = t.projectId;
    date = t.date;
    time = RegExp(r'^\d{1,2}:\d{2} ?(AM|PM)$').hasMatch(t.time) ? t.time : '09:00 AM';
    status = t.status;
    subs = [for (final x in t.subs) Map<String, dynamic>.from(x)];
  }

  @override
  Widget build(BuildContext context) {
    return Screen(
      title: 'Edit task',
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Field('Task title', title),
        gap16,
        Field('Description', desc, lines: 3),
        gap16,
        DropField<String>('Project', project, {for (final p in store.projects) p.id: p.name}, (v) => setState(() => project = v)),
        gap16,
        Row(children: [
          Expanded(child: DateField('Date', date, (v) => setState(() => date = v))),
          const SizedBox(width: 12),
          Expanded(child: TimeField('Time', time, (v) => setState(() => time = v))),
        ]),
        gap16,
        Text('Status', style: ts(13, w: FontWeight.w500, color: C.text2)),
        gap8,
        Chips(_statuses, status, (v) => setState(() => status = v), labels: _statusLabel),
        gap16,
        SubtaskEditor(subs, () => setState(() {})),
        gap20,
        if (error != null) ...[ErrorBanner(error!), gap12],
        PrimaryBtn('Save changes', onTap: () {
          if (title.text.trim().isEmpty) {
            setState(() => error = 'Task title cannot be empty.');
            return;
          }
          store.update(() {
            t.title = title.text.trim();
            t.description = desc.text.trim();
            t.projectId = project;
            t.date = date;
            t.time = time;
            t.status = status;
            t.subs = subs;
          });
          Navigator.of(context).pop();
        }),
        gap12,
        PrimaryBtn('Delete task', danger: true, onTap: () async {
          final ok = await confirmDialog(context, 'Delete this task?', 'This removes it from the project for everyone.', 'Delete');
          if (ok && context.mounted) {
            store.update(() => store.tasks.removeWhere((e) => e.id == t.id));
            Navigator.of(context).pushNamedAndRemoveUntil('/today', (r) => r.settings.name == '/home');
          }
        }),
      ]),
    );
  }
}

class AddTaskScreen extends StatefulWidget {
  final String? projectId;
  const AddTaskScreen({super.key, this.projectId});
  @override
  State<AddTaskScreen> createState() => _AddTaskState();
}

class _AddTaskState extends State<AddTaskScreen> {
  final name = TextEditingController();
  final desc = TextEditingController();
  late String project;
  String date = todayIso(), start = '03:00 PM', status = 'To-do';
  final List<Map<String, dynamic>> subs = [];
  String? error;

  @override
  void initState() {
    super.initState();
    project = widget.projectId ?? (store.projects.isEmpty ? '' : store.projects.first.id);
  }

  @override
  Widget build(BuildContext context) {
    if (store.projects.isEmpty) {
      return Screen(
        title: 'Add Task',
        body: Column(children: [
          Text('Create a project first, then add tasks to it.', style: ts(13, color: C.grey)),
          gap16,
          PrimaryBtn('Add project', onTap: () => Navigator.of(context).pushReplacementNamed('/add-project')),
        ]),
      );
    }
    return Screen(
      title: 'Add Task',
      bottom: PrimaryBtn('Add Task', onTap: () {
        if (name.text.trim().isEmpty) {
          setState(() => error = 'Enter a task name before adding it.');
          return;
        }
        final t = Task(store.newId('t'), project, name.text.trim(), date, start, status, description: desc.text.trim(), subs: subs);
        store.update(() {
          store.tasks.add(t);
          store.activity.insert(0, {'who': store.user['name']!, 'what': 'added the task ${t.title}', 'when': 'Just now'});
        });
        Navigator.of(context).pushReplacementNamed('/success', arguments: project);
      }),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        DropField<String>('Project', project, {for (final p in store.projects) p.id: p.name}, (v) => setState(() => project = v)),
        gap16,
        Field('Task Name', name, hint: 'Define User Flows'),
        gap16,
        if (error != null) ...[ErrorBanner(error!), gap16],
        Field('Description (optional)', desc, lines: 3),
        gap16,
        Row(children: [
          Expanded(child: DateField('Date', date, (v) => setState(() => date = v))),
          const SizedBox(width: 12),
          Expanded(child: TimeField('Start Time', start, (v) => setState(() => start = v))),
        ]),
        gap16,
        Text('Status', style: ts(13, w: FontWeight.w500, color: C.text2)),
        gap8,
        Chips(_statuses, status, (v) => setState(() => status = v), labels: _statusLabel),
        gap16,
        SubtaskEditor(subs, () => setState(() {})),
      ]),
    );
  }
}

/// A labelled dropdown styled like the text fields.
class DropField<T> extends StatelessWidget {
  final String label;
  final T value;
  final Map<T, String> items;
  final ValueChanged<T> onChanged;
  const DropField(this.label, this.value, this.items, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    final dark = store.themeMode == 'Dark';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: ts(13, w: FontWeight.w500, color: dark ? Colors.white70 : C.text2)),
      const SizedBox(height: 6),
      Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: dark ? const Color(0xFF14301F) : Colors.white, border: Border.all(color: C.border), borderRadius: BorderRadius.circular(14)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: items.containsKey(value) ? value : null,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: C.grey),
            dropdownColor: dark ? const Color(0xFF14301F) : Colors.white,
            style: ts(14, color: dark ? Colors.white : C.text),
            items: [for (final e in items.entries) DropdownMenuItem<T>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ),
    ]);
  }
}

String fmtTime(TimeOfDay t) {
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  return '${h.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
}

TimeOfDay parseTime(String v) {
  final m = RegExp(r'^(\d{1,2}):(\d{2}) ?(AM|PM)$').firstMatch(v.trim());
  if (m == null) return const TimeOfDay(hour: 9, minute: 0);
  var h = int.parse(m[1]!) % 12;
  if (m[3] == 'PM') h += 12;
  return TimeOfDay(hour: h, minute: int.parse(m[2]!));
}

Widget _pickerBox(String label, String text, IconData icon, VoidCallback onTap) {
  final dark = store.themeMode == 'Dark';
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: ts(13, w: FontWeight.w500, color: dark ? Colors.white70 : C.text2)),
    const SizedBox(height: 6),
    InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: dark ? const Color(0xFF14301F) : Colors.white, border: Border.all(color: C.border), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(child: Text(text, overflow: TextOverflow.ellipsis, style: ts(14, color: dark ? Colors.white : C.text))),
          Icon(icon, color: C.icon, size: 20),
        ]),
      ),
    ),
  ]);
}

/// Calendar date picker. Value is an ISO date (yyyy-mm-dd).
class DateField extends StatelessWidget {
  final String label, value;
  final ValueChanged<String> onChanged;
  final DateTime? first;
  const DateField(this.label, this.value, this.onChanged, {super.key, this.first});
  @override
  Widget build(BuildContext context) {
    final cur = DateTime.tryParse(value) ?? DateTime.now();
    return _pickerBox(label, _dateLabel(value), Icons.calendar_month_rounded, () async {
      final lo = first ?? DateTime(2020);
      final d = await showDatePicker(
        context: context,
        initialDate: cur.isBefore(lo) ? lo : cur,
        firstDate: lo,
        lastDate: DateTime(2035, 12, 31),
      );
      if (d != null) onChanged(isoDate(d));
    });
  }
}

/// Digital clock time picker. Value looks like "03:30 PM".
class TimeField extends StatelessWidget {
  final String label, value;
  final ValueChanged<String> onChanged;
  const TimeField(this.label, this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    return _pickerBox(label, value, Icons.access_time_rounded, () async {
      final t = await showTimePicker(
        context: context,
        initialTime: parseTime(value),
        initialEntryMode: TimePickerEntryMode.input,
        builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: false), child: w!),
      );
      if (t != null) onChanged(fmtTime(t));
    });
  }
}

/// Text box with an Add button for a new subtask.
class AddSubRow extends StatefulWidget {
  final ValueChanged<String> onAdd;
  const AddSubRow({super.key, required this.onAdd});
  @override
  State<AddSubRow> createState() => _AddSubRowState();
}

class _AddSubRowState extends State<AddSubRow> {
  final ctl = TextEditingController();
  void _add() {
    final t = ctl.text.trim();
    if (t.isEmpty) return;
    widget.onAdd(t);
    ctl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Expanded(
        child: TextField(
          controller: ctl,
          onSubmitted: (_) => _add(),
          style: ts(13),
          decoration: InputDecoration(
            hintText: 'Add a subtask', hintStyle: ts(13, color: C.off), isDense: true, filled: true, fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 2)),
          ),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.filled(tooltip: 'Add subtask', style: IconButton.styleFrom(backgroundColor: C.primary, minimumSize: const Size(48, 48)), onPressed: _add, icon: const Icon(Icons.add_rounded, color: Colors.white)),
    ]);
  }
}

/// Editable subtask list used on Add/Edit task.
class SubtaskEditor extends StatelessWidget {
  final List<Map<String, dynamic>> subs;
  final VoidCallback onChanged;
  const SubtaskEditor(this.subs, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Subtasks', style: ts(13, w: FontWeight.w500, color: C.text2)),
      gap8,
      for (var i = 0; i < subs.length; i++)
        Card2(
          padding: const EdgeInsets.only(left: 16, right: 4, top: 2, bottom: 2),
          child: Row(children: [
            Expanded(child: Text(subs[i]['t'] as String, style: ts(13, color: _fg()))),
            IconButton(tooltip: 'Remove subtask', icon: const Icon(Icons.close_rounded, size: 18, color: C.grey), onPressed: () { subs.removeAt(i); onChanged(); }),
          ]),
        ),
      if (subs.isNotEmpty) gap8,
      AddSubRow(onAdd: (t) { subs.add({'t': t, 'd': false}); onChanged(); }),
    ]);
  }
}
