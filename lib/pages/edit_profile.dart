import 'package:flutter/material.dart';

import '../app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _namaC = TextEditingController();
  final _usernameC = TextEditingController();
  final _jurusanC = TextEditingController();
  final _bioC = TextEditingController();

  String? _avatarUrl;
  FilePilihan? _fotoBaru;
  bool _memuat = true;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _namaC.dispose();
    _usernameC.dispose();
    _jurusanC.dispose();
    _bioC.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final p = await db
          .from('profiles')
          .select()
          .eq('id', db.auth.currentUser!.id)
          .single();
      _namaC.text = (p['nama'] ?? '') as String;
      _usernameC.text = (p['username'] ?? '') as String;
      _jurusanC.text = (p['jurusan'] ?? '') as String;
      _bioC.text = (p['bio'] ?? '') as String;
      _avatarUrl = p['avatar_url'] as String?;
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
    if (mounted) setState(() => _memuat = false);
  }

  Future<void> _gantiFoto() async {
    final f = await pilihFile(hanyaGambar: true);
    if (f == null) return;
    if (f.bytes.length > 3 * 1024 * 1024) {
      if (mounted) tampilPesan(context, 'Ukuran foto maksimal 3 MB');
      return;
    }
    setState(() => _fotoBaru = f);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);
    try {
      var url = _avatarUrl;
      if (_fotoBaru != null) {
        url = await unggahFile('avatars', _fotoBaru!);
      }
      await db.from('profiles').update({
        'nama': _namaC.text.trim(),
        'username': _usernameC.text.trim().toLowerCase().replaceAll('@', ''),
        'jurusan': _jurusanC.text.trim(),
        'bio': _bioC.text.trim(),
        'avatar_url': url,
      }).eq('id', db.auth.currentUser!.id);

      if (!mounted) return;
      tampilPesan(context, 'Profil berhasil disimpan');
      Navigator.pop(context, true);
    } catch (e) {
      final dobel = e is PostgrestException && e.code == '23505';
      if (mounted) {
        tampilPesan(context, dobel ? 'Username sudah dipakai' : pesanError(e));
      }
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  Widget _foto() {
    if (_fotoBaru != null) {
      return ClipOval(
        child: Image.memory(_fotoBaru!.bytes, width: 86, height: 86, fit: BoxFit.cover),
      );
    }
    return AvatarBulat(url: _avatarUrl, nama: _namaC.text, ukuran: 86);
  }

  InputDecoration _dekor(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: tautikaBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: tautikaBorder),
        ),
      );

  Widget _field(String label, TextEditingController c,
      {String? hint, int maxLines = 1, String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: tautikaInk)),
          const SizedBox(height: 7),
          TextFormField(
            controller: c,
            maxLines: maxLines,
            decoration: _dekor(hint ?? label),
            validator: validator,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tautikaBackground,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: tautikaInk,
        elevation: 0,
        title: const Text('Edit Profile',
            style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: tautikaBorder, width: 2),
                      ),
                      child: _foto(),
                    ),
                    TextButton(
                      onPressed: _gantiFoto,
                      child: const Text('Ganti Foto',
                          style: TextStyle(
                              color: tautikaBlue, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 12),
                    _field('Nama', _namaC, validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Nama wajib diisi';
                      return null;
                    }),
                    _field('Username', _usernameC,
                        hint: 'contoh: althaf_rizky', validator: (v) {
                      final s = (v ?? '').trim().toLowerCase().replaceAll('@', '');
                      if (!RegExp(r'^[a-z0-9_.]{3,20}$').hasMatch(s)) {
                        return '3-20 karakter: huruf, angka, titik, underscore';
                      }
                      return null;
                    }),
                    _field('Jurusan', _jurusanC),
                    _field('Bio', _bioC, maxLines: 3, hint: 'Ceritakan sedikit tentang dirimu'),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: tautikaBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _menyimpan ? null : _simpan,
                        child: _menyimpan
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Text('Simpan Profil'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
