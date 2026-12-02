import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../helpers.dart';
import '../models/post.dart';
import '../pages/task_detail.dart';
import '../post_service.dart';

/// Label kecil "Tugas" / "Kuis".
class LabelKategori extends StatelessWidget {
  const LabelKategori({super.key, required this.kuis});
  final bool kuis;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: kuis ? const Color(0xFFFFF3DD) : tautikaPaleBlue,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        kuis ? 'Kuis' : 'Tugas',
        style: TextStyle(
          color: kuis ? const Color(0xFFB7791F) : tautikaBlue,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Kartu postingan yang dipakai di beranda dan pencarian.
class PostCard extends StatefulWidget {
  const PostCard({super.key, required this.post, required this.onKembali, this.onSimpanBerubah});

  final Post post;

  /// Dipanggil setelah user kembali dari halaman detail (untuk refresh daftar).
  final VoidCallback onKembali;

  /// Dipanggil setelah status simpan berubah (dipakai tab Tersimpan).
  final VoidCallback? onSimpanBerubah;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  Future<void> _suka() async {
    final p = widget.post;
    final awal = p.sudahLike;
    setState(() {
      p.sudahLike = !awal;
      p.jumlahLike += awal ? -1 : 1;
    });
    try {
      await aturLike(p.id, !awal);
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
    final p = widget.post;
    final awal = p.sudahSimpan;
    setState(() => p.sudahSimpan = !awal);
    try {
      await aturSimpan(p.id, !awal);
      if (mounted) {
        tampilPesan(context, awal ? 'Dihapus dari tersimpan' : 'Disimpan ke tab Tersimpan di profil');
      }
      widget.onSimpanBerubah?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => p.sudahSimpan = awal);
      tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _buka() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TaskDetailPage(postId: widget.post.id)),
    );
    widget.onKembali();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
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
              AvatarBulat(url: p.avatar, nama: p.nama, ukuran: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.nama,
                      style: const TextStyle(
                        color: tautikaInk,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      waktuLalu(p.createdAt),
                      style: const TextStyle(color: tautikaMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              LabelKategori(kuis: p.isKuis),
            ],
          ),
          const SizedBox(height: 17),
          InkWell(
            onTap: _buka,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.judul,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: tautikaInk,
                  ),
                ),
                if (p.deskripsi.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    p.deskripsi,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF596579),
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                p.visibilitas == 'kelas'
                    ? Icons.groups_rounded
                    : Icons.public_rounded,
                size: 16,
                color: tautikaMuted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  p.labelVisibilitas,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: tautikaMuted, fontSize: 12),
                ),
              ),
              if (p.lampiranUrl != null) ...[
                const SizedBox(width: 12),
                const Icon(Icons.attach_file_rounded,
                    size: 16, color: tautikaMuted),
                const Text('Lampiran',
                    style: TextStyle(color: tautikaMuted, fontSize: 12)),
              ],
            ],
          ),
          const Divider(height: 25, color: tautikaBorder),
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _suka,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Row(
                    children: [
                      Icon(
                        p.sudahLike
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: p.sudahLike ? Colors.red : tautikaMuted,
                        size: 21,
                      ),
                      const SizedBox(width: 6),
                      Text('${p.jumlahLike}',
                          style: const TextStyle(
                              color: tautikaMuted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _buka,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Row(
                    children: [
                      const Icon(Icons.chat_bubble_outline_rounded,
                          color: tautikaMuted, size: 20),
                      const SizedBox(width: 6),
                      Text('${p.jumlahKomentar}',
                          style: const TextStyle(
                              color: tautikaMuted, fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: p.sudahSimpan ? 'Hapus dari tersimpan' : 'Simpan',
                onPressed: _simpan,
                icon: Icon(
                  p.sudahSimpan
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: p.sudahSimpan ? tautikaBlue : tautikaMuted,
                  size: 22,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _buka,
                child: Text(
                  p.isKuis ? 'Lihat kuis' : 'Lihat tugas',
                  style: const TextStyle(
                    color: tautikaBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Daftar postingan dengan status memuat / kosong / error.
class DaftarPost extends StatelessWidget {
  const DaftarPost({
    super.key,
    required this.future,
    required this.onRefresh,
    this.kosong = 'Belum ada postingan.',
    this.onSimpanBerubah,
  });

  final Future<List<Post>> future;
  final VoidCallback onRefresh;
  final String kosong;
  final VoidCallback? onSimpanBerubah;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Post>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.hasError) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Gagal memuat.\n${pesanError(snap.error!)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: tautikaMuted),
              ),
            ),
          );
        }
        final list = snap.data ?? [];
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Text(kosong,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: tautikaMuted)),
            ),
          );
        }
        return Column(
          children: [
            for (final p in list)
              PostCard(
                key: ValueKey(p.id),
                post: p,
                onKembali: onRefresh,
                onSimpanBerubah: onSimpanBerubah,
              ),
          ],
        );
      },
    );
  }
}
