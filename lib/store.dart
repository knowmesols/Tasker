import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

String isoDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String todayIso() => isoDate(DateTime.now());
const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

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
  String path;
  Map<String, String> shared; // member name -> 'view' | 'edit'
  List<Map<String, String>> comments;
  FileItem(this.id, this.name, this.type, this.owner, this.projectId, this.size,
      {Map<String, String>? shared, List<Map<String, String>>? comments, this.path = ''})
      : shared = shared ?? {}, comments = comments ?? [];
  Map<String, dynamic> toJson() => {
        'id': id, 'name': name, 'type': type, 'owner': owner, 'projectId': projectId,
        'size': size, 'path': path, 'shared': shared, 'comments': comments,
      };
  factory FileItem.fromJson(Map<String, dynamic> j) => FileItem(
        j['id'], j['name'], j['type'], j['owner'], j['projectId'], j['size'],
        path: j['path'] ?? '',
        shared: Map<String, String>.from(j['shared'] ?? {}),
        comments: (j['comments'] as List? ?? []).map((e) => Map<String, String>.from(e)).toList(),
      );
}

class Member {
  final String name, role, email;
  final int tasks, projects, files;
  const Member(this.name, this.role, this.email, this.tasks, this.projects, this.files);
  Map<String, dynamic> toJson() => {'n': name, 'r': role, 'e': email, 't': tasks, 'p': projects, 'f': files};
  factory Member.fromJson(Map<String, dynamic> j) => Member(j['n'], j['r'], j['e'], j['t'] ?? 0, j['p'] ?? 0, j['f'] ?? 0);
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

const demoMembers = [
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
  List<Member> team = [];
  Map<String, Map<String, String>> accounts = {};
  String current = '';
  bool loggedIn = false;
  bool onboarded = false;
  String themeMode = 'Light';
  String language = 'English';
  int _seq = 100;

  static const _defaultSettings = {'reminders': true, 'summary': true, 'team': false, 'push': true, 'email': false, 'comments': true, 'online': true, 'read': true, 'find': false, 'perm': 'view'};

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    try {
      final raw = _p.getString('tasker_v2');
      if (raw != null) {
        final g = jsonDecode(raw) as Map<String, dynamic>;
        onboarded = g['onboarded'] ?? false;
        themeMode = g['themeMode'] ?? 'Light';
        language = g['language'] ?? 'English';
        current = g['current'] ?? '';
        loggedIn = g['loggedIn'] ?? false;
        accounts = {
          for (final e in (g['accounts'] as Map<String, dynamic>).entries) e.key: Map<String, String>.from(e.value)
        };
      }
    } catch (_) {}
    if (accounts.isEmpty) {
      accounts = {
        'livia.vaccaro@example.com': {'name': 'Livia Vaccaro', 'email': 'livia.vaccaro@example.com', 'role': 'Product Designer', 'password': 'password123'}
      };
      current = '';
      loggedIn = false;
    }
    if (loggedIn && accounts.containsKey(current)) {
      _loadWorkspace(current);
    } else {
      loggedIn = false;
    }
    await _save();
  }

  void _seed() {
    team = List<Member>.from(demoMembers);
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
    final now = DateTime.now();
    for (final t in tasks) {
      final off = int.parse(t.date.substring(8)) - 25;
      t.date = isoDate(DateTime(now.year, now.month, now.day + off));
    }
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
  }

