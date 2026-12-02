import 'helpers.dart';

List<Map<String, dynamic>> _daftar(dynamic data) =>
    (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

Future<List<Map<String, dynamic>>> ambilItemKelas(String classId) async =>
    _daftar(await db.rpc('item_kelas', params: {'p_class': classId}));

Future<void> buatItemKelas({
  required String classId,
  required String tipe,
  required String judul,
  required String deskripsi,
  DateTime? deadline,
  String? lampiranUrl,
  String? lampiranNama,
}) async {
  await db.from('class_items').insert({
    'class_id': classId,
    'tipe': tipe,
    'judul': judul.trim(),
    'deskripsi': deskripsi.trim(),
    'deadline': deadline?.toUtc().toIso8601String(),
    'lampiran_url': lampiranUrl,
    'lampiran_nama': lampiranNama,
    'created_by': db.auth.currentUser!.id,
  });
}

Future<void> hapusItemKelas(String itemId) async {
  await db.from('class_items').delete().eq('id', itemId);
}

Future<void> kumpulTugas(String itemId, String catatan,
    {String? url, String? nama}) async {
  await db.rpc('kumpul_tugas', params: {
    'p_item': itemId,
    'p_catatan': catatan,
    'p_url': url,
    'p_nama': nama,
  });
}

Future<Map<String, dynamic>?> pengumpulanSaya(String itemId) async {
  final l = _daftar(await db.rpc('pengumpulan_saya', params: {'p_item': itemId}));
  return l.isEmpty ? null : l.first;
}

Future<List<Map<String, dynamic>>> kumpulanTugas(String itemId) async =>
    _daftar(await db.rpc('kumpulan_tugas', params: {'p_item': itemId}));

Future<void> beriNilai(String subId, int nilai, String feedback) async {
  await db.rpc('beri_nilai', params: {
    'p_sub': subId,
    'p_nilai': nilai,
    'p_feedback': feedback,
  });
}

/// Materi & tugas dari semua kelas yang diikuti (atau satu item jika [itemId] diisi).
Future<List<Map<String, dynamic>>> ambilItemSaya({String? itemId, int limit = 50}) async =>
    _daftar(await db.rpc('item_kelas_saya', params: {'p_item': itemId, 'p_limit': limit}));
