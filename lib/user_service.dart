import 'helpers.dart';

List<Map<String, dynamic>> _daftar(dynamic data) =>
    (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

Future<Map<String, dynamic>?> profilStatistik(String userId) async {
  final l = _daftar(await db.rpc('profil_statistik', params: {'p_user': userId}));
  return l.isEmpty ? null : l.first;
}

/// jenis: 'pengikut' atau 'mengikuti'
Future<List<Map<String, dynamic>>> daftarFollow(String userId, String jenis) async =>
    _daftar(await db.rpc('daftar_follow', params: {'p_user': userId, 'p_jenis': jenis}));

Future<List<Map<String, dynamic>>> cariPengguna(String kata) async =>
    _daftar(await db.rpc('cari_pengguna', params: {'p_cari': kata}));

Future<void> aturFollow(String targetId, bool ikuti) async {
  final me = db.auth.currentUser!.id;
  if (ikuti) {
    await db.from('follows').upsert(
      {'follower_id': me, 'following_id': targetId},
      onConflict: 'follower_id,following_id',
      ignoreDuplicates: true,
    );
  } else {
    await db.from('follows').delete().eq('follower_id', me).eq('following_id', targetId);
  }
}
