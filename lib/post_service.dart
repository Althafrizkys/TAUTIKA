import 'helpers.dart';
import 'models/post.dart';

/// Ambil daftar postingan (beranda, pencarian, profil, tersimpan).
Future<List<Post>> ambilPosts({
  String? tipe,
  String? cari,
  String? userId,
  bool simpan = false,
}) async {
  final data = await db.rpc('feed_posts', params: {
    'p_tipe': tipe,
    'p_cari': cari,
    'p_user': userId,
    'p_simpan': simpan,
  });
  return (data as List)
      .map((e) => Post.fromMap(Map<String, dynamic>.from(e as Map)))
      .toList();
}

Future<Post?> ambilPost(String id) async {
  final data = await db.rpc('feed_posts', params: {'p_post': id});
  final list = data as List;
  if (list.isEmpty) return null;
  return Post.fromMap(Map<String, dynamic>.from(list.first as Map));
}

Future<void> aturLike(String postId, bool suka) async {
  final uid = db.auth.currentUser!.id;
  if (suka) {
    await db.from('likes').upsert(
      {'post_id': postId, 'user_id': uid},
      onConflict: 'post_id,user_id',
      ignoreDuplicates: true,
    );
  } else {
    await db.from('likes').delete().eq('post_id', postId).eq('user_id', uid);
  }
}

Future<void> aturSimpan(String postId, bool simpan) async {
  final uid = db.auth.currentUser!.id;
  if (simpan) {
    await db.from('bookmarks').upsert(
      {'post_id': postId, 'user_id': uid},
      onConflict: 'post_id,user_id',
      ignoreDuplicates: true,
    );
  } else {
    await db
        .from('bookmarks')
        .delete()
        .eq('post_id', postId)
        .eq('user_id', uid);
  }
}

Future<List<Map<String, dynamic>>> ambilKomentar(String postId) async {
  final data = await db.rpc('komentar_post', params: {'p_post': postId});
  return (data as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

Future<void> kirimKomentar(String postId, String isi) async {
  await db.from('comments').insert({
    'post_id': postId,
    'user_id': db.auth.currentUser!.id,
    'isi': isi.trim(),
  });
}

Future<void> hapusKomentar(String komentarId) async {
  await db.from('comments').delete().eq('id', komentarId);
}

Future<void> hapusPost(String postId) async {
  await db.from('posts').delete().eq('id', postId);
}

/// Simpan postingan baru dan kembalikan id-nya.
Future<String> buatPost({
  required String tipe,
  required String judul,
  required String deskripsi,
  String? mataKuliah,
  String visibilitas = 'publik',
  String? classId,
  String? lampiranUrl,
  String? lampiranNama,
}) async {
  final row = await db
      .from('posts')
      .insert({
        'user_id': db.auth.currentUser!.id,
        'tipe': tipe,
        'judul': judul.trim(),
        'deskripsi': deskripsi.trim(),
        'mata_kuliah': (mataKuliah == null || mataKuliah.trim().isEmpty)
            ? null
            : mataKuliah.trim(),
        'visibilitas': visibilitas,
        'class_id': visibilitas == 'kelas' ? classId : null,
        'lampiran_url': lampiranUrl,
        'lampiran_nama': lampiranNama,
      })
      .select('id')
      .single();
  return row['id'] as String;
}
