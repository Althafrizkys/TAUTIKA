import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/models/post.dart';
import 'package:tautika/pages/quiz_detail.dart';
import 'package:tautika/pages/quiz_result.dart';
import 'package:tautika/post_service.dart';
import 'package:tautika/widgets/post_card.dart';
import 'package:url_launcher/url_launcher.dart';

class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({super.key, required this.postId});

  final String postId;

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  final TextEditingController komentarController = TextEditingController();
  Post? _post;
  List<Map<String, dynamic>> _komentar = [];
  bool _memuat = true;
  bool _mengirim = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    komentarController.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final p = await ambilPost(widget.postId);
      final k = await ambilKomentar(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = p;
        _komentar = k;
        _error = p == null ? 'Postingan tidak ditemukan atau sudah dihapus.' : null;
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

  Future<void> _kirimKomentar() async {
    final teks = komentarController.text.trim();
    if (teks.isEmpty || _post == null) return;
    setState(() => _mengirim = true);
    try {
      await kirimKomentar(_post!.id, teks);
      tandaiBerubah();
      komentarController.clear();
      if (mounted) FocusScope.of(context).unfocus();
      final k = await ambilKomentar(_post!.id);
      if (!mounted) return;
      setState(() {
        _komentar = k;
        _post!.jumlahKomentar = k.length;
      });
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _hapusKomentar(String id) async {
    try {
      await hapusKomentar(id);
      tandaiBerubah();
      final k = await ambilKomentar(_post!.id);
      if (!mounted) return;
      setState(() {
        _komentar = k;
        _post!.jumlahKomentar = k.length;
      });
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _suka() async {
    final p = _post!;
    final awal = p.sudahLike;
    setState(() {
      p.sudahLike = !awal;
      p.jumlahLike += awal ? -1 : 1;
    });
    try {
      await aturLike(p.id, !awal);
      tandaiBerubah();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        p.sudahLike = awal;
        p.jumlahLike += awal ? 1 : -1;
      });
      tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _simpan() async {
    final p = _post!;
    final awal = p.sudahSimpan;
    setState(() => p.sudahSimpan = !awal);
    try {
      await aturSimpan(p.id, !awal);
      tandaiBerubah();
      if (mounted) {
        tampilPesan(context, awal ? 'Dihapus dari tersimpan' : 'Postingan disimpan');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => p.sudahSimpan = awal);
      tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _bagikan() async {
    final p = _post!;
    final teks = StringBuffer('${p.label}: ${p.judul}');
    if (p.deskripsi.isNotEmpty) teks.write('\n${p.deskripsi}');
    if (p.lampiranUrl != null) teks.write('\n${p.lampiranUrl}');
    await Clipboard.setData(ClipboardData(text: teks.toString()));
    if (mounted) tampilPesan(context, 'Ringkasan postingan disalin ke clipboard');
  }

  Future<void> _bukaLampiran() async {
    final url = _post?.lampiranUrl;
    if (url == null) return;
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) tampilPesan(context, 'Lampiran tidak bisa dibuka');
  }

  Future<void> _hapusPost() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus postingan?'),
        content: const Text('Postingan beserta komentarnya akan dihapus permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await hapusPost(widget.postId);
      tandaiBerubah();
      if (!mounted) return;
      tampilPesan(context, 'Postingan dihapus');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _post;
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: tautikaInk),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Detail Postingan',
          style: TextStyle(color: tautikaInk, fontSize: 19, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (p != null && p.milikSaya)
            IconButton(
              tooltip: 'Hapus postingan',
              onPressed: _hapusPost,
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            ),
        ],
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : p == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(_error ?? 'Gagal memuat',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: tautikaMuted)),
                  ),
                )
              : _isi(p),
      bottomNavigationBar: p == null ? null : _kotakKomentar(),
    );
  }

  Widget _isi(Post p) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: tautikaBorder.withAlpha(150)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AvatarBulat(url: p.avatar, nama: p.nama, ukuran: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.nama,
                            style: const TextStyle(
                                color: tautikaInk, fontWeight: FontWeight.bold, fontSize: 15)),
                        const SizedBox(height: 3),
                        Text(waktuLalu(p.createdAt),
                            style: const TextStyle(color: tautikaMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  LabelKategori(kuis: p.isKuis),
                ],
              ),
              const SizedBox(height: 18),
              Text(p.judul,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.bold, color: tautikaInk)),
              if (p.deskripsi.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(p.deskripsi,
                    style: const TextStyle(
                        color: Color(0xFF596579), fontSize: 14, height: 1.6)),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  if (p.mataKuliah != null)
                    _info(Icons.menu_book_outlined, p.mataKuliah!),
                  _info(
                    p.visibilitas == 'kelas' ? Icons.groups_rounded : Icons.public_rounded,
                    p.labelVisibilitas,
                  ),
                ],
              ),
              if (p.lampiranUrl != null) ...[
                const SizedBox(height: 16),
                InkWell(
                  onTap: _bukaLampiran,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tautikaPaleBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.attach_file_rounded, color: tautikaBlue),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            p.lampiranNama ?? 'Lampiran',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: tautikaBlue, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const Icon(Icons.open_in_new_rounded, color: tautikaBlue, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
              if (p.isKuis) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (!p.milikSaya)
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QuizDetailPage(postId: p.id, judul: p.judul),
                          ),
                        ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Mulai Kuis'),
                      ),
                    ),
                    if (!p.milikSaya) const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LeaderboardPage(postId: p.id, judul: p.judul),
                        ),
                      ),
                      icon: const Icon(Icons.leaderboard_outlined),
                      label: Text(p.milikSaya ? 'Lihat Hasil Peserta' : 'Peringkat'),
                    ),
                  ],
                ),
              ],
              const Divider(height: 30, color: tautikaBorder),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _suka,
                    icon: Icon(
                      p.sudahLike ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: p.sudahLike ? Colors.red : tautikaMuted,
                    ),
                    label: Text('${p.jumlahLike}',
                        style: const TextStyle(color: tautikaMuted)),
                  ),
                  TextButton.icon(
                    onPressed: _simpan,
                    icon: Icon(
                      p.sudahSimpan ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      color: p.sudahSimpan ? tautikaBlue : tautikaMuted,
                    ),
                    label: Text(p.sudahSimpan ? 'Tersimpan' : 'Simpan',
                        style: TextStyle(color: p.sudahSimpan ? tautikaBlue : tautikaMuted)),
                  ),
                  TextButton.icon(
                    onPressed: _bagikan,
                    icon: const Icon(Icons.share_outlined, color: tautikaMuted),
                    label: const Text('Bagikan', style: TextStyle(color: tautikaMuted)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Komentar (${_komentar.length})',
            style: const TextStyle(
                color: tautikaInk, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (_komentar.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text('Belum ada komentar. Jadilah yang pertama!',
                  style: TextStyle(color: tautikaMuted)),
            ),
          )
        else
          for (final k in _komentar) _itemKomentar(k),
      ],
    );
  }

  Widget _info(IconData ikon, String teks) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 16, color: tautikaMuted),
        const SizedBox(width: 5),
        Text(teks, style: const TextStyle(color: tautikaMuted, fontSize: 12.5)),
      ],
    );
  }

  Widget _itemKomentar(Map<String, dynamic> k) {
    final milikSaya = k['user_id'] == db.auth.currentUser?.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tautikaBorder.withAlpha(150)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AvatarBulat(
            url: k['penulis_avatar'] as String?,
            nama: k['penulis_nama'] as String?,
            ukuran: 34,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text('${k['penulis_nama']}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: tautikaInk, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    const SizedBox(width: 8),
                    Text(waktuLalu(k['created_at'] as String?),
                        style: const TextStyle(color: tautikaMuted, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${k['isi']}',
                    style: const TextStyle(color: Color(0xFF596579), height: 1.4)),
              ],
            ),
          ),
          if (milikSaya)
            InkWell(
              onTap: () => _hapusKomentar(k['komentar_id'] as String),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 18, color: tautikaMuted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kotakKomentar() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: tautikaBorder)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: komentarController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _kirimKomentar(),
                decoration: InputDecoration(
                  hintText: 'Tulis komentar...',
                  filled: true,
                  fillColor: tautikaBackground,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _mengirim ? null : _kirimKomentar,
              icon: const Icon(Icons.send_rounded, color: tautikaBlue),
            ),
          ],
        ),
      ),
    );
  }
}
