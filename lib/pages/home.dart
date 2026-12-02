import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/class_item_detail.dart';
import 'package:tautika/class_service.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/models/post.dart';
import 'package:tautika/post_service.dart';
import 'package:tautika/widgets/lonceng_notif.dart';
import 'package:tautika/widgets/post_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String kategoriAktif = 'Semua';
  List<Post> _posts = [];
  List<Map<String, dynamic>> _items = [];
  bool _memuat = true;
  String? _error;
  String _nama = '';
  bool _dosen = false;
  int _versi = 0;

  @override
  void initState() {
    super.initState();
    perubahanData.addListener(_muat);
    _muatProfil();
    _muat();
  }

  @override
  void dispose() {
    perubahanData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muatProfil() async {
    final uid = db.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final p = await db.from('profiles').select('nama, role').eq('id', uid).maybeSingle();
      if (!mounted || p == null) return;
      setState(() {
        _nama = namaSapaan(p['nama'] as String?);
        _dosen = p['role'] == 'dosen';
      });
    } catch (_) {}
  }

  /// Memuat ulang tanpa mengosongkan layar (data lama tetap tampil).
  Future<void> _muat() async {
    final v = ++_versi;
    final tipe = switch (kategoriAktif) {
      'Tugas' => 'tugas',
      'Kuis' => 'kuis',
      _ => null,
    };
    try {
      final hasil = await Future.wait<dynamic>([
        ambilPosts(tipe: tipe),
        ambilItemSaya(),
      ]);
      if (!mounted || v != _versi) return;
      setState(() {
        _posts = hasil[0] as List<Post>;
        _items = hasil[1] as List<Map<String, dynamic>>;
        _error = null;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted || v != _versi) return;
      setState(() {
        _error = pesanError(e);
        _memuat = false;
      });
    }
  }

  bool _tugasBelum(Map<String, dynamic> it) =>
      it['tipe'] == 'tugas' && it['saya_dosen'] != true && it['sudah_kumpul'] != true;

  /// Item kelas yang tampil sesuai filter. Tugas yang belum dikumpulkan didahulukan.
  List<Map<String, dynamic>> get _itemTampil {
    if (kategoriAktif == 'Kuis') return [];
    var list = [..._items];
    if (kategoriAktif == 'Tugas') {
      list = list.where((it) => it['tipe'] == 'tugas').toList();
    }
    list.sort((a, b) {
      final pa = _tugasBelum(a) ? 0 : 1;
      final pb = _tugasBelum(b) ? 0 : 1;
      if (pa != pb) return pa - pb;
      if (pa == 0) {
        final da = DateTime.tryParse('${a['deadline']}') ?? DateTime(9999);
        final dbb = DateTime.tryParse('${b['deadline']}') ?? DateTime(9999);
        return da.compareTo(dbb);
      }
      return '${b['created_at']}'.compareTo('${a['created_at']}');
    });
    return kategoriAktif == 'Semua' ? list.take(4).toList() : list;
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
                onRefresh: _muat,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _sapaan(),
                    _filterKategori(),
                    if (_memuat)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text('Gagal memuat.\n$_error',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: tautikaMuted)),
                      )
                    else
                      ..._isi(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _isi() {
    final items = _itemTampil;
    return [
      if (items.isNotEmpty) ...[
        _judulBagian(
          _dosen ? 'Kelas yang kamu ampu' : 'Dari kelasmu',
          kategoriAktif == 'Semua' && _items.length > items.length
              ? 'Pilih "Tugas" untuk melihat semua'
              : null,
        ),
        for (final it in items) _kartuItem(it),
      ],
      _judulBagian(
        switch (kategoriAktif) {
          'Tugas' => 'Tugas yang dibagikan',
          'Kuis' => 'Kuis',
          _ => 'Postingan terbaru',
        },
        null,
      ),
      if (_posts.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
          child: Text(
            kategoriAktif == 'Kuis'
                ? 'Belum ada kuis.'
                : 'Belum ada postingan.\nBuat lewat tombol Buat di bawah.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: tautikaMuted),
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (final p in _posts)
                PostCard(key: ValueKey(p.id), post: p, onKembali: _muat),
            ],
          ),
        ),
    ];
  }

  Widget _judulBagian(String judul, String? sub) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 2),
      child: Row(
        children: [
          Text(judul,
              style: const TextStyle(
                  color: tautikaInk, fontSize: 16, fontWeight: FontWeight.bold)),
          const Spacer(),
          if (sub != null)
            Text(sub, style: const TextStyle(color: tautikaMuted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _labelStatus(Map<String, dynamic> it) {
    (String, Color) s;
    if (it['tipe'] != 'tugas') {
      s = ('Materi', tautikaBlue);
    } else if (it['saya_dosen'] == true) {
      s = ('${it['jumlah_kumpul']} terkumpul', tautikaBlue);
    } else if (it['nilai'] != null) {
      s = ('Nilai ${it['nilai']}', Colors.green.shade700);
    } else if (it['sudah_kumpul'] == true) {
      s = ('Terkumpul', Colors.green.shade700);
    } else {
      final dl = DateTime.tryParse('${it['deadline']}');
      s = dl != null && dl.isBefore(DateTime.now())
          ? ('Lewat deadline', Colors.red)
          : ('Belum dikumpulkan', const Color(0xFFB7791F));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: s.$2.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(s.$1,
          style: TextStyle(color: s.$2, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _kartuItem(Map<String, dynamic> it) {
    final tugas = it['tipe'] == 'tugas';
    final dl = it['deadline'] as String?;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  ClassItemDetailPage(item: it, sayaDosen: it['saya_dosen'] == true),
            ),
          );
          _muat();
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _tugasBelum(it) ? const Color(0xFFF6C96B) : tautikaBorder.withAlpha(150),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tautikaPaleBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tugas ? Icons.assignment_outlined : Icons.menu_book_rounded,
                    color: tautikaBlue),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${it['judul']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: tautikaInk, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(
                      [
                        '${it['kelas_nama']}',
                        if (tugas && dl != null) 'Deadline ${tanggalIndo(dl, denganJam: true)}',
                        if (!tugas) waktuLalu(it['created_at'] as String?),
                      ].join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: tautikaMuted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _labelStatus(it),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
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
            child: const Text('T',
                style: TextStyle(
                    color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 11),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TAUTIKA',
                  style: TextStyle(
                      color: tautikaInk,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1)),
              Text('Temukan inspirasi belajar',
                  style: TextStyle(color: tautikaMuted, fontSize: 11)),
            ],
          ),
          const Spacer(),
          const LoncengNotif(),
        ],
      ),
    );
  }

  Widget _sapaan() {
    final belum = _items.where(_tugasBelum).length;
    final menunggu = _items
        .where((it) => it['saya_dosen'] == true && it['tipe'] == 'tugas')
        .fold<int>(0, (n, it) => n + ((it['jumlah_kumpul'] as num?)?.toInt() ?? 0));
    final info = _dosen
        ? (menunggu > 0
            ? 'Ada $menunggu pengumpulan tugas dari mahasiswamu.'
            : 'Pantau kelas, tugas, dan pengumpulan mahasiswamu.')
        : (belum > 0
            ? 'Kamu punya $belum tugas kelas yang belum dikumpulkan.'
            : 'Bagikan tugas, ikuti kuis, dan belajar bersama komunitasmu.');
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
            _nama.isEmpty ? 'Halo!' : 'Halo, ${_dosen ? 'Pak/Bu ' : ''}$_nama!',
            style: const TextStyle(
                color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 7),
          Text(info,
              style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.5)),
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
        separatorBuilder: (_, _) => const SizedBox(width: 10),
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
              if (aktif) return;
              setState(() {
                kategoriAktif = item;
                _memuat = true;
              });
              _muat();
            },
          );
        },
      ),
    );
  }
}
