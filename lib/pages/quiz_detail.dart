import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/pages/quiz_result.dart';
import 'package:tautika/quiz_service.dart';

/// Halaman mengerjakan kuis: satu soal per layar, timer opsional.
class QuizDetailPage extends StatefulWidget {
  const QuizDetailPage({super.key, required this.postId, required this.judul});

  final String postId;
  final String judul;

  @override
  State<QuizDetailPage> createState() => _QuizDetailPageState();
}

class _QuizDetailPageState extends State<QuizDetailPage> {
  PaketKuis? _paket;
  String? _error;
  List<int> _jawaban = [];
  int _index = 0;
  int _sisaDetik = 0;
  int _terpakai = 0;
  Timer? _timer;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final p = await ambilSoal(widget.postId);
      if (!mounted) return;
      if (p.soal.isEmpty) {
        setState(() => _error = 'Kuis ini belum punya soal.');
        return;
      }
      setState(() {
        _paket = p;
        _jawaban = List.filled(p.soal.length, -1);
        _sisaDetik = (p.durasiMenit ?? 0) * 60;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _terpakai++;
          if (_paket!.durasiMenit != null) {
            _sisaDetik--;
            if (_sisaDetik <= 0) {
              _timer?.cancel();
              _kirim(otomatis: true);
            }
          }
        });
      });
    } catch (e) {
      if (mounted) setState(() => _error = pesanError(e));
    }
  }

  Future<void> _kirim({bool otomatis = false}) async {
    if (_mengirim) return;
    if (!otomatis) {
      final kosong = _jawaban.where((j) => j < 0).length;
      final yakin = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Kumpulkan jawaban?'),
          content: Text(kosong == 0
              ? 'Semua soal sudah dijawab.'
              : '$kosong soal belum dijawab dan akan dihitung salah.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cek lagi')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kumpulkan')),
          ],
        ),
      );
      if (yakin != true) return;
    }
    setState(() => _mengirim = true);
    _timer?.cancel();
    try {
      final hasil = await kirimKuis(widget.postId, _jawaban, _terpakai);
      tandaiBerubah();
      if (!mounted) return;
      if (otomatis) tampilPesan(context, 'Waktu habis, jawaban dikumpulkan otomatis');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => QuizResultPage(
            postId: widget.postId,
            judul: widget.judul,
            hasil: hasil,
            durasiDetik: _terpakai,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _mengirim = false);
      tampilPesan(context, pesanError(e));
    }
  }

  Future<bool> _konfirmasiKeluar() async {
    final keluar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari kuis?'),
        content: const Text('Jawabanmu belum dikumpulkan dan akan hilang.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Lanjut')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Keluar')),
        ],
      ),
    );
    return keluar == true;
  }

  String _format(int detik) {
    final d = detik < 0 ? 0 : detik;
    return '${(d ~/ 60).toString().padLeft(2, '0')}:${(d % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final p = _paket;
    return PopScope(
      canPop: p == null || _mengirim,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _konfirmasiKeluar() && mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.judul, overflow: TextOverflow.ellipsis),
          actions: [
            if (p != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 18),
                      const SizedBox(width: 4),
                      Text(
                        p.durasiMenit == null ? _format(_terpakai) : _format(_sisaDetik),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: p.durasiMenit != null && _sisaDetik < 60
                              ? Colors.red
                              : tautikaInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        body: _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              )
            : p == null
                ? const Center(child: CircularProgressIndicator())
                : _isi(p),
      ),
    );
  }

  Widget _isi(PaketKuis p) {
    final soal = p.soal[_index];
    final terakhir = _index == p.soal.length - 1;
    return Column(
      children: [
        LinearProgressIndicator(value: (_index + 1) / p.soal.length),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('Soal ${_index + 1} dari ${p.soal.length}',
                  style: const TextStyle(color: tautikaMuted)),
              const SizedBox(height: 8),
              Text(soal.pertanyaan,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, height: 1.4)),
              const SizedBox(height: 18),
              for (var i = 0; i < soal.opsi.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _jawaban[_index] = i),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _jawaban[_index] == i ? tautikaPaleBlue : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _jawaban[_index] == i ? tautikaBlue : tautikaBorder,
                          width: _jawaban[_index] == i ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor:
                                _jawaban[_index] == i ? tautikaBlue : tautikaBackground,
                            child: Text(
                              String.fromCharCode(65 + i),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: _jawaban[_index] == i ? Colors.white : tautikaMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(soal.opsi[i])),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Row(
              children: [
                if (_index > 0)
                  OutlinedButton(
                    onPressed: () => setState(() => _index--),
                    child: const Text('Sebelumnya'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _mengirim
                      ? null
                      : terakhir
                          ? _kirim
                          : () => setState(() => _index++),
                  child: _mengirim
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(terakhir ? 'Kumpulkan' : 'Selanjutnya'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
