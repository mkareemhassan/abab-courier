import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'main.dart';

/// لوحة تحكم صاحب المشروع — نفس أكشنز لوحة التحكم بتاعة السايت، POST /api والتوكن جوه الجسم.
class AdminHome extends StatefulWidget {
  final List<String> statuses;
  final List<String> markaz;
  final Future<void> Function() onLogout;
  const AdminHome({super.key, required this.statuses, required this.markaz, required this.onLogout});
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int tab = 0;

  Widget _navBtn(int i, IconData icon, String label) {
    final on = tab == i;
    final c = on ? kOrange : kNavy;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => tab = i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: c),
            Text(label, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      OrdersTab(statuses: widget.statuses, markaz: widget.markaz),
      CouriersTab(),
      PlacesTab(markaz: widget.markaz),
      CompaniesTab(markaz: widget.markaz),
      StatsTab(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة التحكم'),
        actions: [IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.logout))],
      ),
      body: pages[tab],
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: kNavy.withOpacity(.18), blurRadius: 24, offset: const Offset(0, 6))],
          ),
          child: Row(children: [
            _navBtn(0, Icons.receipt_long, 'الأوردرات'),
            _navBtn(1, Icons.delivery_dining, 'المناديب'),
            _navBtn(2, Icons.storefront, 'الأماكن'),
            _navBtn(3, Icons.local_shipping, 'الشركات'),
            _navBtn(4, Icons.bar_chart, 'الإحصائيات'),
          ]),
        ),
      ),
    );
  }
}

Widget _errBox(String e) => e.isEmpty
    ? const SizedBox.shrink()
    : Padding(padding: const EdgeInsets.all(8), child: Text(e, style: const TextStyle(color: Colors.red)));

void _showPasswordOnce(BuildContext context, String title, String user, String pass) {
  showDialog(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('اليوزر', style: TextStyle(color: kMuted, fontSize: 12)),
        SelectableText(user, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const Text('الباسورد (بيظهر مرة واحدة بس، ابعته لصاحبه وبعدين اقفل)', style: TextStyle(color: kMuted, fontSize: 12)),
        SelectableText(pass, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('تمام'))],
    ),
  );
}

Future<bool> _confirm(BuildContext context, String msg) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(msg),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('لأ')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('أيوه')),
        ],
      ),
    ) ??
    false;

