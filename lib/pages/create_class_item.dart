import 'package:flutter/material.dart';
import 'package:tautika/class_service.dart';
import 'package:tautika/helpers.dart';

/// Khusus dosen: buat tugas atau materi untuk salah satu kelas yang diampu.
class CreateClassItemPage extends StatefulWidget {
  const CreateClassItemPage({super.key, required this.tipe});

  /// 'tugas' atau 'materi'
  final String tipe;

  @override
  State<CreateClassItemPage> createState() => _CreateClassItemPageState();
}

class _CreateClassItemPageState extends State<CreateClassItemPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _deskripsi = TextEditingController();

  List<Map<String, dynamic>> _kelas = [];
  bool _memuat = true;
  String? _classId;
  DateTime? _deadline;
  FilePilihan? _file;
  bool _menyimpan = false;

  bool get _tugas => widget.tipe == 'tugas';

  @override
  void initState() {
    super.initState();
    _muatKelas();
  }

  @override
  void dispose() {
    _judul.dispose();
    _deskripsi.dispose();
    super.dispose();
  }

  Future<void> _muatKelas() async {
    try {
      final data = await db.rpc('kelas_saya') as List;
      _kelas = data
          .map((e) => Map<String, dynamic>.from(e as Map))
          .where((k) => k['saya_dosen'] == true)
          .toList();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
    if (mounted) setState(() => _memuat = false);
  }

  Future<void> _pilihDeadline() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final w = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 23, minute: 59));
    setState(() =>
        _deadline = DateTime(d.year, d.month, d.day, w?.hour ?? 23, w?.minute ?? 59));
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_classId == null) {
      tampilPesan(context, 'Pilih kelas terlebih dahulu');
      return;
    }
    setState(() => _menyimpan = true);
    try {
      String? url;
      if (_file != null) url = await unggahFile('lampiran', _file!);
      await buatItemKelas(
        classId: _classId!,
        tipe: widget.tipe,
        judul: _judul.text,
        deskripsi: _deskripsi.text,
        deadline: _tugas ? _deadline : null,
        lampiranUrl: url,
        lampiranNama: _file?.nama,
      );
      tandaiBerubah();
      if (!mounted) return;
      tampilPesan(context, _tugas ? 'Tugas kelas berhasil dibuat' : 'Materi berhasil dibagikan');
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
      appBar: AppBar(title: Text(_tugas ? 'Buat Tugas Kelas' : 'Bagikan Materi')),
      body: _memuat
          ? const Center(child: CircularProgressIndicator())
          : _kelas.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Kamu belum punya kelas.\nBuat kelas dulu di tab Kelas.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _classId,
                        decoration: const InputDecoration(
                            labelText: 'Kelas tujuan', border: OutlineInputBorder()),
                        items: _kelas
                            .map((k) => DropdownMenuItem<String>(
                                  value: k['kelas_id'] as String,
                                  child: Text(k['kelas_nama'] as String,
                                      overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _classId = v),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _judul,
                        decoration: InputDecoration(
                          labelText: _tugas ? 'Judul tugas' : 'Judul materi',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _deskripsi,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: _tugas ? 'Instruksi pengerjaan' : 'Deskripsi',
                          border: const OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                      if (_tugas) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _pilihDeadline,
                          icon: const Icon(Icons.event_rounded),
                          label: Text(_deadline == null
                              ? 'Atur deadline (opsional)'
                              : 'Deadline: ${tanggalIndo(_deadline!.toIso8601String(), denganJam: true)}'),
                        ),
                      ],
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final f = await pilihFile();
                          if (f == null) return;
                          if (f.bytes.length > 20 * 1024 * 1024) {
                            if (mounted) tampilPesan(context, 'Ukuran file maksimal 20 MB');
                            return;
                          }
                          setState(() => _file = f);
                        },
                        icon: const Icon(Icons.attach_file),
                        label: Text(_file?.nama ?? 'Lampirkan file (opsional)'),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _menyimpan ? null : _simpan,
                        child: _menyimpan
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Text(_tugas ? 'Terbitkan Tugas' : 'Bagikan Materi'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