  void _loadWorkspace(String email) {
    user = Map<String, String>.from(accounts[email]!);
    current = email;
    final raw = _p.getString('ws_$email');
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        projects = (j['projects'] as List).map((e) => Project.fromJson(e)).toList();
        tasks = (j['tasks'] as List).map((e) => Task.fromJson(e)).toList();
        files = (j['files'] as List).map((e) => FileItem.fromJson(e)).toList();
        notices = (j['notices'] as List).map((e) => Notice.fromJson(e)).toList();
        chat = (j['chat'] as List).map((e) => Map<String, String>.from(e)).toList();
        activity = (j['activity'] as List).map((e) => Map<String, String>.from(e)).toList();
        team = (j['team'] as List).map((e) => Member.fromJson(e)).toList();
        settings = Map<String, dynamic>.from(j['settings']);
        return;
      } catch (_) {}
    }
    if (email == 'livia.vaccaro@example.com') {
      _seed();
    } else {
      _emptyWorkspace();
    }
    user = Map<String, String>.from(accounts[email]!);
  }

  void _emptyWorkspace() {
    projects = []; tasks = []; files = []; notices = []; chat = []; activity = [];
    settings = Map<String, dynamic>.from(_defaultSettings);
    team = [Member(user['name'] ?? '', user['role'] ?? 'Team member', user['email'] ?? '', 0, 0, 0)];
  }

  /// Returns an error message, or null on success.
  String? register(String name, String email, String password, {String role = 'Team member'}) {
    final k = email.trim().toLowerCase();
    if (accounts.containsKey(k)) return 'That email already has an account. Try logging in instead.';
    accounts[k] = {'name': name.trim(), 'email': email.trim(), 'role': role, 'password': password};
    user = Map<String, String>.from(accounts[k]!);
    current = k;
    _emptyWorkspace();
    loggedIn = true;
    _save();
    notifyListeners();
    return null;
  }

  /// Returns an error message, or null on success.
  String? login(String email, String password) {
    final k = email.trim().toLowerCase();
    final a = accounts[k];
    if (a == null) return 'No account found for that email. Sign up first.';
    if (a['password'] != password) return 'Incorrect password.';
    _enter(k);
    return null;
  }

  void _enter(String k) {
    _loadWorkspace(k);
    loggedIn = true;
    _save();
    notifyListeners();
  }

  /// Sign in (or create the account) for a Google/Microsoft email.
  void socialSignIn(String name, String email) {
    final k = email.trim().toLowerCase();
    accounts.putIfAbsent(k, () => {'name': name.trim(), 'email': email.trim(), 'role': 'Team member', 'password': ''});
    _enter(k);
  }

  void logout() {
    _save();
    loggedIn = false;
    _save();
    notifyListeners();
  }

  void updateProfile(String name, String email, String role) {
    final oldName = user['name'] ?? '';
    final oldKey = current;
    final newKey = email.trim().toLowerCase();
    final pw = accounts[oldKey]?['password'] ?? '';
    if (newKey != oldKey) {
      final raw = _p.getString('ws_$oldKey');
      if (raw != null) _p.setString('ws_$newKey', raw);
      _p.remove('ws_$oldKey');
      accounts.remove(oldKey);
      current = newKey;
    }
    accounts[newKey] = {'name': name, 'email': email.trim(), 'role': role, 'password': pw};
    user = Map<String, String>.from(accounts[newKey]!);
    if (oldName != name) {
      for (final f in files) {
        if (f.owner == oldName) f.owner = name;
      }
    }
    if (team.isNotEmpty) team[0] = Member(name, role, email.trim(), team[0].tasks, team[0].projects, team[0].files);
    _save();
    notifyListeners();
  }

  Future<void> _save() async {
    await _p.setString('tasker_v2', jsonEncode({
      'onboarded': onboarded, 'themeMode': themeMode, 'language': language,
      'current': current, 'loggedIn': loggedIn, 'accounts': accounts,
    }));
    if (accounts.containsKey(current) && user.isNotEmpty) {
      await _p.setString('ws_$current', jsonEncode({
        'projects': projects.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'files': files.map((e) => e.toJson()).toList(),
        'notices': notices.map((e) => e.toJson()).toList(),
        'chat': chat, 'activity': activity,
        'team': team.map((e) => e.toJson()).toList(),
        'settings': settings,
      }));
    }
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
    await _p.clear();
    accounts = {};
    projects = []; tasks = []; files = []; notices = []; chat = []; activity = []; team = []; user = {};
    current = '';
    loggedIn = false;
    onboarded = false;
    await load();
    notifyListeners();
  }
}