// ---------------- الأوردرات ----------------
class OrdersTab extends StatefulWidget {
  final List<String> statuses;
  final List<String> markaz;
  const OrdersTab({super.key, required this.statuses, required this.markaz});
  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  List<dynamic> rows = [];
  List<dynamic> couriers = [];
  List<dynamic> companies = [];
  bool loading = true;
  String filter = 'الكل';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await Api.post({'action': 'list'});
    final c = await Api.post({'action': 'clist'});
    final k = await Api.post({'action': 'colist'});
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r['ok'] == true) rows = r['rows'] ?? [];
      if (c['ok'] == true) couriers = c['couriers'] ?? [];
      if (k['ok'] == true) companies = k['companies'] ?? [];
    });
  }

  Future<void> setStatus(String id, String s) async {
    final r = await Api.post({'action': 'status', 'id': id, 'status': s});
    if (!mounted) return;
    if (r['ok'] == true) {
      load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Api.statusError(r['err']))));
    }
  }

  Widget _orderCard(Map<String, dynamic> o) {
    final st = o['status']?.toString() ?? '';
    final phone = o['phone']?.toString() ?? '';
    final loc = o['loc']?.toString() ?? '';
    final List<Widget> acts = [];
    if (st == 'جديد') {
      if (o['mng'] != true) {
        acts.add(FilledButton(
            onPressed: () async {
              if (await _confirm(context, 'تأكد الأوردر؟ بعد التأكيد مينفعش يتلغي، وأرقام التواصل هتظهر.')) setStatus(o['id'].toString(), 'تم التأكيد');
            },
            child: const Text('✅ تأكيد الأوردر')));
      }
      acts.add(OutlinedButton(
          onPressed: () async {
            if (await _confirm(context, 'ترفض الأوردر ده؟ مش هينفع ترجعه.')) setStatus(o['id'].toString(), 'ملغي');
          },
          child: const Text('رفض')));
    } else if (st == 'تم التأكيد') {
      acts.add(FilledButton(onPressed: () => setStatus(o['id'].toString(), 'في الطريق'), child: const Text('🛵 في الطريق')));
      acts.add(OutlinedButton(onPressed: () => setStatus(o['id'].toString(), 'تم التسليم'), child: const Text('تم التسليم')));
    } else if (st == 'في الطريق') {
      acts.add(FilledButton(onPressed: () => setStatus(o['id'].toString(), 'تم التسليم'), child: const Text('تم التسليم')));
    }

    final activeCouriers = couriers.where((c) => c['active'] == true || c['id'] == o['cid']).toList();
    final activeCompanies = companies.where((c) => c['active'] == true || c['id'] == o['coid']).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text('${o['id']} · ${o['markaz']}${o['place'] != null ? ' · ${o['place']}' : ''}${o['company'] != null ? ' · 🚚 ${o['company']}' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy))),
            Text(o['time']?.toString() ?? '', style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
          const SizedBox(height: 6),
          Text(o['order']?.toString() ?? ''),
          const SizedBox(height: 6),
          if (phone.isNotEmpty)
            Wrap(spacing: 8, children: [
              TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse('tel:$phone')), icon: const Icon(Icons.call, size: 18), label: Text(phone)),
              TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse('https://wa.me/2$phone'), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.chat, size: 18),
                  label: const Text('واتساب')),
              if (RegExp(r'^-?[0-9.]+,-?[0-9.]+$').hasMatch(loc))
                TextButton.icon(
                    onPressed: () => launchUrl(Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$loc'),
                        mode: LaunchMode.externalApplication),
                    icon: const Icon(Icons.pin_drop, size: 18),
                    label: const Text('موقع العميل')),
            ])
          else if (st == 'جديد')
            const Text('🔒 بيانات العميل بتظهر بعد تأكيد الأوردر', style: TextStyle(color: kMuted, fontSize: 12)),
          if (o['mng'] == true && st == 'جديد')
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFFEAF0FF), borderRadius: BorderRadius.circular(10)),
              child: const Text('📍 المكان ده ملوش مناديب: اختار مندوب من القائمة اللي تحت، وأول ما تختار الأوردر بيتأكد ويوصل للمحل وللمندوب في نفس اللحظة.',
                  style: TextStyle(color: kNavy, fontSize: 12)),
            ),
          if (activeCompanies.isNotEmpty)
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'شركة التوصيل'),
              initialValue: o['coid']?.toString(),
              items: [
                const DropdownMenuItem(value: null, child: Text('من غير شركة')),
                ...activeCompanies.map((c) => DropdownMenuItem(value: c['id'].toString(), child: Text(c['name'].toString()))),
              ],
              onChanged: (v) => Api.post({'action': 'cosend', 'id': o['id'].toString(), 'coid': v ?? ''}).then((_) => load()),
            ),
          if (st != 'ملغي' && st != 'تم التسليم')
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'المندوب'),
              initialValue: o['cid']?.toString(),
              items: [
                const DropdownMenuItem(value: null, child: Text('من غير مندوب')),
                ...activeCouriers.map((c) => DropdownMenuItem(
                    value: c['id'].toString(),
                    child: Text('${c['name']}${c['place'] != null ? ' · ${c['place']}' : ''}'))),
              ],
              onChanged: (v) => Api.post({'action': 'assign', 'id': o['id'].toString(), 'cid': v ?? ''}).then((_) => load()),
            ),
          if (acts.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Wrap(spacing: 8, runSpacing: 8, children: acts))
          else if (st == 'ملغي' || st == 'تم التسليم')
            Padding(padding: const EdgeInsets.only(top: 6), child: Text('الحالة: $st', style: const TextStyle(color: kMuted, fontSize: 12))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rs = rows.where((o) => filter == 'الكل' || o['markaz'] == filter).toList();
    final nNew = rows.where((o) => o['status'] == 'جديد').length;
    final nConf = rows.where((o) => o['status'] == 'تم التأكيد').length;
    final nDone = rows.where((o) => o['status'] == 'تم التسليم').length;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        Row(children: [
          _statChip('$nNew', 'جديد'),
          _statChip('$nConf', 'متأكد'),
          _statChip('$nDone', 'اتسلّم'),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          _chip('الكل'),
          ...widget.markaz.map(_chip),
        ]),
        const SizedBox(height: 8),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
        if (!loading && rs.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('مفيش أوردرات هنا لسه'))),
        ...rs.map((o) => _orderCard(o as Map<String, dynamic>)),
        const SizedBox(height: 80),
      ]),
    );
  }

  Widget _statChip(String n, String l) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(children: [
              Text(n, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kOrange)),
              Text(l, style: const TextStyle(fontSize: 11, color: kMuted)),
            ]),
          ),
        ),
      );

  Widget _chip(String m) {
    final on = filter == m;
    return ChoiceChip(
      label: Text(m),
      selected: on,
      selectedColor: kOrange,
      labelStyle: TextStyle(color: on ? Colors.white : kNavy, fontWeight: FontWeight.w700),
      onSelected: (_) => setState(() => filter = m),
    );
  }
}

