import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'class_item_detail.dart';
import 'class_service.dart';
import 'helpers.dart';
import 'pages/other_profile.dart';
import 'pages/task_detail.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<Map<String, dynamic>> _notif = [];
  List<Map<String, dynamic>> _deadline = [];
  bool _memuat = true;
  String? _error;

  int get _belumDibaca => _notif.where((n) => n['dibaca'] != true).length;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final notif = await db
          .from('notifications')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      final dl = await db.rpc('deadline_mendatang');
      if (!mounted) return;
      setState(() {
        _notif = (notif as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _deadline = (dl as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _error = null;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = pesanError(e);
        _memuat = false;
      });
    }
  }

  Future<void> _bacaSemua() async {
    try {
      await db.from('notifications').update({'dibaca': true}).eq('dibaca', false);
      setState(() {
        for (final n in _notif) {
          n['dibaca'] = true;
        }
      });
      tandaiBerubah();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _hapus(Map<String, dynamic> n) async {
    setState(() => _notif.remove(n));
    try {
      await db.from('notifications').delete().eq('id', n['id'] as String);
      tandaiBerubah();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
      _muat();
    }
  }

  Future<void> _buka(Map<String, dynamic> n) async {
    if (n['dibaca'] != true) {
      setState(() => n['dibaca'] = true);
      try {
        await db.from('notifications').update({'dibaca': true}).eq('id', n['id'] as String);
        tandaiBerubah();
      } catch (_) {}
    }
    final ref = n['ref_id'] as String?;
    if (ref == null || !mounted) return;
    Widget? tujuan;
    switch (n['tipe']) {
      case 'follow':
        tujuan = OtherProfilePage(userId: ref);
      case 'komentar':
      case 'post':
        tujuan = TaskDetailPage(postId: ref);
      case 'kelas':
      case 'nilai':
      case 'kumpul':
        try {
          final l = await ambilItemSaya(itemId: ref, limit: 1);
          if (l.isNotEmpty) {
            tujuan = ClassItemDetailPage(item: l.first, sayaDosen: l.first['saya_dosen'] == true);
          }
        } catch (_) {}
        if (tujuan == null && mounted) {
          tampilPesan(context, 'Materi/tugas ini sudah dihapus. Cek lewat tab Kelas.');
          return;
        }
    }
    if (tujuan == null || !mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => tujuan!));
    _muat();
  }

  IconData _ikon(String tipe) => switch (tipe) {
        'follow' => Icons.person_add_alt_1_rounded,
        'komentar' => Icons.chat_bubble_outline_rounded,
        'post' => Icons.quiz_outlined,
        'kelas' => Icons.class_outlined,
        'nilai' => Icons.grade_outlined,
        'kumpul' => Icons.assignment_turned_in_outlined,
        _ => Icons.notifications_none_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: tautikaInk,
        elevation: 0,
        title: Text(_belumDibaca > 0 ? 'Notifikasi ($_belumDibaca baru)' : 'Notifikasi',
            style: const TextStyle(fontWeight: FontWeight.bold, color: tautikaInk)),
        actions: [
          if (_belumDibaca > 0)
            TextButton(onPressed: _bacaSemua, child: const Text('Tandai semua dibaca')),
        ],
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _muat,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_notif.isEmpty && _deadline.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Center(
                            child: Text('Belum ada notifikasi.',
                                style: TextStyle(color: tautikaMuted)),
                          ),
                        ),
                      if (_deadline.isNotEmpty) ...[
                        const Text('Deadline 7 hari ke depan',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 8),
                        for (final d in _deadline) _kartuDeadline(d),
                        const SizedBox(height: 14),
                      ],
                      if (_notif.isNotEmpty) ...[
                        const Text('Aktivitas',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 2),
                        const Text('Geser ke samping untuk menghapus',
                            style: TextStyle(color: tautikaMuted, fontSize: 11)),
                        const SizedBox(height: 8),
                        for (final n in _notif) _kartuNotif(n),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _kartuDeadline(Map<String, dynamic> d) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _buka({'dibaca': true, 'tipe': 'kelas', 'ref_id': d['item_id']}),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF3DD),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.alarm_rounded, color: Color(0xFFB7791F)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${d['judul']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    '${d['kelas_nama']} • ${tanggalIndo(d['deadline'] as String?, denganJam: true)}',
                    style: const TextStyle(color: tautikaMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFB7791F)),
          ],
        ),
      ),
    );
  }

  Widget _kartuNotif(Map<String, dynamic> n) {
    final baru = n['dibaca'] != true;
    return Dismissible(
      key: ValueKey(n['id']),
      onDismissed: (_) => _hapus(n),
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _buka(n),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: baru ? tautikaPaleBlue : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: baru ? tautikaBlue.withAlpha(90) : tautikaBorder),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: baru ? Colors.white : tautikaBackground,
                child: Icon(_ikon('${n['tipe']}'), color: baru ? tautikaBlue : tautikaMuted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${n['judul']}',
                        style: TextStyle(
                            fontWeight: baru ? FontWeight.bold : FontWeight.w500,
                            color: baru ? tautikaInk : tautikaMuted)),
                    const SizedBox(height: 2),
                    Text('${n['isi']}',
                        style: TextStyle(
                            color: baru ? const Color(0xFF475569) : tautikaMuted)),
                    const SizedBox(height: 4),
                    Text(waktuLalu(n['created_at'] as String?),
                        style: const TextStyle(color: tautikaMuted, fontSize: 11)),
                  ],
                ),
              ),
              if (baru)
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
