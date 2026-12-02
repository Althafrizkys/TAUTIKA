import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'class_service.dart';
import 'helpers.dart';
import 'pages/classes.dart';

/// Detail materi / tugas di dalam kelas.
/// Mahasiswa: kumpulkan tugas & lihat nilai. Dosen: lihat pengumpulan & beri nilai.
class ClassItemDetailPage extends StatefulWidget {
  const ClassItemDetailPage({super.key, required this.item, required this.sayaDosen});

  final Map<String, dynamic> item;
  final bool sayaDosen;

  @override
  State<ClassItemDetailPage> createState() => _ClassItemDetailPageState();
}

class _ClassItemDetailPageState extends State<ClassItemDetailPage> {
  final _catatan = TextEditingController();
  FilePilihan? _file;
  Map<String, dynamic>? _saya;
  List<Map<String, dynamic>> _kumpulan = [];
  bool _memuat = true;
  bool _mengirim = false;

  bool get _tugas => widget.item['tipe'] == 'tugas';
  String get _itemId => widget.item['item_id'] as String;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      if (_tugas) {
        if (widget.sayaDosen) {
          _kumpulan = await kumpulanTugas(_itemId);
        } else {
          _saya = await pengumpulanSaya(_itemId);
          _catatan.text = (_saya?['catatan'] ?? '') as String;
        }
      }
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
    if (mounted) setState(() => _memuat = false);
  }

  Future<void> _buka(String? url) async {
    if (url == null) return;
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) tampilPesan(context, 'File tidak bisa dibuka');
  }

  Future<void> _kumpul() async {
    if (_catatan.text.trim().isEmpty && _file == null && _saya?['lampiran_url'] == null) {
      tampilPesan(context, 'Isi catatan atau lampirkan file');
      return;
    }
    setState(() => _mengirim = true);
    try {
      String? url = _saya?['lampiran_url'] as String?;
      String? nama = _saya?['lampiran_nama'] as String?;
      if (_file != null) {
        url = await unggahFile('lampiran', _file!);
        nama = _file!.nama;
      }
      await kumpulTugas(_itemId, _catatan.text, url: url, nama: nama);
      _file = null;
      await _muat();
      tandaiBerubah();
      if (mounted) tampilPesan(context, 'Tugas berhasil dikumpulkan');
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  Future<void> _nilai(Map<String, dynamic> s) async {
    final nilai = TextEditingController(text: s['nilai']?.toString() ?? '');
    final fb = TextEditingController(text: (s['feedback'] ?? '') as String);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nilai ${s['nama']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nilai,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nilai (0-100)'),
            ),
            TextField(
              controller: fb,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Feedback (opsional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    final n = int.tryParse(nilai.text.trim());
    final feedback = fb.text;
    nilai.dispose();
    fb.dispose();
    if (ok != true) return;
    if (n == null || n < 0 || n > 100) {
      if (mounted) tampilPesan(context, 'Nilai harus angka 0 - 100');
      return;
    }
    try {
      await beriNilai(s['sub_id'] as String, n, feedback);
      tandaiBerubah();
      await _muat();
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
  }

  Future<void> _hapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_tugas ? 'Hapus tugas?' : 'Hapus materi?'),
        content: Text(_tugas
            ? 'Semua pengumpulan dan nilai mahasiswa untuk tugas ini ikut terhapus.'
            : 'Materi ini akan dihapus dari kelas.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;
    try {
      await hapusItemKelas(_itemId);
      tandaiBerubah();
      if (!mounted) return;
      tampilPesan(context, 'Berhasil dihapus');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final it = widget.item;
    final deadline = it['deadline'] as String?;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(_tugas ? 'Detail Tugas' : 'Detail Materi',
            style: const TextStyle(color: tautikaInk, fontWeight: FontWeight.w800)),
        iconTheme: const IconThemeData(color: tautikaInk),
        actions: [
          if (widget.sayaDosen)
            IconButton(
              tooltip: 'Hapus',
              onPressed: _hapus,
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(it['judul'] as String,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: tautikaInk)),
          const SizedBox(height: 6),
          if (it['kelas_nama'] != null)
            Text('Kelas ${it['kelas_nama']}',
                style: const TextStyle(color: tautikaBlue, fontWeight: FontWeight.w600)),
          Text('Diposting ${tanggalIndo(it['created_at'] as String?)}',
              style: const TextStyle(color: tautikaMuted, fontSize: 12)),
          if (deadline != null) ...[
            const SizedBox(height: 4),
            Text('Deadline: ${tanggalIndo(deadline, denganJam: true)}',
                style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
          ],
          if ((it['deskripsi'] as String).isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(it['deskripsi'] as String, style: const TextStyle(height: 1.6)),
          ],
          if (it['lampiran_url'] != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () => _buka(it['lampiran_url'] as String),
              icon: const Icon(Icons.attach_file_rounded),
              label: Text((it['lampiran_nama'] ?? 'Lampiran') as String,
                  overflow: TextOverflow.ellipsis),
            ),
          ],
          const SizedBox(height: 22),
          if (_memuat)
            const Center(child: CircularProgressIndicator())
          else if (_tugas)
            widget.sayaDosen ? _bagianDosen() : _bagianMahasiswa(),
        ],
      ),
    );
  }

  Widget _bagianMahasiswa() {
    final s = _saya;
    final dinilai = s?['nilai'] != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pengumpulanmu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (s != null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: tautikaPaleBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dikumpulkan ${tanggalIndo(s['created_at'] as String?, denganJam: true)}'
                  '${s['terlambat'] == true ? ' (terlambat)' : ''}',
                  style: TextStyle(
                      color: s['terlambat'] == true ? Colors.red : tautikaInk,
                      fontWeight: FontWeight.w600),
                ),
                if (s['lampiran_url'] != null)
                  TextButton.icon(
                    onPressed: () => _buka(s['lampiran_url'] as String),
                    icon: const Icon(Icons.attach_file_rounded, size: 18),
                    label: Text((s['lampiran_nama'] ?? 'Lampiran') as String),
                  ),
                if (dinilai) ...[
                  const SizedBox(height: 6),
                  Text('Nilai: ${s['nilai']}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold, color: tautikaBlue)),
                  if (s['feedback'] != null) Text('Feedback: ${s['feedback']}'),
                ] else
                  const Text('Belum dinilai', style: TextStyle(color: tautikaMuted)),
              ],
            ),
          ),
        if (!dinilai) ...[
          TextField(
            controller: _catatan,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: 'Catatan untuk dosen', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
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
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(_file?.nama ?? 'Pilih file jawaban'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _mengirim ? null : _kumpul,
            child: _mengirim
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(s == null ? 'Kumpulkan Tugas' : 'Kumpulkan Ulang'),
          ),
        ],
      ],
    );
  }

  Widget _bagianDosen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Pengumpulan (${_kumpulan.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (_kumpulan.isEmpty)
          const Text('Belum ada mahasiswa yang mengumpulkan.',
              style: TextStyle(color: tautikaMuted)),
        for (final s in _kumpulan)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5ECF7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('${s['nama']} (${s['nim'] ?? '-'})',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    if (s['terlambat'] == true)
                      const Text('Terlambat',
                          style: TextStyle(color: Colors.red, fontSize: 12)),
                  ],
                ),
                if ((s['catatan'] as String).isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(s['catatan'] as String),
                ],
                if (s['lampiran_url'] != null)
                  TextButton.icon(
                    onPressed: () => _buka(s['lampiran_url'] as String),
                    icon: const Icon(Icons.attach_file_rounded, size: 18),
                    label: Text((s['lampiran_nama'] ?? 'Lampiran') as String),
                  ),
                Row(
                  children: [
                    Text(s['nilai'] == null ? 'Belum dinilai' : 'Nilai: ${s['nilai']}',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: s['nilai'] == null ? tautikaMuted : tautikaBlue)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _nilai(s),
                      child: Text(s['nilai'] == null ? 'Beri nilai' : 'Ubah nilai'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