// ---------------- المناديب ----------------
class CouriersTab extends StatefulWidget {
  const CouriersTab({super.key});
  @override
  State<CouriersTab> createState() => _CouriersTabState();
}

class _CouriersTabState extends State<CouriersTab> {
  List<dynamic> couriers = [];
  List<dynamic> att = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await Api.post({'action': 'clist'});
    final a = await Api.post({'action': 'att'});
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r['ok'] == true) couriers = r['couriers'] ?? [];
      if (a['ok'] == true) att = a['rows'] ?? [];
    });
  }

  Future<void> _toggle(Map<String, dynamic> c) async {
    await Api.post({'action': 'cupd', 'id': c['id'], 'active': c['active'] != true});
    load();
  }

  Future<void> _reset(Map<String, dynamic> c) async {
    if (!await _confirm(context, 'باسورد جديد لـ ${c['name']}؟')) return;
    final r = await Api.post({'action': 'creset', 'id': c['id']});
    if (!mounted) return;
    if (r['ok'] == true) _showPasswordOnce(context, 'باسورد جديد: ${c['name']}', r['user'].toString(), r['password'].toString());
  }

  Future<void> _del(Map<String, dynamic> c) async {
    if (!await _confirm(context, 'تحذف ${c['name']} نهائي؟')) return;
    await Api.post({'action': 'cdel', 'id': c['id']});
    load();
  }

  Future<void> _photos(Map<String, dynamic> c) async {
    List<Widget>? imgs;
    await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (bc) => StatefulBuilder(
              builder: (bc2, setS) {
                if (imgs == null) {
                  imgs = [const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))];
                  () async {
                    final List<Widget> out = [];
                    for (final w in ['id', 'lic']) {
                      if (w == 'id' && c['hasId'] != true) continue;
                      if (w == 'lic' && c['hasLic'] != true) continue;
                      final r = await Api.post({'action': 'cdoc', 'id': c['id'], 'which': w});
                      if (r['ok'] == true && r['img'] != null) {
                        out.add(Text(w == 'id' ? 'البطاقة' : 'الرخصة', style: const TextStyle(color: kMuted, fontSize: 12)));
                        out.add(Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(base64Decode(r['img'].toString().split(',').last)))));
                      }
                    }
                    if (out.isEmpty) out.add(const Text('مفيش صور'));
                    setS(() => imgs = out);
                  }();
                }
                return Padding(
                    padding: const EdgeInsets.all(16),
                    child: ListView(shrinkWrap: true, children: [
                      Text('صور ${c['name']}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 8),
                      ...imgs!,
                    ]));
              },
            ));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        FilledButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourierForm(onDone: load))),
            icon: const Icon(Icons.person_add),
            label: const Text('إضافة مندوب')),
        const SizedBox(height: 8),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
        ...couriers.map((x) {
          final c = x as Map<String, dynamic>;
          final off = c['active'] != true;
          return Opacity(
            opacity: off ? .55 : 1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text('${c['name']}${c['place'] != null ? ' · ${c['place']}' : ' · عام'}',
                            style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy))),
                    Text(c['user']?.toString() ?? '', style: const TextStyle(color: kMuted, fontSize: 12)),
                  ]),
                  Text(c['phone']?.toString() ?? '', style: const TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, children: [
                    TextButton(
                        onPressed: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => CourierForm(courier: c, onDone: load))),
                        child: const Text('تعديل')),
                    TextButton(onPressed: () => _toggle(c), child: Text(off ? 'تشغيل' : 'إيقاف')),
                    TextButton(onPressed: () => _reset(c), child: const Text('باسورد جديد')),
                    TextButton(onPressed: () => _photos(c), child: const Text('صور')),
                    TextButton(onPressed: () => _del(c), child: const Text('حذف', style: TextStyle(color: Colors.red))),
                  ]),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        const Text('الحضور', style: TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
        ...att.take(30).map((x) {
          final a = x as Map<String, dynamic>;
          return Card(
            child: ListTile(
              dense: true,
              title: Text(a['name']?.toString() ?? ''),
              subtitle: Text('حضور ${a['tin']} · ${a['tout'] != null ? 'انصراف ${a['tout']}' : 'لسه شغال'}'),
              trailing: Text(a['date']?.toString() ?? '', style: const TextStyle(color: kMuted, fontSize: 12)),
            ),
          );
        }),
        const SizedBox(height: 80),
      ]),
    );
  }
}

