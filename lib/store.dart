import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'i18n.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:http/http.dart' as http;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

String isoDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
String todayIso() => isoDate(DateTime.now());
const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const weekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class Project {
  String id, name, group, description, start, end, logo;
  Project(this.id, this.name, this.group, this.description, this.start, this.end, {this.logo = ''});
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'group': group, 'description': description, 'start': start, 'end': end, 'logo': logo};
  factory Project.fromJson(Map<String, dynamic> j) =>
      Project(j['id'], j['name'], j['group'], j['description'], j['start'], j['end'], logo: j['logo'] ?? '');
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
  final String name, role, email, uid;
  final int tasks, projects, files;
  const Member(this.name, this.role, this.email, this.tasks, this.projects, this.files, {this.uid = ''});
  Map<String, dynamic> toJson() => {'n': name, 'r': role, 'e': email, 't': tasks, 'p': projects, 'f': files, 'u': uid};
  factory Member.fromJson(Map<String, dynamic> j) => Member(j['n'], j['r'], j['e'], j['t'] ?? 0, j['p'] ?? 0, j['f'] ?? 0, uid: j['u'] ?? '');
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

class AppStore extends ChangeNotifier {
  late SharedPreferences _p;
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  List<Project> projects = [];
  List<Task> tasks = [];
  List<FileItem> files = [];
  List<FileItem> inbox = []; // files other people shared with me
  List<Notice> notices = [];
  List<Map<String, String>> chat = [];
  List<Map<String, String>> activity = [];
  Map<String, dynamic> settings = {};
  Map<String, String> user = {};
  List<Member> team = [];
  String uid = '';
  bool loggedIn = false;
  bool onboarded = false;
  String themeMode = 'Light';
  String language = 'English';
  int _seq = 100;
  Timer? _debounce;
  StreamSubscription? _inboxSub;
  final List<StreamSubscription> _presSubs = [];
  Set<String> _presUids = {};
  Map<String, Map<String, dynamic>> presence = {};

