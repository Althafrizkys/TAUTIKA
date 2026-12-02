import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../helpers.dart';
import '../models/post.dart';
import '../post_service.dart';
import 'post_card.dart';

/// Tab Postingan / Tersimpan di halaman profil.
/// Tab "Tersimpan" hanya muncul di profil sendiri.
class PostinganProfil extends StatefulWidget {
  const PostinganProfil({super.key, required this.userId, this.milikSendiri = true});

  final String userId;
  final bool milikSendiri;

  @override
  State<PostinganProfil> createState() => _PostinganProfilState();
}

class _PostinganProfilState extends State<PostinganProfil> {
  int _tab = 0;
  late Future<List<Post>> _data;

  @override
  void initState() {
    super.initState();
    _data = _ambil();
    perubahanData.addListener(_muat);
  }

  @override
  void dispose() {
    perubahanData.removeListener(_muat);
    super.dispose();
  }

  Future<List<Post>> _ambil() => _tab == 0
      ? ambilPosts(userId: widget.userId)
      : ambilPosts(simpan: true);

  void _muat() {
    if (mounted) setState(() => _data = _ambil());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          if (widget.milikSendiri)
            Row(
              children: [
                _tabItem('Postingan', 0),
                _tabItem('Tersimpan', 1),
              ],
            )
          else
            const Text('Postingan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Divider(),
          DaftarPost(
            future: _data,
            onRefresh: _muat,
            onSimpanBerubah: _tab == 1 ? _muat : null,
            kosong: _tab == 0
                ? 'Belum ada postingan.'
                : 'Belum ada postingan tersimpan.\nTekan ikon simpan di postingan mana pun.',
          ),
        ],
      ),
    );
  }

  Widget _tabItem(String label, int idx) {
    final aktif = _tab == idx;
    return Expanded(
      child: InkWell(
        onTap: () {
          if (_tab == idx) return;
          _tab = idx;
          _muat();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: aktif ? tautikaBlue : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: aktif ? tautikaBlue : tautikaMuted,
            ),
          ),
        ),
      ),
    );
  }
}