class CourierForm extends StatefulWidget {
  final Map<String, dynamic>? courier;
  final VoidCallback onDone;
  const CourierForm({super.key, this.courier, required this.onDone});
  @override
  State<CourierForm> createState() => _CourierFormState();
}

class _CourierFormState extends State<CourierForm> {
  late final name = TextEditingController(text: widget.courier?['name']?.toString() ?? '');
  late final phone = TextEditingController(text: widget.courier?['phone']?.toString() ?? '');
  String? idPhoto;
  String? licPhoto;
  bool busy = false;
  String err = '';

  Future<String?> pick(int maxSide) async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x == null) return null;
    final bytes = await File(x.path).readAsBytes();
    final im = img.decodeImage(bytes);
    if (im == null) return null;
    final bigger = im.width > im.height ? im.width : im.height;
    final scaled = bigger > maxSide ? img.copyResize(im, width: im.width >= im.height ? maxSide : null, height: im.height > im.width ? maxSide : null) : im;
    return 'data:image/jpeg;base64,${base64Encode(img.encodeJpg(scaled, quality: 80))}';
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      err = '';
    });
    final editing = widget.courier != null;
    if (!editing && idPhoto == null) {
      setState(() {
        busy = false;
        err = 'لازم تختار صورة البطاقة';
      });
      return;
    }
    final o = <String, dynamic>{
      'action': editing ? 'cupd' : 'cadd',
      'name': name.text.trim(),
      'phone': phone.text.trim(),
    };
    if (editing) o['id'] = widget.courier!['id'];
    if (idPhoto != null) o['idPhoto'] = idPhoto;
    if (licPhoto != null) o['licPhoto'] = licPhoto;
    final r = await Api.post(o);
    if (!mounted) return;
    if (r['ok'] == true) {
      widget.onDone();
      if (!editing && r['password'] != null) {
        Navigator.pop(context);
        _showPasswordOnce(context, 'اتضاف: ${r['courier']?['name'] ?? name.text}', r['courier']?['user']?.toString() ?? '', r['password'].toString());
      } else {
        Navigator.pop(context);
      }
    } else {
      setState(() {
        busy = false;
        err = r['err'] == 'phone'
            ? 'رقم الموبايل غلط'
            : r['err'] == 'docs'
                ? 'صورة البطاقة مطلوبة'
                : 'مشكلة، راجع البيانات';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.courier != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'تعديل مندوب' : 'إضافة مندوب')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
        const SizedBox(height: 12),
        TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'الموبايل')),
        const SizedBox(height: 12),
        OutlinedButton.icon(
            onPressed: () async {
              final v = await pick(1100);
              setState(() => idPhoto = v ?? idPhoto);
            },
            icon: const Icon(Icons.badge),
            label: Text(idPhoto != null ? 'صورة البطاقة ✅' : 'صورة البطاقة${editing ? ' (اختيارية لو مش هتغيرها)' : ''}')),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: () async {
              final v = await pick(1100);
              setState(() => licPhoto = v ?? licPhoto);
            },
            icon: const Icon(Icons.directions_car),
            label: Text(licPhoto != null ? 'صورة الرخصة ✅' : 'صورة الرخصة (اختياري)')),
        _errBox(err),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: busy ? null : save,
            child: busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(editing ? 'حفظ التعديل' : 'إضافة')),
      ]),
    );
  }
}