  static const _defaultSettings = {'reminders': true, 'summary': true, 'team': false, 'push': true, 'email': false, 'comments': true, 'online': true, 'read': true, 'discEmail': true, 'discPhone': true, 'perm': 'view'};

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    onboarded = _p.getBool('onboarded') ?? false;
    themeMode = _p.getString('themeMode') ?? 'Light';
    language = _p.getString('language') ?? 'English';
    langN.value = language;
    final u = _auth.currentUser;
    if (u != null) {
      await _enter(u);
    }
  }

  Future<void> _enter(User u) async {
    uid = u.uid;
    user = {'name': u.displayName ?? (u.email ?? '').split('@').first, 'email': u.email ?? '', 'role': 'Team member'};
    _loadLocal();
    // pull the cloud copy (works from cache when offline)
    try {
      final prof = await _db.collection('users').doc(uid).get().timeout(const Duration(seconds: 8));
      if (prof.exists) {
        user = {'name': prof['name'] ?? user['name']!, 'email': prof['email'] ?? user['email']!, 'role': prof['role'] ?? 'Team member', 'phone': (prof.data()?['phone'] ?? '').toString()};
      } else {
        await _db.collection('users').doc(uid).set({'name': user['name'], 'email': user['email'], 'emailLower': (user['email'] ?? '').toLowerCase(), 'role': user['role']});
      }
      final ws = await _db.collection('workspaces').doc(uid).get().timeout(const Duration(seconds: 8));
      if (ws.exists && ws.data()!['json'] != null) {
        _readWorkspace(jsonDecode(ws.data()!['json'] as String));
      }
    } catch (_) {}
    if (team.isEmpty) team = [Member(user['name']!, user['role']!, user['email']!, 0, 0, 0, uid: uid)];
    loggedIn = true;
    _listenInbox();
    _listenPresence();
    setPresence(true);
    await _save(cloud: false);
    notifyListeners();
  }

  void _loadLocal() {
    projects = []; tasks = []; files = []; notices = []; chat = []; activity = []; team = [];
    settings = Map<String, dynamic>.from(_defaultSettings);
    final raw = _p.getString('ws_$uid');
    if (raw != null) {
      try { _readWorkspace(jsonDecode(raw)); } catch (_) {}
    }
  }

  void _readWorkspace(Map<String, dynamic> j) {
    projects = (j['projects'] as List).map((e) => Project.fromJson(Map<String, dynamic>.from(e))).toList();
    tasks = (j['tasks'] as List).map((e) => Task.fromJson(Map<String, dynamic>.from(e))).toList();
    files = (j['files'] as List).map((e) => FileItem.fromJson(Map<String, dynamic>.from(e))).toList();
    notices = (j['notices'] as List).map((e) => Notice.fromJson(Map<String, dynamic>.from(e))).toList();
    chat = (j['chat'] as List).map((e) => Map<String, String>.from(e)).toList();
    activity = (j['activity'] as List).map((e) => Map<String, String>.from(e)).toList();
    team = (j['team'] as List).map((e) => Member.fromJson(Map<String, dynamic>.from(e))).toList();
    settings = {..._defaultSettings, ...Map<String, dynamic>.from(j['settings'])};
  }

  String _workspaceJson() => jsonEncode({
        'projects': projects.map((e) => e.toJson()).toList(),
        'tasks': tasks.map((e) => e.toJson()).toList(),
        'files': files.map((e) => e.toJson()).toList(),
        'notices': notices.map((e) => e.toJson()).toList(),
        'chat': chat, 'activity': activity,
        'team': team.map((e) => e.toJson()).toList(),
        'settings': settings,
      });

  Future<void> _save({bool cloud = true}) async {
    await _p.setBool('onboarded', onboarded);
    await _p.setString('themeMode', themeMode);
    await _p.setString('language', language);
    if (uid.isEmpty) return;
    final j = _workspaceJson();
    await _p.setString('ws_$uid', j);
    if (cloud) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(seconds: 1), () {
        _db.collection('workspaces').doc(uid).set({'json': j, 'updated': FieldValue.serverTimestamp()}).catchError((_) {});
      });
    }
  }

  void _listenInbox() {
    _inboxSub?.cancel();
    _inboxSub = _db.collection('inbox').doc(uid).collection('files').snapshots().listen((snap) {
      inbox = snap.docs.map((d) {
        final m = d.data();
        return FileItem(d.id, m['name'] ?? '', m['type'] ?? 'FILE', m['ownerName'] ?? 'Someone', m['projectId'] ?? '', m['size'] ?? '',
            shared: {user['name'] ?? 'me': m['perm'] ?? 'view'});
      }).toList();
      var changed = false;
      for (final f in inbox) {
        final id = 'in_${f.id}';
        if (!notices.any((n) => n.id == id)) {
          notices.insert(0, Notice(id, '${f.owner} shared ${f.name} with you', 'Documents · just now', 'files'));
          changed = true;
        }
      }
      if (changed) _save();
      notifyListeners();
    }, onError: (_) {});
  }

  static String friendly(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email': return 'Enter a valid email address.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential': return 'Email or password is incorrect.';
        case 'email-already-in-use': return 'That email already has an account. Try logging in instead.';
        case 'weak-password': return 'Password is too weak. Use at least 8 characters.';
        case 'network-request-failed': return 'No internet connection. Check your network and try again.';
        case 'too-many-requests': return 'Too many attempts. Try again in a few minutes.';
        case 'user-disabled': return 'This account has been disabled.';
        case 'operation-not-allowed': return 'This sign-in method is not enabled yet.';
      }
      return e.message ?? 'Authentication failed (${e.code}).';
    }
    return e.toString();
  }

  /// Returns an error message, or null on success.
  Future<String?> register(String name, String email, String password) async {
    try {
      final c = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await c.user!.updateDisplayName(name.trim());
      uid = c.user!.uid;
      user = {'name': name.trim(), 'email': email.trim(), 'role': 'Team member'};
      await _db.collection('users').doc(uid).set({'name': user['name'], 'email': user['email'], 'emailLower': email.trim().toLowerCase(), 'role': 'Team member'});
      _loadLocal();
      team = [Member(user['name']!, 'Team member', user['email']!, 0, 0, 0, uid: uid)];
      loggedIn = true;
      _listenInbox();
      _listenPresence();
      setPresence(true);
      await _save();
      notifyListeners();
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      final c = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      await _enter(c.user!);
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<String?> googleSignIn() async {
    try {
      final g = GoogleSignIn();
      await g.signOut();
      final acc = await g.signIn();
      if (acc == null) return 'cancelled';
      final a = await acc.authentication;
      final cred = GoogleAuthProvider.credential(accessToken: a.accessToken, idToken: a.idToken);
      final c = await _auth.signInWithCredential(cred);
      await _enter(c.user!);
      return null;
    } catch (e) {
      return 'Google sign-in failed: ${friendly(e)}';
    }
  }

  Future<String?> facebookSignIn() async {
    try {
      final r = await FacebookAuth.instance.login(permissions: ['public_profile', 'email', 'user_friends']);
      if (r.status == LoginStatus.cancelled) return 'cancelled';
      if (r.status != LoginStatus.success || r.accessToken == null) return 'Facebook sign-in failed: ${r.message ?? r.status.name}';
      final cred = FacebookAuthProvider.credential(r.accessToken!.tokenString);
      final c = await _auth.signInWithCredential(cred);
      await _enter(c.user!);
      await _saveFbId();
      return null;
    } catch (e) {
      return 'Facebook sign-in failed: ${friendly(e)}';
    }
  }

  Future<void> _saveFbId() async {
    try {
      final d = await FacebookAuth.instance.getUserData(fields: 'id,name');
      final id = d['id']?.toString();
      if (id != null && uid.isNotEmpty) {
        await _db.collection('users').doc(uid).set({'fbId': id}, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  /// Facebook friends who also use Tasker (Facebook only reveals those). Returns (members, error).
  Future<(List<Member>, String?)> facebookFriendsOnTasker() async {
    try {
      var tok = await FacebookAuth.instance.accessToken;
      if (tok == null) {
        final r = await FacebookAuth.instance.login(permissions: ['public_profile', 'user_friends']);
        if (r.status == LoginStatus.cancelled) return (<Member>[], 'Facebook permission was not granted.');
        if (r.status != LoginStatus.success) return (<Member>[], 'Facebook login failed: ${r.message ?? r.status.name}');
        tok = r.accessToken;
        await _saveFbId();
      }
      final res = await http.get(Uri.parse('https://graph.facebook.com/v19.0/me/friends?limit=200&access_token=${tok!.tokenString}'));
      if (res.statusCode != 200) return (<Member>[], 'Facebook did not return your friends list (${res.statusCode}).');
      final ids = [for (final f in (jsonDecode(res.body)['data'] as List)) f['id'].toString()];
      final out = <Member>[];
      for (var i = 0; i < ids.length; i += 30) {
        final q = await _db.collection('users').where('fbId', whereIn: ids.sublist(i, i + 30 > ids.length ? ids.length : i + 30)).get();
        for (final d in q.docs) {
          out.add(Member(d['name'] ?? '', d['role'] ?? 'Team member', d['email'] ?? '', 0, 0, 0, uid: d.id));
        }
      }
      return (out, null);
    } catch (e) {
      return (<Member>[], 'Could not load Facebook friends: ${friendly(e)}');
    }
  }

  Future<String?> sendReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } catch (e) {
      return friendly(e);
    }
  }

  Future<void> logout() async {
    await _save();
    try { await setPresence(false); } catch (_) {}
    for (final x in _presSubs) { x.cancel(); }
    _presSubs.clear();
    _presUids = {};
    presence = {};
    _inboxSub?.cancel();
    try { await GoogleSignIn().signOut(); } catch (_) {}
    await _auth.signOut();
    loggedIn = false;
    uid = '';
    user = {};
    projects = []; tasks = []; files = []; inbox = []; notices = []; chat = []; activity = []; team = [];
    notifyListeners();
  }

  Future<void> updateProfile(String name, String role, String phone) async {
    final oldName = user['name'] ?? '';
    user = {'name': name, 'email': user['email'] ?? '', 'role': role, 'phone': phone};
    for (final f in files) {
      if (f.owner == oldName) f.owner = name;
    }
    if (team.isNotEmpty) team[0] = Member(name, role, user['email']!, team[0].tasks, team[0].projects, team[0].files, uid: uid);
    try {
      await _auth.currentUser?.updateDisplayName(name);
      await _db.collection('users').doc(uid).set({'name': name, 'role': role, 'phone': phone, 'phoneNorm': normPhone(phone)}, SetOptions(merge: true));
    } catch (_) {}
    await _save();
    notifyListeners();
  }

  static String normPhone(String p) => p.replaceAll(RegExp(r'[^0-9]'), '');

  Member? _memberFrom(QueryDocumentSnapshot<Map<String, dynamic>> d, String fallbackEmail) =>
      Member(d['name'] ?? '', d['role'] ?? 'Team member', d['email'] ?? fallbackEmail, 0, 0, 0, uid: d.id);

  /// Find a registered Tasker user by email. Respects both sides' privacy switches.
  Future<Member?> findUser(String email) async {
    final q = await _db.collection('users').where('emailLower', isEqualTo: email.trim().toLowerCase()).limit(1).get();
    if (q.docs.isEmpty) return null;
    final d = q.docs.first;
    if (d.data()['discoverEmail'] == false) return null;
    return _memberFrom(d, email);
  }

  /// Find a registered Tasker user by phone number (digits with country code).
  Future<Member?> findByPhone(String phone) async {
    final n = normPhone(phone);
    final q = await _db.collection('users').where('phoneNorm', isEqualTo: n).limit(1).get();
    if (q.docs.isEmpty) return null;
    final d = q.docs.first;
    if (d.data()['discoverPhone'] == false) return null;
    return _memberFrom(d, '');
  }

  // ---------- presence ----------
  Future<void> setPresence(bool active) async {
    if (uid.isEmpty) return;
    final show = setting('online');
    try {
      await _db.collection('users').doc(uid).set({
        'showOnline': show,
        'online': show && active,
        'lastSeen': show ? FieldValue.serverTimestamp() : null,
        'discoverEmail': setting('discEmail'),
        'discoverPhone': setting('discPhone'),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  void _listenPresence() {
    final ids = {for (final m in team) if (m.uid.isNotEmpty && m.uid != uid) m.uid};
    if (ids.length == _presUids.length && ids.containsAll(_presUids)) return;
    for (final x in _presSubs) { x.cancel(); }
    _presSubs.clear();
    _presUids = ids;
    final list = ids.toList();
    for (var i = 0; i < list.length; i += 30) {
      final chunk = list.sublist(i, i + 30 > list.length ? list.length : i + 30);
      _presSubs.add(_db.collection('users').where(FieldPath.documentId, whereIn: chunk).snapshots().listen((snap) {
        for (final d in snap.docs) {
          presence[d.id] = d.data();
        }
        notifyListeners();
      }, onError: (_) {}));
    }
  }

  /// null = hidden (either side switched it off); true = online now.
  bool? isOnline(String peerUid) {
    if (!setting('online')) return null;
    final p = presence[peerUid];
    if (p == null || p['showOnline'] != true) return null;
    return p['online'] == true;
  }

  DateTime? lastSeen(String peerUid) {
    if (!setting('online')) return null;
    final p = presence[peerUid];
    if (p == null || p['showOnline'] != true) return null;
    final t = p['lastSeen'];
    return t is Timestamp ? t.toDate() : null;
  }

  // ---------- 1:1 chat ----------
  String chatId(String peer) => ([uid, peer]..sort()).join('_');

  Future<void> openChat(String peer) =>
      _db.collection('chats').doc(chatId(peer)).set({'members': [uid, peer]}, SetOptions(merge: true));

  Stream<QuerySnapshot<Map<String, dynamic>>> chatStream(String peer) =>
      _db.collection('chats').doc(chatId(peer)).collection('messages').orderBy('ts').snapshots();

  Future<void> sendMessage(String peer, String text) =>
      _db.collection('chats').doc(chatId(peer)).collection('messages').add({'from': uid, 'text': text, 'ts': FieldValue.serverTimestamp(), 'readAt': null});

  /// Marks the peer's messages as read, but only if my read receipts are on.
  Future<void> markRead(String peer, List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    if (!setting('read')) return;
    for (final d in docs) {
      final m = d.data();
      if (m['from'] == peer && m['readAt'] == null) {
        try { await d.reference.update({'readAt': FieldValue.serverTimestamp()}); } catch (_) {}
      }
    }
  }

  /// Publish a file's metadata to a teammate's inbox.
  Future<void> shareToInbox(FileItem f, Member to, String perm) async {
    await _db.collection('inbox').doc(to.uid).collection('files').doc(f.id).set({
      'name': f.name, 'type': f.type, 'size': f.size, 'perm': perm,
      'ownerName': user['name'], 'ownerUid': uid, 'sharedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Deletes my file and revokes access for everyone it was shared with.
  Future<void> deleteFile(FileItem f) async {
    for (final m in team) {
      if (m.uid.isNotEmpty && m.uid != uid) {
        try { await unshareFromInbox(f, m.uid); } catch (_) {}
      }
    }
    update(() => files.removeWhere((e) => e.id == f.id));
  }

  Future<void> unshareFromInbox(FileItem f, String toUid) async {
    await _db.collection('inbox').doc(toUid).collection('files').doc(f.id).delete();
  }

  FileItem? fileById(String id) {
    for (final f in [...files, ...inbox]) {
      if (f.id == id) return f;
    }
    return null;
  }

  /// Apply a change, persist it and rebuild listeners.
  void update(void Function() change) {
    change();
    langN.value = language;
    _listenPresence();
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

  /// Delete this device's local copy of the app data (cloud copy stays).
  Future<void> resetAll() async {
    final keep = uid;
    projects = []; tasks = []; files = []; notices = []; chat = []; activity = [];
    team = [Member(user['name'] ?? '', user['role'] ?? 'Team member', user['email'] ?? '', 0, 0, 0, uid: keep)];
    await _save();
    notifyListeners();
  }
}
