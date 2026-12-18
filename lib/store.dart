import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Project {
  String id, name, group, description, start, end;
  Project(this.id, this.name, this.group, this.description, this.start, this.end);
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'group': group, 'description': description, 'start': start, 'end': end};
  factory Project.fromJson(Map<String, dynamic> j) =>
      Project(j['id'], j['name'], j['group'], j['description'], j['start'], j['end']);
}

class Task {
  String id, projectId, title, date, time, status, description;
  List<Map<String, dynamic>> subs;
  Task(this.id, this.projectId, this.title, this.date, this.time, this.status,
      {this.description = '', List<Map<String, dynamic>>? subs}) : subs = subs ?? [];
  Map<String, dynamic> toJson() => {
        'id': id, 'projectId': projectId, 'title': title, 'date': date, 'time': time,
        'status': status, 'description': description, 'subs': subs,
      };
  factory Task.fromJson(Map<String, dynamic> j) => Task(
        j['id'], j['projectId'], j['title'], j['date'], j['time'], j['status'],
        description: j['description'] ?? '',
        subs: (j['subs'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)).toList(),
      );
}

class FileItem {
  String id, name, type, owner, projectId, size;
  Map<String, String> shared; // member name -> 'view' | 'edit'
  List<Map<String, String>> comments;
  FileItem(this.id, this.name, this.type, this.owner, this.projectId, this.size,
      {Map<String, String>? shared, List<Map<String, String>>? comments})
      : shared = shared ?? {}, comments = comments ?? [];
  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'type': type, 'owner': owner, 'projectId': projectId,
        'size': size, 'shared': shared, 'comments': comments,
      };
  factory FileItem.fromJson(Map<String, dynamic> j) => FileItem(
        j['id'], j['name'], j['type'], j['owner'], j['projectId'], j['size'],
        shared: Map<String, String>.from(j['shared'] ?? {}),
        comments: (j['comments'] as List? ?? []).map((e) => Map<String, String>.from(e)).toList(),
      );
}

class Member {
  final String name, role, email;
  final int tasks, projects, files;
  const Member(this.name, this.role, this.email, this.tasks, this.projects, this.files);
  String get initials => name.split(' ').map((p) => p[0]).take(2).join();
}

class Notice {
  String id, text, sub, route;
  bool read;
  Notice(this.id, this.text, this.sub, this.route, {this.read = false});
  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'sub': sub, 'route': route, 'read': read};
  factory Notice.fromJson(Map<String, dynamic> j) =>
      Notice(j['id'], j['text'], j['sub'], j['route'], read: j['read'] ?? false);
}

const members = [
  Member('Livia Vaccaro', 'Product Designer', 'livia.vaccaro@example.com', 12, 4, 6),
  Member('Sara Khan', 'UX Researcher', 'sara.khan@example.com', 9, 3, 5),
  Member('Omar Siddiqui', 'Frontend Developer', 'omar.siddiqui@example.com', 14, 2, 2),
  Member('Hina Malik', 'Project Manager', 'hina.malik@example.com', 7, 4, 8),
];