// ---------------- الأماكن ----------------
class PlacesTab extends StatefulWidget {
  final List<String> markaz;
  const PlacesTab({super.key, required this.markaz});
  @override
  State<PlacesTab> createState() => _PlacesTabState();
}

class _PlacesTabState extends State<PlacesTab> {
  static const types = ['مطعم', 'منتزه', 'بقالة', 'مجمدات', 'خضروات', 'صيدلية', 'مستحضرات تجميل'];
  List<dynamic> places = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await Api.post({'action': 'plist'});
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r['ok'] == true) places = r['places'] ?? [];
    });
  }

  Future<void> _edit([Map<String, dynamic>? p]) async {
    final name = TextEditingController(text: p?['name']?.toString() ?? '');
    final phone = TextEditingController(text: p?['phone']?.toString() ?? '');
    String type = p?['type']?.toString() ?? types.first;
    String markaz = p?['markaz']?.toString() ?? (widget.markaz.isNotEmpty ? widget.markaz.first : '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text(p == null ? 'إضافة مكان' : 'تعديل مكان'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'النوع'),
                items: types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setS(() => type = v ?? type)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
                initialValue: markaz,
                decoration: const InputDecoration(labelText: 'المركز'),
                items: widget.markaz.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setS(() => markaz = v ?? markaz)),
            const SizedBox(height: 8),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'موبايل المكان')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final o = <String, dynamic>{
      'action': p == null ? 'padd' : 'pupd',
      'name': name.text.trim(),
      'type': type,
      'markaz': markaz,
      'phone': phone.text.trim(),
    };
    if (p != null) o['id'] = p['id'];
    final r = await Api.post(o);
    if (!mounted) return;
    if (r['ok'] == true) {
      load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('مشكلة، راجع البيانات')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.add_business), label: const Text('إضافة مكان')),
        const SizedBox(height: 8),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
        ...places.map((x) {
          final p = x as Map<String, dynamic>;
          final off = p['active'] != true;
          return Opacity(
            opacity: off ? .55 : 1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${p['name']} · ${p['type']}${p['markaz'] != null && p['markaz'] != '' ? ' · ${p['markaz']}' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
                  if (p['phone'] != null && p['phone'] != '') Text(p['phone'].toString(), style: const TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, children: [
                    TextButton(onPressed: () => _edit(p), child: const Text('تعديل')),
                    TextButton(
                        onPressed: () => Api.post({'action': 'pupd', 'id': p['id'], 'active': !off ? false : true}).then((_) => load()),
                        child: Text(off ? 'تشغيل' : 'إيقاف')),
                    TextButton(
                        onPressed: () async {
                          if (!await _confirm(context, 'باسورد جديد لـ ${p['name']}؟ القديم هيبطل.')) return;
                          final r = await Api.post({'action': 'preset', 'id': p['id']});
                          if (!mounted) return;
                          if (r['ok'] == true)
                            _showPasswordOnce(context, 'باسورد جديد: ${p['name']}', r['user'].toString(), r['password'].toString());
                        },
                        child: const Text('باسورد جديد')),
                    TextButton(
                        onPressed: () async {
                          if (await _confirm(context, 'تحذف ${p['name']} نهائي؟')) {
                            await Api.post({'action': 'pdel', 'id': p['id']});
                            load();
                          }
                        },
                        child: const Text('حذف', style: TextStyle(color: Colors.red))),
                  ]),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 80),
      ]),
    );
  }
}

// ---------------- شركات التوصيل ----------------
class CompaniesTab extends StatefulWidget {
  final List<String> markaz;
  const CompaniesTab({super.key, required this.markaz});
  @override
  State<CompaniesTab> createState() => _CompaniesTabState();
}

