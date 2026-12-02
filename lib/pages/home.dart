import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/models/post.dart';
import 'package:tautika/notification.dart';
import 'package:tautika/post_service.dart';
import 'package:tautika/widgets/post_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String kategoriAktif = 'Semua';
  late Future<List<Post>> _posts;
  String _nama = '';

  @override
  void initState() {
    super.initState();
    _posts = _ambil();
    _muatNama();
  }

  Future<List<Post>> _ambil() {
    final tipe = switch (kategoriAktif) {
      'Tugas' => 'tugas',
      'Kuis' => 'kuis',
      _ => null,
    };
    return ambilPosts(tipe: tipe);
  }

  Future<void> _muatNama() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final p = await db.from('profiles').select('nama').eq('id', uid).maybeSingle();
      if (mounted && p != null) {
        setState(() => _nama = ((p['nama'] ?? '') as String).split(' ').first);
      }
    } catch (_) {}
  }

  void _muatUlang() {
    setState(() => _posts = _ambil());
  }

  Future<void> _tarikRefresh() async {
    final baru = _ambil();
    setState(() => _posts = baru);
    try {
      await baru;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tautikaBackground,
      body: SafeArea(
        child: Column(
          children: [
            _header(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _tarikRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [
                    _sapaan(),
                    _filterKategori(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: DaftarPost(
                        future: _posts,
                        onRefresh: _muatUlang,
                        kosong:
                            'Belum ada postingan.\nBuat tugas atau kuis lewat tombol Buat.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF38A5FF), Color(0xFF1454E8)],
              ),
              borderRadius: BorderRadius.circular(13),
            ),
            alignment: Alignment.center,
            child: const Text(
              'T',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 11),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TAUTIKA',
                style: TextStyle(
                  color: tautikaInk,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'Temukan inspirasi belajar',
                style: TextStyle(color: tautikaMuted, fontSize: 11),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsPage()),
              );
            },
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: tautikaInk,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sapaan() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3478F6), Color(0xFF2056C7)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _nama.isEmpty ? 'Halo, teman belajar!' : 'Halo, $_nama!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Bagikan tugas, ikuti kuis, dan belajar bersama komunitasmu.',
            style: TextStyle(color: Colors.white, fontSize: 13, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _filterKategori() {
    final kategori = ['Semua', 'Tugas', 'Kuis'];
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: kategori.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = kategori[index];
          final aktif = kategoriAktif == item;
          return ChoiceChip(
            label: Text(item),
            selected: aktif,
            showCheckmark: false,
            selectedColor: tautikaBlue,
            backgroundColor: Colors.white,
            side: BorderSide(color: aktif ? tautikaBlue : tautikaBorder),
            labelStyle: TextStyle(
              color: aktif ? Colors.white : tautikaMuted,
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) {
              setState(() {
                kategoriAktif = item;
                _posts = _ambil();
              });
            },
          );
        },
      ),
    );
  }
}
