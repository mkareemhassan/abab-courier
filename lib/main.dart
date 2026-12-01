import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'admin.dart';
import 'push.dart';
// -------- ثيم ع الباب: نفس ستايل السايت --------
import 'package:google_fonts/google_fonts.dart';

const kOrange = Color(0xFFFF6B1A);
const kOrange2 = Color(0xFFFF8A3D);
const kNavy = Color(0xFF0B1F3A);
const kBg = Color(0xFFFFF7EE);
const kMuted = Color(0xFF7A6F60);
const kBorder = Color(0xFFEADFCE);
const kInputBg = Color(0xFFFFFDF9);

ThemeData ababTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
        seedColor: kOrange, primary: kOrange, secondary: kNavy, surface: Colors.white),
  );
  final r14 = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: kBorder, width: 2));
  return base.copyWith(
    scaffoldBackgroundColor: kBg,
    textTheme: GoogleFonts.cairoTextTheme(base.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: kNavy,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: GoogleFonts.cairo(
          color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 3,
      shadowColor: kNavy.withOpacity(.12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.only(top: 8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kInputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: r14,
      enabledBorder: r14,
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kOrange, width: 2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kOrange,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kOrange,
        side: const BorderSide(color: kOrange, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.cairo(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
          foregroundColor: kMuted,
          textStyle: GoogleFonts.cairo(fontWeight: FontWeight.w600)),
    ),
    snackBarTheme:
        const SnackBarThemeData(backgroundColor: kNavy, behavior: SnackBarBehavior.floating),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: kOrange),
  );
}


void main() => runApp(const CourierApp());

class CourierApp extends StatelessWidget {
  const CourierApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ع الباب - مندوب',
        debugShowCheckedModeBanner: false,
        theme: ababTheme(),
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const Root(),
      );
}

void snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

// ---------------- الجذر: بيقرر لوجين ولا الرئيسية ----------------
class Root extends StatefulWidget {
  const Root({super.key});
  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> {
  bool ready = false;
  String? name;
  String? role;
  List<String> statuses = [];
  List<String> markaz = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      Api.token = p.getString('token');
      name = p.getString('name');
      role = p.getString('role');
      try {
        statuses = (jsonDecode(p.getString('statuses') ?? '[]') as List).map((e) => e.toString()).toList();
        markaz = (jsonDecode(p.getString('markaz') ?? '[]') as List).map((e) => e.toString()).toList();
      } catch (_) {}
      setState(() => ready = true);
      unawaited(Push.init());
    });
  }

  Future<void> loggedIn(String token, String n, String r, List<String> st, List<String> mk) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('token', token);
    await p.setString('name', n);
    await p.setString('role', r);
    await p.setString('statuses', jsonEncode(st));
    await p.setString('markaz', jsonEncode(mk));
    Api.token = token;
    unawaited(Push.init());
    setState(() {
      name = n;
      role = r;
      statuses = st;
      markaz = mk;
    });
  }

  Future<void> logout() async {
    unawaited(Push.unregister());
    if (Api.token != null) Api.post({'action': 'logout'});
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('name');
    await p.remove('role');
    await p.remove('statuses');
    await p.remove('markaz');
    Api.token = null;
    setState(() {
      name = null;
      role = null;
      statuses = [];
      markaz = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (Api.token == null) return LoginScreen(onLoggedIn: loggedIn);
    if (role == 'admin') return AdminHome(statuses: statuses, markaz: markaz, onLogout: logout);
    return HomeScreen(name: name ?? 'مندوب', onLogout: logout);
  }
}

// ---------------- تسجيل الدخول ----------------
class LoginScreen extends StatefulWidget {
  final Future<void> Function(String token, String name, String role, List<String> statuses, List<String> markaz) onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final u = TextEditingController();
  final p = TextEditingController();
  bool busy = false;
  String err = '';

  Future<void> submit() async {
    setState(() {
      busy = true;
      err = '';
    });
    Api.token = null;
    final r = await Api.post({'action': 'login', 'user': u.text.trim(), 'pass': p.text});
    if (!mounted) return;
    if (r['ok'] == true) {
      final role = r['role']?.toString() ?? '';
      if (role != 'courier' && role != 'admin') {
        Api.token = r['token']?.toString();
        Api.post({'action': 'logout'});
        Api.token = null;
        setState(() {
          busy = false;
          err = 'الحساب ده مش حساب مندوب ولا صاحب المشروع';
        });
        return;
      }
      final st = ((r['statuses'] as List?) ?? []).map((e) => e.toString()).toList();
      final mk = ((r['markaz'] as List?) ?? []).map((e) => e.toString()).toList();
      final displayName = role == 'admin' ? 'صاحب المشروع' : (r['courier']?['name'] ?? 'مندوب').toString();
      await widget.onLoggedIn(r['token'].toString(), displayName, role, st, mk);
    } else {
      setState(() {
        busy = false;
        err = r['err'] == 'locked'
            ? 'محاولات كتير غلط، جرّب بعد ربع ساعة'
            : r['err'] == 'net'
                ? 'مشكلة في الاتصال\n${r['dbg'] ?? ''}'
                : 'بيانات الدخول غلط';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(24), children: [
              Center(
                child: Container(
                  height: 90,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Image.asset('assets/logo.png'),
                ),
              ),
              const SizedBox(height: 10),
              const Text('دخول المندوب وصاحب المشروع', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              TextField(controller: u, decoration: const InputDecoration(labelText: 'اسم المستخدم', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(
                  controller: p,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'الباسورد', border: OutlineInputBorder())),
              if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: const TextStyle(color: Colors.red))),
              const SizedBox(height: 16),
              FilledButton(
                  onPressed: busy ? null : submit,
                  child: busy
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('دخول')),
            ]),
          ),
        ),
      );
}

// ---------------- الرئيسية: حضور + أوردرات ----------------
class HomeScreen extends StatefulWidget {
  final String name;
  final Future<void> Function() onLogout;
  const HomeScreen({super.key, required this.name, required this.onLogout});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static final locRe = RegExp(r'^-?[0-9.]+,-?[0-9.]+$');
  List<Map<String, dynamic>> rows = [];
  Set<String>? knownActive;
  Map<String, dynamic>? open;
  bool loading = true;
  String attMsg = '';
  Timer? timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
    timer = Timer.periodic(const Duration(seconds: 20), (_) => refresh(silent: true));
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) refresh(silent: true);
  }

  bool isActive(Map o) => o['status'] == 'تم التأكيد' || o['status'] == 'في الطريق';

  Future<void> refresh({bool silent = false}) async {
    final r = await Api.post({'action': 'list'});
    if (!mounted) return;
    if (r['ok'] != true) {
      if (r['err'] == 'auth') return widget.onLogout();
      if (!silent) snack(context, Api.statusError(r['err']));
      return setState(() => loading = false);
    }
    final list = [for (final x in (r['rows'] as List)) Map<String, dynamic>.from(x)];
    final ids = list.where(isActive).map((o) => o['id'].toString()).toSet();
    if (knownActive != null && ids.difference(knownActive!).isNotEmpty) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
      snack(context, 'وصلك أوردر جديد 🛵');
    }
    knownActive = ids;
    setState(() {
      rows = list;
      loading = false;
    });
    final me = await Api.post({'action': 'cme'});
    if (mounted && me['ok'] == true) setState(() => open = me['open'] == null ? null : Map<String, dynamic>.from(me['open']));
  }

  Future<void> attendance(String action) async {
    setState(() => attMsg = 'جاري تحديد الموقع...');
    try {
      if (!await Geolocator.isLocationServiceEnabled()) throw 'فعّل الـ GPS';
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
        throw 'لازم تسمح بالموقع من إعدادات التليفون';
      }
      final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
      final r = await Api.post({'action': action, 'lat': pos.latitude, 'lon': pos.longitude});
      if (!mounted) return;
      if (r['ok'] == true) {
        setState(() {
          open = r['open'] == null ? null : Map<String, dynamic>.from(r['open']);
          attMsg = action == 'cin' ? 'تم تسجيل الحضور' : 'تم تسجيل الانصراف';
        });
      } else {
        if (r['err'] == 'auth') return widget.onLogout();
        setState(() => attMsg = r['err'] == 'already' ? 'انت مسجل حضور بالفعل' : 'مشكلة، جرب تاني');
      }
    } catch (e) {
      if (mounted) setState(() => attMsg = e is String ? e : 'مش قادر أجيب الموقع');
    }
  }

  Future<void> setStatus(Map<String, dynamic> o, String s) async {
    final loc = (o['loc'] ?? '').toString();
    if (s == 'في الطريق' && locRe.hasMatch(loc)) {
      launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$loc'), mode: LaunchMode.externalApplication);
    }
    final r = await Api.post({'action': 'status', 'id': o['id'], 'status': s});
    if (!mounted) return;
    if (r['ok'] == true) {
      refresh(silent: true);
    } else if (r['err'] == 'auth') {
      widget.onLogout();
    } else {
      snack(context, Api.statusError(r['err']));
    }
  }

  Widget orderCard(Map<String, dynamic> o) {
    final status = (o['status'] ?? '').toString();
    final phone = (o['phone'] ?? '').toString();
    final loc = (o['loc'] ?? '').toString();
    final done = status == 'تم التسليم' || status == 'ملغي';
    return Opacity(
      opacity: done ? 0.55 : 1,
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text('${o['id']} · ${o['markaz'] ?? ''}${(o['place'] ?? '').toString().isNotEmpty ? ' · ${o['place']}' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.bold))),
              Text((o['time'] ?? '').toString(), style: const TextStyle(fontSize: 12)),
            ]),
            const SizedBox(height: 6),
            Text((o['order'] ?? '').toString()),
            const SizedBox(height: 6),
            Chip(label: Text(status), visualDensity: VisualDensity.compact),
            if (phone.isNotEmpty)
              Wrap(spacing: 8, children: [
                TextButton.icon(onPressed: () => launchUrl(Uri.parse('tel:$phone')), icon: const Icon(Icons.call), label: Text(phone)),
                TextButton.icon(
                    onPressed: () => launchUrl(Uri.parse('https://wa.me/2$phone'), mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.chat),
                    label: const Text('واتساب')),
                if (locRe.hasMatch(loc))
                  TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$loc'),
                          mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.place),
                      label: const Text('موقع العميل')),
              ])
            else if (status == 'جديد')
              const Text('🔒 بيانات العميل بتظهر بعد تأكيد الأوردر', style: TextStyle(fontSize: 12)),
            if (status == 'تم التأكيد')
              Row(children: [
                Expanded(child: FilledButton(onPressed: () => setStatus(o, 'في الطريق'), child: const Text('🛵 في الطريق'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton.tonal(onPressed: () => setStatus(o, 'تم التسليم'), child: const Text('تم التسليم'))),
              ])
            else if (status == 'في الطريق')
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => setStatus(o, 'تم التسليم'), child: const Text('تم التسليم'))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = rows.where(isActive).toList();
    final rest = rows.where((o) => !isActive(o)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: [
          IconButton(onPressed: () => refresh(), icon: const Icon(Icons.refresh)),
          IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Column(children: [
        Card(
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(open != null ? '🟢 حاضر من ${open!['since']}' : '⚪ مش مسجل حضور'),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: FilledButton(onPressed: open == null ? () => attendance('cin') : null, child: const Text('تسجيل حضور'))),
                const SizedBox(width: 8),
                Expanded(child: OutlinedButton(onPressed: open != null ? () => attendance('cout') : null, child: const Text('تسجيل انصراف'))),
              ]),
              if (attMsg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(attMsg, style: const TextStyle(fontSize: 12))),
            ]),
          ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: () => refresh(),
                  child: rows.isEmpty
                      ? ListView(children: const [Padding(padding: EdgeInsets.all(40), child: Center(child: Text('مفيش أوردرات هنا لسه')))])
                      : ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [
                          for (final o in active) orderCard(o),
                          for (final o in rest) orderCard(o),
                        ]),
                ),
        ),
      ]),
    );
  }
}