class AppStore extends ChangeNotifier {
  late SharedPreferences _p;
  List<Project> projects = [];
  List<Task> tasks = [];
  List<FileItem> files = [];
  List<Notice> notices = [];
  List<Map<String, String>> chat = [];
  List<Map<String, String>> activity = [];
  Map<String, dynamic> settings = {};
  Map<String, String> user = {};
  bool loggedIn = false;
  bool onboarded = false;
  String themeMode = 'Light';
  String language = 'English';
  int _seq = 100;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    final raw = _p.getString('tasker_v1');
    if (raw == null) {
      _seed();
      await _save();
    } else {
      try {
        _read(jsonDecode(raw));
      } catch (_) {
        _seed();
      }
    }
  }

  void _seed() {
    user = {'name': 'Livia Vaccaro', 'email': 'livia.vaccaro@example.com', 'role': 'Product Designer', 'password': 'password123'};
    projects = [
      Project('p1', 'Grocery shopping app design', 'Work',
          'This application is designed for super shops. By using this application they can enlist all their products in one place and can deliver.', '01 May, 2022', '30 June, 2022'),
      Project('p2', 'Uber Eats redesign challenge', 'Personal', 'A redesign challenge for the Uber Eats ordering flow.', '10 May, 2022', '15 July, 2022'),
      Project('p3', 'Office Project', 'Work', 'Internal tooling for the design team.', '01 May, 2022', '31 July, 2022'),
      Project('p4', 'Daily Study', 'Study', 'Daily reading and practice plan.', '01 May, 2022', '31 August, 2022'),
      Project('p5', 'About design sprint', 'Study', 'Learning how to run a design sprint.', '01 May, 2022', '30 May, 2022'),
    ];
    tasks = [
      Task('t1', 'p1', 'Market Research', '2022-05-25', '10:00 AM', 'Done',
          description: 'Interview five shoppers and review three competitor apps.',
          subs: [{'t': 'Interview five shoppers', 'd': true}, {'t': 'Review competitor apps', 'd': true}, {'t': 'Write summary', 'd': true}]),
      Task('t2', 'p1', 'Competitive Analysis', '2022-05-25', '12:00 PM', 'In Progress',
          description: 'Compare features of the top grocery apps.',
          subs: [{'t': 'List competitors', 'd': true}, {'t': 'Compare features', 'd': false}]),
      Task('t3', 'p2', 'Create Low-fidelity Wireframe', '2022-05-25', '07:00 PM', 'To-do', description: 'Sketch the main flow.'),
      Task('t4', 'p5', 'How to pitch a Design Sprint', '2022-05-25', '09:00 PM', 'To-do', description: 'Prepare a short pitch.'),
      Task('t5', 'p1', 'Kickoff Meeting', '2022-05-23', '09:00 AM', 'Done'),
      Task('t6', 'p1', 'User Interviews', '2022-05-24', '02:00 PM', 'Done'),
      Task('t7', 'p1', 'Usability Testing', '2022-05-26', '11:00 AM', 'To-do'),
      Task('t8', 'p1', 'Handoff to Developers', '2022-05-27', '04:00 PM', 'To-do'),
    ];
    files = [
      FileItem('f1', 'Wireframes v2.fig', 'FIG', 'Livia Vaccaro', 'p2', '14 MB',
          shared: {'Sara Khan': 'edit', 'Omar Siddiqui': 'view'},
          comments: [
            {'who': 'Sara Khan', 'when': '1 hr ago', 'text': 'Love the new layout. Can we try a larger Add button?'},
            {'who': 'Omar Siddiqui', 'when': '30 min ago', 'text': 'Agreed, I will check the spacing in code.'},
          ]),
      FileItem('f2', 'Persona Research.pdf', 'PDF', 'Livia Vaccaro', 'p1', '3.2 MB'),
      FileItem('f3', 'Project Plan.docx', 'DOC', 'Livia Vaccaro', 'p1', '640 KB', shared: {'Hina Malik': 'view'}),
      FileItem('f4', 'User Research Summary.pdf', 'PDF', 'Sara Khan', 'p1', '2.1 MB', shared: {'Livia Vaccaro': 'view'}),
      FileItem('f5', 'Brand Guidelines.pdf', 'PDF', 'Hina Malik', 'p3', '5.4 MB', shared: {'Livia Vaccaro': 'edit'}),
    ];
    notices = [
      Notice('n1', 'Competitive Analysis is due at 12:00 PM', 'Grocery shopping app design · 20 min ago', 'today'),
      Notice('n2', 'Market Research was marked as done', 'Grocery shopping app design · 1 hr ago', 'project'),
      Notice('n3', 'Sara Khan added you to Uber Eats redesign challenge', 'Personal Project · 3 hr ago', 'team'),
      Notice('n4', 'Sara Khan shared User Research Summary.pdf with you', 'Documents · 2 hr ago', 'files'),
      Notice('n5', 'Your Daily Study group reached 87%', 'Yesterday', 'home', read: true),
    ];
    chat = [
      {'who': 'Sara Khan', 'text': 'Uploaded the research summary to Documents.', 'time': '9:41 AM'},
      {'who': 'You', 'text': 'Thanks! Reading it now.', 'time': '9:43 AM'},
      {'who': 'Omar Siddiqui', 'text': 'Can we review wireframes at 2?', 'time': '9:50 AM'},
    ];
    activity = [
      {'who': 'Sara Khan', 'what': 'shared User Research Summary.pdf', 'when': '1 hr ago'},
      {'who': 'Omar Siddiqui', 'what': 'commented on Wireframes v2.fig', 'when': '2 hr ago'},
      {'who': 'Livia Vaccaro', 'what': 'marked Market Research as Done', 'when': 'Yesterday'},
      {'who': 'Hina Malik', 'what': 'changed the end date to 30 June', 'when': 'Yesterday'},
      {'who': 'Hina Malik', 'what': 'created this project', 'when': '1 May'},
    ];
    settings = {'reminders': true, 'summary': true, 'team': false, 'push': true, 'email': false, 'comments': true, 'online': true, 'read': true, 'find': false, 'perm': 'view'};
    loggedIn = false;
    onboarded = false;
    themeMode = 'Light';
    language = 'English';
  }

  void _read(Map<String, dynamic> j) {
    user = Map<String, String>.from(j['user']);
    projects = (j['projects'] as List).map((e) => Project.fromJson(e)).toList();
    tasks = (j['tasks'] as List).map((e) => Task.fromJson(e)).toList();
    files = (j['files'] as List).map((e) => FileItem.fromJson(e)).toList();
    notices = (j['notices'] as List).map((e) => Notice.fromJson(e)).toList();
    chat = (j['chat'] as List).map((e) => Map<String, String>.from(e)).toList();
    activity = (j['activity'] as List).map((e) => Map<String, String>.from(e)).toList();
    settings = Map<String, dynamic>.from(j['settings']);
    loggedIn = j['loggedIn'] ?? false;
    onboarded = j['onboarded'] ?? false;
    themeMode = j['themeMode'] ?? 'Light';
    language = j['language'] ?? 'English';
  }

  Future<void> _save() async {
    await _p.setString(
        'tasker_v1',
        jsonEncode({
          'user': user,
          'projects': projects.map((e) => e.toJson()).toList(),
          'tasks': tasks.map((e) => e.toJson()).toList(),
          'files': files.map((e) => e.toJson()).toList(),
          'notices': notices.map((e) => e.toJson()).toList(),
          'chat': chat,
          'activity': activity,
          'settings': settings,
          'loggedIn': loggedIn,
          'onboarded': onboarded,
          'themeMode': themeMode,
          'language': language,
        }));
  }

  /// Apply a change, persist it and rebuild listeners.
  void update(void Function() change) {
    change();
    _save();
    notifyListeners();
  }

  String newId(String prefix) => '$prefix${_seq++}${DateTime.now().millisecondsSinceEpoch % 100000}';
  Project? projectById(String id) {
    for (final p in projects) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Percent of tasks done in a project (0-100).
  int progress(String projectId) {
    final t = tasks.where((e) => e.projectId == projectId).toList();
    if (t.isEmpty) return 0;
    return (t.where((e) => e.status == 'Done').length * 100 / t.length).round();
  }

  bool setting(String key) => settings[key] == true;
  Future<void> resetAll() async {
    _seed();
    await _save();
    notifyListeners();
  }
}
