import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'helpers.dart';
import 'pages/other_profile.dart';
import 'pages/task_detail.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late Future<List<List<Map<String, dynamic>>>> _data = _ambil();

  Future<List<List<Map<String, dynamic>>>> _ambil() async {
    final notif = await db
        .from('notifications')
        .select()
        .order('created_at', ascending: false)
        .limit(50);
    final dl = await db.rpc('deadline_mendatang');
    return [
      (notif as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      (dl as List).map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    ];
  }

  void _muat() => setState(() => _data = _ambil());

  Future<void> _bacaSemua() async {
    try {
      await db.from('notifications').update({'dibaca': true}).eq('dibaca', false);
      _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _buka(Map<String, dynamic> n) async {
    try {
      if (n['dibaca'] != true) {
        await db.from('notifications').update({'dibaca': true}).eq('id', n['id'] as String);
      }
    } catch (_) {}
    final ref = n['ref_id'] as String?;
    if (!mounted) return;
    if (ref != null && n['tipe'] == 'follow') {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => OtherProfilePage(userId: ref)));
    } else if (ref != null && n['tipe'] == 'komentar') {
      await Navigator.push(
          context, MaterialPageRoute(builder: (_) => TaskDetailPage(postId: ref)));
    }
    _muat();
  }

  IconData _ikon(String tipe) => switch (tipe) {
        'follow' => Icons.person_add_alt_1_rounded,
        'komentar' => Icons.chat_bubble_outline_rounded,
        'kelas' => Icons.class_outlined,
        'nilai' => Icons.grade_outlined,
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
        title: const Text('Notifikasi',
            style: TextStyle(fontWeight: FontWeight.bold, color: tautikaInk)),
        actions: [
          TextButton(onPressed: _bacaSemua, child: const Text('Tandai dibaca')),
        ],
      ),
      body: FutureBuilder<List<List<Map<String, dynamic>>>>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text(pesanError(snap.error!)));
          final notif = snap.data![0];
          final deadline = snap.data![1];
          if (notif.isEmpty && deadline.isEmpty) {
            return const Center(
              child: Text('Belum ada notifikasi.', style: TextStyle(color: tautikaMuted)),
            );
          }
          return RefreshIndicator(
            onRefresh: () async {
              _muat();
              await _data;
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (deadline.isNotEmpty) ...[
                  const Text('Deadline 7 hari ke depan',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  for (final d in deadline)
                    Container(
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
                                Text('${d['judul']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(
                                  '${d['kelas_nama']} • ${tanggalIndo(d['deadline'] as String?, denganJam: true)}',
                                  style: const TextStyle(color: tautikaMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                ],
                if (notif.isNotEmpty)
                  const Text('Aktivitas',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                for (final n in notif)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _buka(n),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: n['dibaca'] == true ? Colors.white : tautikaPaleBlue,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tautikaBorder),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white,
                            child: Icon(_ikon('${n['tipe']}'), color: tautikaBlue),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${n['judul']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text('${n['isi']}',
                                    style: const TextStyle(color: Color(0xFF596579))),
                                const SizedBox(height: 4),
                                Text(waktuLalu(n['created_at'] as String?),
                                    style: const TextStyle(color: tautikaMuted, fontSize: 11)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
