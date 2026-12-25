import 'package:flutter/material.dart' hide Text;
import '../i18n.dart';
import '../theme.dart';
import '../main.dart';

/// Pastel gradient background used by every screen.
class Bg extends StatelessWidget {
  final Widget child;
  const Bg({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final dark = store.themeMode == 'Dark';
    if (dark) return Container(color: const Color(0xFF0B1A10), child: child);
    return Container(
      decoration: const BoxDecoration(color: Colors.white),
      child: Stack(children: [
        Positioned(left: -140, top: 0, child: _blob(const Color(0x80AFF5D7), 300)),
        Positioned(left: -150, top: 420, child: _blob(const Color(0x80AFE1FA), 320)),
        Positioned(right: -150, bottom: -60, child: _blob(const Color(0x80FFF3AA), 320)),
        child,
      ]),
    );
  }

  Widget _blob(Color c, double s) => Container(
        width: s, height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withOpacity(0)])),
      );
}

/// Standard screen: back arrow, centered title, optional trailing, scrolling body.
class Screen extends StatelessWidget {
  final String? title;
  final Widget body;
  final Widget? trailing;
  final Widget? bottom;
  final bool back;
  final bool scroll;
  final EdgeInsets padding;
  final Widget? nav;
  const Screen({
    super.key, this.title, required this.body, this.trailing, this.bottom,
    this.back = true, this.scroll = true, this.nav,
    this.padding = const EdgeInsets.fromLTRB(22, 8, 22, 24),
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Bg(
        child: SafeArea(
          child: Column(children: [
            if (title != null || back)
              SizedBox(
                height: 52,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(children: [
                    SizedBox(
                      width: 48,
                      child: back
                          ? IconButton(
                              tooltip: 'Back',
                              icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: _fg()),
                              onPressed: () => Navigator.of(context).maybePop())
                          : null,
                    ),
                    Expanded(child: Center(child: Text(title ?? '', style: ts(18, w: FontWeight.w600, color: _fg())))),
                    SizedBox(width: 48, child: trailing),
                  ]),
                ),
              ),
            Expanded(
              child: scroll ? SingleChildScrollView(padding: padding, child: body) : Padding(padding: padding, child: body),
            ),
            if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(22, 6, 22, 14), child: bottom),
            if (nav != null) nav!,
          ]),
        ),
      ),
    );
  }

  Color _fg() => store.themeMode == 'Dark' ? Colors.white : C.text;
}

class Card2 extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  const Card2({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  @override
  Widget build(BuildContext context) {
    final dark = store.themeMode == 'Dark';
    return Container(
      decoration: BoxDecoration(
        color: color ?? (dark ? const Color(0xFF14301F) : Colors.white),
        borderRadius: BorderRadius.circular(16),
        boxShadow: softShadow(),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class PrimaryBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool secondary;
  final bool danger;
  const PrimaryBtn(this.label, {super.key, this.onTap, this.secondary = false, this.danger = false});
  @override
  Widget build(BuildContext context) {
    final bg = danger ? C.errBg : secondary ? C.light : C.primary;
    final fg = danger ? C.errFg : secondary ? C.dark : Colors.white;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: (secondary || danger) ? null : [const BoxShadow(color: Color(0x8C16A34A), blurRadius: 24, offset: Offset(0, 14), spreadRadius: -10)],
      ),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Center(child: Text(label, style: ts(15, w: FontWeight.w600, color: fg))),
        ),
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String text;
  const ErrorBanner(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: C.errBg, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: ts(12, w: FontWeight.w500, color: C.errFg, h: 1.4)),
      );
}

class OkBanner extends StatelessWidget {
  final String text;
  const OkBanner(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: C.okBg, borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: ts(12, w: FontWeight.w500, color: C.okFg, h: 1.4)),
      );
}

class Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool password;
  final TextInputType? keyboard;
  final int lines;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final Widget? suffix;
  const Field(this.label, this.controller, {super.key, this.hint, this.password = false, this.keyboard, this.lines = 1, this.onChanged, this.readOnly = false, this.suffix});
  @override
  Widget build(BuildContext context) {
    return PwField(label, controller, hint: hint, password: password, keyboard: keyboard, lines: lines, onChanged: onChanged, readOnly: readOnly, suffix: suffix);
  }
}

class PwField extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool password;
  final TextInputType? keyboard;
  final int lines;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final Widget? suffix;
  const PwField(this.label, this.controller, {super.key, this.hint, this.password = false, this.keyboard, this.lines = 1, this.onChanged, this.readOnly = false, this.suffix});
  @override
  State<PwField> createState() => _PwFieldState();
}

class _PwFieldState extends State<PwField> {
  bool hide = true;
  @override
  Widget build(BuildContext context) {
    final dark = store.themeMode == 'Dark';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.label, style: ts(13, w: FontWeight.w500, color: dark ? Colors.white70 : C.text2)),
      const SizedBox(height: 6),
      TextField(
        controller: widget.controller,
        obscureText: widget.password && hide,
        keyboardType: widget.keyboard,
        minLines: widget.lines,
        maxLines: widget.password ? 1 : widget.lines,
        onChanged: widget.onChanged,
        readOnly: widget.readOnly,
        style: ts(14, color: widget.readOnly ? C.grey : (dark ? Colors.white : C.text)),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: ts(14, color: C.off),
          filled: true,
          fillColor: widget.readOnly ? (dark ? const Color(0xFF102618) : const Color(0xFFF1F7F3)) : (dark ? const Color(0xFF14301F) : Colors.white),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.primary, width: 2)),
          suffixIcon: widget.password
              ? IconButton(
                  tooltip: 'Show or hide password',
                  icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: C.grey),
                  onPressed: () => setState(() => hide = !hide))
              : widget.suffix,
        ),
      ),
    ]);
  }
}