class _CompaniesTabState extends State<CompaniesTab> {
  List<dynamic> companies = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await Api.post({'action': 'colist'});
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r['ok'] == true) companies = r['companies'] ?? [];
    });
  }

  Future<void> _edit([Map<String, dynamic>? co]) async {
    final name = TextEditingController(text: co?['name']?.toString() ?? '');
    final phone = TextEditingController(text: co?['phone']?.toString() ?? '');
    String markaz = co?['markaz']?.toString() ?? (widget.markaz.isNotEmpty ? widget.markaz.first : '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          title: Text(co == null ? 'إضافة شركة' : 'تعديل شركة'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الشركة')),
            const SizedBox(height: 8),
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'الموبايل')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
                initialValue: markaz,
                decoration: const InputDecoration(labelText: 'المركز'),
                items: widget.markaz.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (v) => setS(() => markaz = v ?? markaz)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final o = <String, dynamic>{
      'action': co == null ? 'coadd' : 'coupd',
      'name': name.text.trim(),
      'phone': phone.text.trim(),
      'markaz': markaz,
    };
    if (co != null) o['id'] = co['id'];
    await Api.post(o);
    load();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        FilledButton.icon(onPressed: () => _edit(), icon: const Icon(Icons.local_shipping), label: const Text('إضافة شركة')),
        const SizedBox(height: 8),
        if (loading) const Center(child: Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator())),
        if (!loading && companies.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('لسه مفيش شركات'))),
        ...companies.map((x) {
          final c = x as Map<String, dynamic>;
          final off = c['active'] != true;
          return Opacity(
            opacity: off ? .55 : 1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${c['name']}${c['markaz'] != null && c['markaz'] != '' ? ' · ${c['markaz']}' : ''}',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
                  if (c['phone'] != null && c['phone'] != '') Text(c['phone'].toString(), style: const TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, children: [
                    TextButton(onPressed: () => _edit(c), child: const Text('تعديل')),
                    TextButton(
                        onPressed: () => Api.post({'action': 'coupd', 'id': c['id'], 'active': off ? 1 : 0}).then((_) => load()),
                        child: Text(off ? 'تشغيل' : 'إيقاف')),
                    TextButton(
                        onPressed: () async {
                          if (!await _confirm(context, 'باسورد جديد للشركة؟')) return;
                          final r = await Api.post({'action': 'coreset', 'id': c['id']});
                          if (!mounted) return;
                          if (r['ok'] == true)
                            _showPasswordOnce(context, 'باسورد جديد: ${c['name']}', r['user'].toString(), r['password'].toString());
                        },
                        child: const Text('باسورد جديد')),
                    TextButton(
                        onPressed: () async {
                          if (await _confirm(context, 'حذف الشركة؟ مناديبيها هيتشالوا معاها، والأوردرات اللي اتبعتتلها هتفضل موجودة عندك من غير شركة.')) {
                            await Api.post({'action': 'codel', 'id': c['id']});
                            load();
                          }
                        },
                        child: const Text('حذف', style: TextStyle(color: Colors.red))),
                  ]),
                ]),
              ),
            ),
          );
        }),
        const SizedBox(height: 80),
      ]),
    );
  }
}

