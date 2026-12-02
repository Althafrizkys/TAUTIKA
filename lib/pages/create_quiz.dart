import 'package:flutter/material.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/quiz_service.dart';

class _SoalForm {
  final pertanyaan = TextEditingController();
  final opsi = List.generate(4, (_) => TextEditingController());
  int benar = 0;

  void dispose() {
    pertanyaan.dispose();
    for (final c in opsi) {
      c.dispose();
    }
  }
}

class CreateQuizPage extends StatefulWidget {
  const CreateQuizPage({super.key});

  @override
  State<CreateQuizPage> createState() => _CreateQuizPageState();
}

class _CreateQuizPageState extends State<CreateQuizPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _mk = TextEditingController();
  final _deskripsi = TextEditingController();
  final _durasi = TextEditingController();
  final List<_SoalForm> _soal = [_SoalForm()];

  String _visibilitas = 'publik';
  String? _classId;
  List<Map<String, dynamic>> _kelas = [];
  bool _menyimpan = false;
  bool _dosen = false;

  @override
  void initState() {
    super.initState();
    _muatKelas();
  }

  @override
  void dispose() {
    _judul.dispose();
    _mk.dispose();
    _deskripsi.dispose();
    _durasi.dispose();
    for (final s in _soal) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _muatKelas() async {
    try {
      final data = await db.rpc('kelas_saya');
      final uid = db.auth.currentUser?.id;
      final p = uid == null
          ? null
          : await db.from('profiles').select('role').eq('id', uid).maybeSingle();
      if (!mounted) return;
      final dosen = p?['role'] == 'dosen';
      setState(() {
        _dosen = dosen;
        if (dosen) _visibilitas = 'kelas';
        _kelas = (data as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .where((k) => !dosen || k['saya_dosen'] == true)
            .toList();
      });
    } catch (_) {}
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_visibilitas == 'kelas' && _classId == null) {
      tampilPesan(context, 'Pilih kelas tujuan terlebih dahulu');
      return;
    }
    setState(() => _menyimpan = true);
    try {
      await buatKuis(
        judul: _judul.text,
        deskripsi: _deskripsi.text,
        mataKuliah: _mk.text,
        visibilitas: _visibilitas,
        classId: _classId,
        durasiMenit: int.tryParse(_durasi.text.trim()),
        soal: [
          for (final s in _soal)
            {
              'pertanyaan': s.pertanyaan.text.trim(),
              'opsi': s.opsi.map((c) => c.text.trim()).toList(),
              'benar': s.benar,
            }
        ],
      );
      tandaiBerubah();
      if (!mounted) return;
      tampilPesan(context, 'Kuis "${_judul.text.trim()}" berhasil diposting');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  String? _wajib(String? v, String label) =>
      v == null || v.trim().isEmpty ? '$label wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_dosen ? 'Buat Kuis Kelas' : 'Buat Kuis Latihan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Informasi Kuis',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _judul,
              decoration: const InputDecoration(
                  labelText: 'Judul kuis', border: OutlineInputBorder()),
              validator: (v) => _wajib(v, 'Judul'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _mk,
              decoration: const InputDecoration(
                  labelText: 'Mata kuliah', border: OutlineInputBorder()),
              validator: (v) => _wajib(v, 'Mata kuliah'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _deskripsi,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Deskripsi (opsional)',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _durasi,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Batas waktu (menit, kosongkan jika tanpa batas)',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return _dosen ? 'Kuis kelas wajib punya batas waktu' : null;
                }
                final n = int.tryParse(v.trim());
                return n == null || n < 1 || n > 180 ? 'Isi 1 - 180 menit' : null;
              },
            ),
            const SizedBox(height: 20),
            if (!_dosen) ...[
            const Text('Visibilitas', style: TextStyle(fontWeight: FontWeight.bold)),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Publik'),
              value: 'publik',
              groupValue: _visibilitas,
              onChanged: (v) => setState(() => _visibilitas = v!),
            ),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kelas'),
              subtitle: const Text('Hanya anggota kelas yang dipilih'),
              value: 'kelas',
              groupValue: _visibilitas,
              onChanged: (v) => setState(() => _visibilitas = v!),
            ),
            ] else
              const Text('Kuis ini hanya untuk mahasiswa di kelas yang kamu pilih.',
                  style: TextStyle(color: Colors.grey)),
            if (_visibilitas == 'kelas')
              _kelas.isEmpty
                  ? const Text('Kamu belum bergabung ke kelas mana pun.',
                      style: TextStyle(color: Colors.grey))
                  : DropdownButtonFormField<String>(
                      initialValue: _classId,
                      decoration: const InputDecoration(
                          labelText: 'Pilih kelas', border: OutlineInputBorder()),
                      items: _kelas
                          .map((k) => DropdownMenuItem<String>(
                                value: k['kelas_id'] as String,
                                child: Text(k['kelas_nama'] as String,
                                    overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _classId = v),
                    ),
            const SizedBox(height: 22),
            Text('Soal (${_soal.length})',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (var i = 0; i < _soal.length; i++) _kartuSoal(i),
            OutlinedButton.icon(
              onPressed: () => setState(() => _soal.add(_SoalForm())),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Soal'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _menyimpan ? null : _simpan,
              child: _menyimpan
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Posting Kuis'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuSoal(int i) {
    final s = _soal[i];
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Soal ${i + 1}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                if (_soal.length > 1)
                  IconButton(
                    tooltip: 'Hapus soal',
                    onPressed: () => setState(() => _soal.removeAt(i).dispose()),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
              ],
            ),
            TextFormField(
              controller: s.pertanyaan,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Pertanyaan', border: OutlineInputBorder()),
              validator: (v) => _wajib(v, 'Pertanyaan'),
            ),
            const SizedBox(height: 10),
            const Text('Pilihan jawaban (pilih yang benar)',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            for (var j = 0; j < 4; j++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Radio<int>(
                      value: j,
                      groupValue: s.benar,
                      onChanged: (v) => setState(() => s.benar = v!),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: s.opsi[j],
                        decoration: InputDecoration(
                          labelText: 'Opsi ${String.fromCharCode(65 + j)}',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => _wajib(v, 'Opsi ${String.fromCharCode(65 + j)}'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
