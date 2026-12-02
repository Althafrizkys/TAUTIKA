import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/user_service.dart';
import 'package:tautika/widgets/baris_pengguna.dart';

/// Daftar mengikuti milik [userId] (default: akun sendiri).
class FollowingPage extends StatefulWidget {
  const FollowingPage({super.key, this.userId});

  final String? userId;

  @override
  State<FollowingPage> createState() => _FollowingPageState();
}

class _FollowingPageState extends State<FollowingPage> {
  late Future<List<Map<String, dynamic>>> _data = _ambil();

  Future<List<Map<String, dynamic>>> _ambil() =>
      daftarFollow(widget.userId ?? db.auth.currentUser!.id, 'mengikuti');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: tautikaInk,
        elevation: 0,
        title: const Text('Mengikuti',
            style: TextStyle(fontWeight: FontWeight.bold, color: tautikaInk)),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _data,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) return Center(child: Text(pesanError(snap.error!)));
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return const Center(
              child: Text('Belum ada data.', style: TextStyle(color: tautikaMuted)),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final u in list)
                BarisPengguna(
                  key: ValueKey(u['user_id']),
                  data: u,
                  onKembali: () => setState(() => _data = _ambil()),
                ),
            ],
          );
        },
      ),
    );
  }
}