// ---------------- الإحصائيات ----------------
class StatsTab extends StatefulWidget {
  const StatsTab({super.key});
  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  Map<String, dynamic> s = {};
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final r = await Api.post({'action': 'stats'});
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r['ok'] == true) s = r;
    });
  }

  Widget _stat(String n, String l) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            child: Column(children: [
              Text(n, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kOrange)),
              Text(l, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: kMuted)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (s.isEmpty) {
      return RefreshIndicator(onRefresh: load, child: ListView(children: const [Padding(padding: EdgeInsets.all(30), child: Center(child: Text('مفيش بيانات')))]));
    }
    final o = s['orders'] ?? {};
    final v = s['visitors'] ?? {};
    final cm = s['comm'] ?? {};
    final st = s['settle'] ?? {};
    final top = (s['top'] as List?) ?? [];
    final days = (s['days'] as List?) ?? [];
    final team = ((st['couriers'] as List?) ?? []).where((x) => x['own'] != true).toList();
    final marks = (st['marks'] as List?) ?? [];
    final rates = (st['rates'] as Map?) ?? {};
    final placesC = (cm['places'] as List?) ?? [];
    final rateCtl = TextEditingController(text: '${cm['rate'] ?? ''}');
    final payCtls = {for (final m in marks) m.toString(): TextEditingController(text: '${rates[m] ?? ''}')};

    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(12), children: [
        Row(children: [_stat('${s['customers'] ?? 0}', 'عملاء'), _stat('${v['today'] ?? 0}', 'زوار النهارده'), _stat('${v['total'] ?? 0}', 'زوار (مجموع)')]),
        Row(children: [_stat('${o['today'] ?? 0}', 'أوردرات النهارده'), _stat('${o['total'] ?? 0}', 'كل الأوردرات'), _stat('${o['delivered'] ?? 0}', 'اتسلّم')]),
        Row(children: [_stat('${cm['today'] ?? 0}', 'عمولة النهارده'), _stat('${cm['total'] ?? 0}', 'إجمالي العمولة'), _stat('${cm['rate'] ?? 0} ج', 'سعر الأوردر')]),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('عمولة المطاعم', style: TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
              ...placesC.map((x) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${x['name']}${x['own'] == true ? ' · عندها مناديبه' : ''}'),
                  trailing: Text('${x['orders']} أوردر · ${x['amount']} ج', style: const TextStyle(fontSize: 12)))),
              if (placesC.isEmpty) const Text('مفيش عمولة محسوبة لسه', style: TextStyle(color: kMuted, fontSize: 12)),
              Text('بدأت من ${cm['since'] ?? ''}', style: const TextStyle(color: kMuted, fontSize: 11)),
              Row(children: [
                SizedBox(width: 100, child: TextField(controller: rateCtl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر'))),
                const SizedBox(width: 8),
                FilledButton(
                    onPressed: () => Api.post({'action': 'commset', 'rate': double.tryParse(rateCtl.text) ?? 0}).then((_) => load()),
                    child: const Text('حفظ سعر العمولة')),
              ]),
            ]),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('تسوية المناديب (سعر الأوردر لكل مركز)', style: TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
              ...team.map((x) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(x['name'].toString()),
                  subtitle: x['missing'] == true ? const Text('فيه مركز سعره لسه مش متحدد، فمش داخل في الحساب', style: TextStyle(fontSize: 11)) : null,
                  trailing: Text('${x['today']} النهارده · ${x['total']} إجمالي${x['missing'] == true ? '' : ' · ${x['amountTotal']} ج'}', style: const TextStyle(fontSize: 12)))),
              if (team.isEmpty) const Text('مفيش أوردرات اتسلّمت لمناديب الفريق لسه', style: TextStyle(color: kMuted, fontSize: 12)),
              const Divider(),
              const Text('سعر الأوردر للمندوب في كل مركز', style: TextStyle(fontWeight: FontWeight.w700, color: kNavy, fontSize: 13)),
              ...marks.map((m) => Row(children: [
                    Expanded(child: Text(m.toString())),
                    SizedBox(width: 90, child: TextField(controller: payCtls[m.toString()], keyboardType: TextInputType.number)),
                  ])),
              const SizedBox(height: 8),
              FilledButton(
                  onPressed: () {
                    final rs = {for (final e in payCtls.entries) e.key: e.value.text};
                    Api.post({'action': 'cpayset', 'rates': rs}).then((_) => load());
                  },
                  child: const Text('حفظ الأسعار')),
            ]),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('أكتر المطاعم أوردرات', style: TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
              ...top.take(10).toList().asMap().entries.map((e) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text('${e.key + 1}. ${e.value['name']}'),
                  trailing: Text('${e.value['n']} أوردر', style: const TextStyle(fontSize: 12)))),
              if (top.isEmpty) const Text('لسه مفيش أوردرات لمطاعم', style: TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('آخر ٧ أيام', style: TextStyle(fontWeight: FontWeight.w800, color: kNavy)),
              ...days.map((d) => Text('${d['day']}: ${d['v']} زائر · ${d['pv']} فتح للصفحة', style: const TextStyle(color: kMuted, fontSize: 12))),
              if (days.isEmpty) const Text('مفيش بيانات لسه', style: TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ),
        ),
        const SizedBox(height: 80),
      ]),
    );
  }
}
