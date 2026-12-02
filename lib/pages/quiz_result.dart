import 'package:flutter/material.dart';
import 'package:tautika/app_colors.dart';
import 'package:tautika/helpers.dart';
import 'package:tautika/pages/quiz_detail.dart';
import 'package:tautika/quiz_service.dart';

String _durasiTeks(int? detik) {
  if (detik == null) return '-';
  return '${detik ~/ 60}m ${detik % 60}d';
}

/// Hasil kuis + pembahasan per soal.
class QuizResultPage extends StatelessWidget {
  const QuizResultPage({
    super.key,
    required this.postId,
    required this.judul,
    required this.hasil,
    required this.durasiDetik,
  });

  final String postId;
  final String judul;
  final Map<String, dynamic> hasil;
  final int durasiDetik;

  @override
  Widget build(BuildContext context) {
    final skor = hasil['skor'] as int;
    final benar = hasil['benar'] as int;
    final total = hasil['total'] as int;
    final review = (hasil['review'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final warna = skor >= 70 ? Colors.green : (skor >= 50 ? Colors.orange : Colors.red);

    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Kuis')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Text(judul,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 18),
                Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: warna, width: 8),
                  ),
                  alignment: Alignment.center,
                  child: Text('$skor',
                      style: TextStyle(fontSize: 44, fontWeight: FontWeight.bold, color: warna)),
                ),
                const SizedBox(height: 14),
                Text('$benar dari $total soal benar'),
                const SizedBox(height: 4),
                Text('Waktu: ${_durasiTeks(durasiDetik)}',
                    style: const TextStyle(color: tautikaMuted)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => LeaderboardPage(postId: postId, judul: judul)),
                  ),
                  icon: const Icon(Icons.leaderboard_outlined),
                  label: const Text('Peringkat'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                        builder: (_) => QuizDetailPage(postId: postId, judul: judul)),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text('Pembahasan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          for (final r in review) _itemReview(r),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  Widget _itemReview(Map<String, dynamic> r) {
    final opsi = (r['opsi'] as List).map((e) => e.toString()).toList();
    final pilihan = r['pilihan'] as int;
    final kunci = r['benar'] as int;
    final betul = pilihan == kunci;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: betul ? Colors.green : Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(betul ? Icons.check_circle : Icons.cancel,
                  color: betul ? Colors.green : Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${r['urutan']}. ${r['pertanyaan']}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Jawabanmu: ${pilihan < 0 ? '(kosong)' : opsi[pilihan]}',
            style: TextStyle(color: betul ? Colors.green.shade700 : Colors.red.shade700),
          ),
          if (!betul) Text('Jawaban benar: ${opsi[kunci]}'),
        ],
      ),
    );
  }
}

/// Peringkat kuis: skor terbaik tiap peserta.
class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key, required this.postId, required this.judul});

  final String postId;
  final String judul;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peringkat')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ambilLeaderboard(postId),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text(pesanError(snap.error!)));
          }
          final data = snap.data ?? [];
          if (data.isEmpty) {
            return const Center(child: Text('Belum ada yang mengerjakan kuis ini.'));
          }
          final uid = db.auth.currentUser?.id;
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: data.length,
            itemBuilder: (_, i) {
              final d = data[i];
              final saya = d['user_id'] == uid;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: saya ? tautikaPaleBlue : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: saya ? tautikaBlue : tautikaBorder),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AvatarBulat(
                        url: d['avatar_url'] as String?,
                        nama: d['nama'] as String?,
                        ukuran: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${d['nama']}${saya ? ' (kamu)' : ''}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                              '${_durasiTeks(d['durasi_detik'] as int?)} · ${d['jumlah_coba']}x coba',
                              style: const TextStyle(color: tautikaMuted, fontSize: 12)),
                        ],
                      ),
                    ),
                    Text('${d['skor']}',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold, color: tautikaBlue)),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