class Chips extends StatelessWidget {
  final List<String> options;
  final String value;
  final ValueChanged<String> onPick;
  final Map<String, String>? labels;
  const Chips(this.options, this.value, this.onPick, {super.key, this.labels});
  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final o in options)
        GestureDetector(
          onTap: () => onPick(o),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: o == value ? C.primary : C.light, borderRadius: BorderRadius.circular(12)),
            child: Text(labels?[o] ?? o, style: ts(12, w: FontWeight.w500, color: o == value ? Colors.white : C.dark)),
          ),
        ),
    ]);
  }
}

class Badge2 extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Badge2(this.text, this.bg, this.fg, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: ts(10, w: FontWeight.w500, color: fg)),
      );
}

Widget statusBadge(String s) {
  switch (s) {
    case 'Done':
      return const Badge2('Done', C.okBg, C.okFg);
    case 'In Progress':
      return const Badge2('In Progress', C.errBg, C.errFg);
    default:
      return const Badge2('To-do', C.blueBg, C.blueFg);
  }
}

class SwitchRow extends StatelessWidget {
  final String label, hint;
  final bool value;
  final ValueChanged<bool> onChanged;
  const SwitchRow(this.label, this.hint, this.value, this.onChanged, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: ts(14, w: FontWeight.w500, color: _c())),
            const SizedBox(height: 2),
            Text(hint, style: ts(11, color: C.grey)),
          ])),
          Switch(value: value, onChanged: onChanged, activeColor: Colors.white, activeTrackColor: C.primary),
        ]),
      );
  Color _c() => store.themeMode == 'Dark' ? Colors.white : C.text;
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 10),
        child: Row(children: [
          Text(text, style: ts(17, w: FontWeight.w600, color: store.themeMode == 'Dark' ? Colors.white : C.text)),
          const Spacer(),
          if (trailing != null) trailing!,
        ]),
      );
}

class SmallLink extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const SmallLink(this.text, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: C.light, borderRadius: BorderRadius.circular(9)),
          child: Text(text, style: ts(12, w: FontWeight.w500, color: C.dark)),
        ),
      );
}

const gap8 = SizedBox(height: 8);
const gap12 = SizedBox(height: 12);
const gap16 = SizedBox(height: 16);
const gap20 = SizedBox(height: 20);

void go(BuildContext c, String route, {Object? args}) => Navigator.of(c).pushNamed(route, arguments: args);
void goReplace(BuildContext c, String route) => Navigator.of(c).pushNamedAndRemoveUntil(route, (r) => false);

/// Bottom navigation bar with centered add button.
class AppNav extends StatelessWidget {
  final int index; // 0 home, 1 today, 2 files, 3 team
  const AppNav(this.index, {super.key});
  @override
  Widget build(BuildContext context) {
    Widget item(IconData i, int n, String route, String tip) => Expanded(
          child: IconButton(
            tooltip: tip,
            icon: Icon(i, size: 26, color: n == index ? C.dark : C.inactive),
            onPressed: () {
              if (n != index) Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => r.settings.name == '/home' || r.isFirst);
            },
          ),
        );
    return Container(
      height: 72,
      decoration: const BoxDecoration(color: C.light, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      child: Row(children: [
        item(Icons.home_rounded, 0, '/home', 'Home'),
        item(Icons.calendar_month_rounded, 1, '/today', 'Today'),
        Expanded(
          child: Center(
            child: GestureDetector(
              onTap: () => go(context, '/add-project'),
              child: Container(
                width: 48, height: 48,
                decoration: BoxDecoration(color: C.primary, shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0xA616A34A), blurRadius: 20, offset: Offset(0, 10), spreadRadius: -6)]),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 26),
              ),
            ),
          ),
        ),
        item(Icons.description_rounded, 2, '/files', 'Documents'),
        item(Icons.groups_rounded, 3, '/team', 'Team'),
      ]),
    );
  }
}

Future<bool> confirmDialog(BuildContext c, String title, String body, String action) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: ts(17, w: FontWeight.w600)),
      content: Text(body, style: ts(13, color: C.text2, h: 1.5)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('Cancel', style: ts(14, w: FontWeight.w600, color: C.dark))),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(action, style: ts(14, w: FontWeight.w600, color: C.errFg))),
      ],
    ),
  );
  return r ?? false;
}

void toast(BuildContext c, String msg) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(
    content: Text(msg, style: ts(13, color: Colors.white)),
    backgroundColor: C.dark,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  ));
}

/// Default user avatar: a person icon on a soft green circle.
class UserAvatar extends StatelessWidget {
  final double radius;
  const UserAvatar({super.key, this.radius = 24});
  @override
  Widget build(BuildContext context) => CircleAvatar(radius: radius, backgroundColor: C.light, child: Icon(Icons.person_rounded, size: radius * 1.2, color: C.primary));
}
