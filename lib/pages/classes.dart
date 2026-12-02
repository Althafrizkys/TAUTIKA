import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../join_class.dart';
import '../class_detail.dart';
import '../notification.dart';


const Color tautikaBlue = Color(0xFF3478F6);
const Color tautikaPaleBlue = Color(0xFFEAF2FF);
const Color tautikaInk = Color(0xFF172B4D);
const Color tautikaMuted = Color(0xFF718096);

class ClassItem {
  const ClassItem({
    required this.id,
    required this.title,
    required this.code,
    required this.lecturer,
    required this.members,
    required this.icon,
    required this.color,
    this.description = '',
    this.sayaDosen = false,
  });

  final String id;
  final String title;
  final String code;
  final String lecturer;
  final int members;
  final String description;
  final bool sayaDosen;
  final IconData icon;
  final Color color;

  factory ClassItem.fromMap(Map<String, dynamic> m, int index) {
    const gaya = [
      (Icons.phone_android_rounded, Color(0xFF3478F6)),
      (Icons.analytics_rounded, Color(0xFF24A89A)),
      (Icons.lightbulb_outline_rounded, Color(0xFF8B65D9)),
      (Icons.menu_book_rounded, Color(0xFFEF8A3D)),
    ];
    final g = gaya[index % gaya.length];
    return ClassItem(
      id: m['kelas_id'] as String,
      title: m['kelas_nama'] as String,
      code: m['kelas_kode'] as String,
      lecturer: m['dosen_nama'] as String,
      members: (m['jumlah_anggota'] as num).toInt(),
      description: (m['kelas_deskripsi'] ?? '') as String,
      sayaDosen: (m['saya_dosen'] ?? false) as bool,
      icon: g.$1,
      color: g.$2,
    );
  }
}

class ClassesPage extends StatefulWidget {
  const ClassesPage({super.key});

  @override
  State<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends State<ClassesPage> {
  late Future<List<ClassItem>> _kelas;
  bool _isDosen = false;

  @override
  void initState() {
    super.initState();
    _muat();
    _cekRole();
  }

  void _muat() {
    _kelas = _ambilKelas();
  }

  Future<List<ClassItem>> _ambilKelas() async {
    final data = await Supabase.instance.client.rpc('kelas_saya');
    final list = List<Map<String, dynamic>>.from(data as List);
    return [
      for (var i = 0; i < list.length; i++) ClassItem.fromMap(list[i], i),
    ];
  }

  Future<void> _cekRole() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final p = await Supabase.instance.client
          .from('profiles')
          .select('role')
          .eq('id', uid)
          .maybeSingle();
      if (mounted && p != null) {
        setState(() => _isDosen = p['role'] == 'dosen');
      }
    } catch (_) {}
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));
  }

  Future<void> _buatKelas() async {
    final namaC = TextEditingController();
    final deskC = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat Kelas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: namaC,
              decoration: const InputDecoration(labelText: 'Nama mata kuliah'),
            ),
            TextField(
              controller: deskC,
              decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Buat'),
          ),
        ],
      ),
    );
    final nama = namaC.text.trim();
    final desk = deskC.text.trim();
    if (ok != true || nama.isEmpty) return;

    try {
      await Supabase.instance.client.rpc(
        'buat_kelas',
        params: {'p_nama': nama, 'p_deskripsi': desk},
      );
      if (!mounted) return;
      _pesan('Kelas berhasil dibuat');
      setState(_muat);
    } on PostgrestException catch (e) {
      if (mounted) _pesan(e.message);
    } catch (_) {
      if (mounted) _pesan('Terjadi kesalahan, cek koneksi internet');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FD),
      floatingActionButton: _isDosen
          ? FloatingActionButton.extended(
              onPressed: _buatKelas,
              backgroundColor: tautikaBlue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat Kelas'),
            )
          : null,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Kelas Saya',
          style: TextStyle(color: tautikaInk, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
  tooltip: 'Notifikasi',
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationsPage(),
      ),
    );
  },
  icon: const Icon(
    Icons.notifications_none_rounded,
    color: tautikaBlue,
  ),
),
          if (!_isDosen)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: OutlinedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const JoinClassPage()),
                );
                if (mounted) setState(_muat);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Gabung Kelas'),
              style: OutlinedButton.styleFrom(
                foregroundColor: tautikaBlue,
                side: const BorderSide(color: Color(0xFFBBD2FF)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          Text(
            _isDosen
                ? 'Kelola kelas, materi, dan penilaian tugas mahasiswa.'
                : 'Temukan materi dan tugas dari kelasmu.',
            style: TextStyle(color: tautikaMuted, fontSize: 13),
          ),
          const SizedBox(height: 18),
          FutureBuilder<List<ClassItem>>(
            future: _kelas,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Gagal memuat kelas.\n${snap.error}',
                    style: const TextStyle(color: tautikaMuted),
                  ),
                );
              }
              final list = snap.data ?? [];
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      _isDosen
                          ? 'Belum ada kelas.\nTekan Buat Kelas untuk membuat kelas pertamamu.'
                          : 'Belum ada kelas.\nGabung pakai kode kelas dari dosen.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: tautikaMuted),
                    ),
                  ),
                );
              }
              return Column(
                children: list
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ClassCard(
                          item: item,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClassDetailPage(classItem: item),
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tautikaPaleBlue,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: tautikaBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _isDosen
                        ? 'Bagikan kode kelas ke mahasiswa agar mereka bisa bergabung.'
                        : 'Gunakan kode kelas dari dosen untuk bergabung ke kelas baru.',
                    style: TextStyle(color: tautikaInk, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.item, required this.onTap});
  final ClassItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5ECF7)),
          ),
          child: Row(
            children: [
              Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: item.color, size: 26),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.code,
                        style: const TextStyle(
                            color: tautikaBlue,
                            fontWeight: FontWeight.w800,
                            fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(item.title,
                        style: const TextStyle(
                            color: tautikaInk,
                            fontWeight: FontWeight.w700,
                            fontSize: 14)),
                    const SizedBox(height: 5),
                    Text(item.lecturer,
                        style: const TextStyle(
                            color: tautikaMuted, fontSize: 12)),
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: tautikaPaleBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${item.members} anggota',
                        style: const TextStyle(
                            color: tautikaBlue,
                            fontSize: 11,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: tautikaMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _TautikaBottomBar extends StatelessWidget {
  const _TautikaBottomBar(
      {required this.selectedIndex, required this.onTap});
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, 'Home'),
      (Icons.search_rounded, 'Search'),
      (Icons.notifications_none_rounded, 'Notifikasi'),
      (Icons.class_outlined, 'Kelas'),
      (Icons.person_outline_rounded, 'Profil'),
    ];
    return BottomNavigationBar(
      currentIndex: selectedIndex,
      onTap: onTap,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: tautikaBlue,
      unselectedItemColor: tautikaMuted,
      selectedFontSize: 10,
      unselectedFontSize: 10,
      elevation: 8,
      items: items
          .map((item) => BottomNavigationBarItem(
                icon: Icon(item.$1),
                label: item.$2,
              ))
          .toList(),
    );
  }
}
