import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/pages/followers.dart';
import 'package:tautika/pages/following.dart';
import 'package:tautika/user_service.dart';
import 'package:tautika/widgets/postingan_profil.dart';

/// Profil pengguna lain: statistik, tombol ikuti, dan postingannya.
class OtherProfilePage extends StatefulWidget {
  const OtherProfilePage({super.key, required this.userId});

  final String userId;

  @override
  State<OtherProfilePage> createState() => _OtherProfilePageState();
}

class _OtherProfilePageState extends State<OtherProfilePage> {
  Map<String, dynamic>? _p;
  String? _error;
  bool _proses = false;

  bool get _saya => widget.userId == db.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final p = await profilStatistik(widget.userId);
      if (!mounted) return;
      setState(() {
        _p = p;
        _error = p == null ? 'Profil tidak ditemukan' : null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = pesanError(e));
    }
  }

  Future<void> _toggle() async {
    final p = _p!;
    final target = p['saya_mengikuti'] != true;
    setState(() => _proses = true);
    try {
      await aturFollow(widget.userId, target);
      tandaiBerubah();
      await _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  Widget _stat(String nilai, String label, [VoidCallback? onTap]) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            children: [
              Text(nilai,
                  style: const TextStyle(
                      fontSize: 19, fontWeight: FontWeight.bold, color: tautikaInk)),
              Text(label, style: const TextStyle(color: tautikaMuted, fontSize: 12)),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: tautikaInk,
        elevation: 0,
        title: Text(p == null ? 'Profil' : '${p['nama']}',
            style: const TextStyle(fontWeight: FontWeight.bold, color: tautikaInk)),
      ),
      body: p == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Text(_error!, style: const TextStyle(color: tautikaMuted)))
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        AvatarBulat(
                            url: p['avatar_url'] as String?,
                            nama: p['nama'] as String?,
                            ukuran: 84),
                        const SizedBox(height: 12),
                        Text('${p['nama']}',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        if (p['username'] != null)
                          Text('@${p['username']}',
                              style: const TextStyle(color: tautikaMuted)),
                        const SizedBox(height: 4),
                        Text(
                          '${p['jurusan'] ?? 'Informatika'} • ${p['role'] == 'dosen' ? 'Dosen' : 'Mahasiswa'}',
                          style: const TextStyle(color: tautikaMuted, fontSize: 12),
                        ),
                        if ((p['bio'] as String?)?.isNotEmpty ?? false) ...[
                          const SizedBox(height: 10),
                          Text('${p['bio']}', textAlign: TextAlign.center),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _stat('${p['postingan']}', 'Postingan'),
                            _stat('${p['pengikut']}', 'Pengikut', () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => FollowersPage(userId: widget.userId)));
                              _muat();
                            }),
                            _stat('${p['mengikuti']}', 'Mengikuti', () async {
                              await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => FollowingPage(userId: widget.userId)));
                              _muat();
                            }),
                          ],
                        ),
                        if (!_saya) ...[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: p['saya_mengikuti'] == true
                                ? OutlinedButton(
                                    onPressed: _proses ? null : _toggle,
                                    child: const Text('Mengikuti'))
                                : FilledButton(
                                    onPressed: _proses ? null : _toggle,
                                    child: const Text('Ikuti')),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  PostinganProfil(userId: widget.userId, milikSendiri: false),
                ],
              ),
            ),
    );
  }
}
