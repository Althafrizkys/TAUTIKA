import 'helpers.dart';

class SoalKuis {
  SoalKuis(this.urutan, this.pertanyaan, this.opsi);
  final int urutan;
  final String pertanyaan;
  final List<String> opsi;
}

class PaketKuis {
  PaketKuis(this.durasiMenit, this.soal);
  final int? durasiMenit;
  final List<SoalKuis> soal;
}

/// Soal dibuat sebagai list map: {pertanyaan, opsi:[...], benar:int}
Future<String> buatKuis({
  required String judul,
  required String deskripsi,
  required String mataKuliah,
  required String visibilitas,
  String? classId,
  int? durasiMenit,
  required List<Map<String, dynamic>> soal,
}) async {
  final id = await db.rpc('buat_kuis', params: {
    'p_judul': judul.trim(),
    'p_deskripsi': deskripsi.trim(),
    'p_mk': mataKuliah.trim(),
    'p_visibilitas': visibilitas,
    'p_class': visibilitas == 'kelas' ? classId : null,
    'p_durasi': durasiMenit ?? 0,
    'p_soal': soal,
  });
  return id as String;
}

Future<PaketKuis> ambilSoal(String postId) async {
  final data = await db.rpc('soal_kuis', params: {'p_post': postId}) as List;
  int? durasi;
  final soal = <SoalKuis>[];
  for (final e in data) {
    final m = Map<String, dynamic>.from(e as Map);
    durasi = m['durasi'] as int?;
    soal.add(SoalKuis(
      m['urutan'] as int,
      m['pertanyaan'] as String,
      (m['opsi'] as List).map((o) => o.toString()).toList(),
    ));
  }
  return PaketKuis(durasi, soal);
}

Future<Map<String, dynamic>> kirimKuis(
    String postId, List<int> jawaban, int durasiDetik) async {
  final r = await db.rpc('kirim_kuis', params: {
    'p_post': postId,
    'p_jawaban': jawaban,
    'p_durasi': durasiDetik,
  });
  return Map<String, dynamic>.from(r as Map);
}

Future<List<Map<String, dynamic>>> ambilLeaderboard(String postId) async {
  final data = await db.rpc('leaderboard_kuis', params: {'p_post': postId}) as List;
  return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

Future<List<Map<String, dynamic>>> riwayatKuisSaya() async {
  final data = await db.rpc('riwayat_kuis_saya') as List;
  return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}
