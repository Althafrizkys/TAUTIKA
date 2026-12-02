import 'package:flutter/material.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/post_service.dart';

class UploadTaskPage extends StatefulWidget {
  const UploadTaskPage({super.key});

  @override
  State<UploadTaskPage> createState() => _UploadTaskPageState();
}

class _UploadTaskPageState extends State<UploadTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _courseController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _visibility = 'publik';
  String? _classId;
  List<Map<String, dynamic>> _kelas = [];
  FilePilihan? _file;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _muatKelas();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _muatKelas() async {
    try {
      final data = await db.rpc('kelas_saya');
      if (!mounted) return;
      setState(() {
        _kelas = (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    } catch (_) {}
  }

  Future<void> _pilihFile() async {
    final f = await pilihFile();
    if (f == null) return;
    if (f.bytes.length > 20 * 1024 * 1024) {
      if (mounted) tampilPesan(context, 'Ukuran file maksimal 20 MB');
      return;
    }
    setState(() => _file = f);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_visibility == 'kelas' && _classId == null) {
      tampilPesan(context, 'Pilih kelas tujuan terlebih dahulu');
      return;
    }
    setState(() => _menyimpan = true);
    try {
      String? url;
      if (_file != null) url = await unggahFile('lampiran', _file!);
      await buatPost(
        tipe: 'tugas',
        judul: _titleController.text,
        deskripsi: _descriptionController.text,
        mataKuliah: _courseController.text,
        visibilitas: _visibility,
        classId: _classId,
        lampiranUrl: url,
        lampiranNama: _file?.nama,
      );
      tandaiBerubah();
      if (!mounted) return;
      tampilPesan(context, 'Tugas "${_titleController.text.trim()}" berhasil diposting');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upload Tugas')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Informasi Tugas',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 18),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul tugas',
                hintText: 'Contoh: Rancangan UI aplikasi',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  value == null || value.trim().isEmpty ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _courseController,
              decoration: const InputDecoration(
                labelText: 'Mata kuliah',
                hintText: 'Contoh: Pemrograman Berbasis Mobile',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Mata kuliah wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Deskripsi',
                hintText: 'Jelaskan singkat isi tugas',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pilihFile,
              icon: const Icon(Icons.attach_file),
              label: const Text('Pilih File'),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _file?.nama ?? 'Belum ada file dipilih (opsional, maks 20 MB)',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Visibilitas', style: TextStyle(fontWeight: FontWeight.bold)),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Publik'),
              subtitle: const Text('Dapat dilihat semua pengguna'),
              value: 'publik',
              groupValue: _visibility,
              onChanged: (v) => setState(() => _visibility = v!),
            ),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kelas'),
              subtitle: const Text('Hanya dapat dilihat anggota kelas yang dipilih'),
              value: 'kelas',
              groupValue: _visibility,
              onChanged: (v) => setState(() => _visibility = v!),
            ),
            if (_visibility == 'kelas')
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 6),
                child: _kelas.isEmpty
                    ? const Text(
                        'Kamu belum bergabung ke kelas mana pun. Gabung kelas dulu di tab Kelas.',
                        style: TextStyle(color: Colors.grey),
                      )
                    : DropdownButtonFormField<String>(
                        initialValue: _classId,
                        decoration: const InputDecoration(
                          labelText: 'Pilih kelas',
                          border: OutlineInputBorder(),
                        ),
                        items: _kelas
                            .map((k) => DropdownMenuItem<String>(
                                  value: k['kelas_id'] as String,
                                  child: Text(k['kelas_nama'] as String,
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _classId = v),
                      ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _menyimpan ? null : _submit,
              child: _menyimpan
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Posting Tugas'),
            ),
          ],
        ),
      ),
    );
  }
}
