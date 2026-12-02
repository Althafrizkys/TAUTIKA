import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/user_service.dart';
import 'package:tautika/widgets/baris_pengguna.dart';

/// Cari mahasiswa / dosen lain.
class UserListPage extends StatefulWidget {
  const UserListPage({super.key});

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  final _cari = TextEditingController();
  late Future<List<Map<String, dynamic>>> _data = cariPengguna('');
  Timer? _jeda;

  @override
  void dispose() {
    _jeda?.cancel();
    _cari.dispose();
    super.dispose();
  }

  void _muat() => setState(() => _data = cariPengguna(_cari.text.trim()));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: tautikaInk,
        elevation: 0,
        title: const Text('Cari Mahasiswa',
            style: TextStyle(fontWeight: FontWeight.bold, color: tautikaInk)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _cari,
              onChanged: (_) {
                _jeda?.cancel();
                _jeda = Timer(const Duration(milliseconds: 400), _muat);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama atau username',
                prefixIcon: const Icon(Icons.search_rounded, color: tautikaBlue),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: const BorderSide(color: tautikaBorder),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _data,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError) {
                    return Center(child: Text(pesanError(snap.error!)));
                  }
                  final list = snap.data ?? [];
                  if (list.isEmpty) {
                    return const Center(
                      child: Text('Pengguna tidak ditemukan.',
                          style: TextStyle(color: tautikaMuted)),
                    );
                  }
                  return ListView(
                    children: [
                      for (final u in list)
                        BarisPengguna(key: ValueKey(u['user_id']), data: u),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
