import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../helpers.dart';
import '../pages/other_profile.dart';
import '../user_service.dart';

/// Satu baris pengguna dengan tombol Ikuti / Mengikuti.
class BarisPengguna extends StatefulWidget {
  const BarisPengguna({super.key, required this.data, this.onKembali});

  final Map<String, dynamic> data;
  final VoidCallback? onKembali;

  @override
  State<BarisPengguna> createState() => _BarisPenggunaState();
}

class _BarisPenggunaState extends State<BarisPengguna> {
  late bool _ikuti = widget.data['saya_mengikuti'] == true;
  bool _proses = false;

  String get _id => widget.data['user_id'] as String;

  Future<void> _toggle() async {
    setState(() => _proses = true);
    final target = !_ikuti;
    try {
      await aturFollow(_id, target);
      tandaiBerubah();
      if (mounted) setState(() => _ikuti = target);
    } catch (e) {
      if (mounted) tampilPesan(context, pesanError(e));
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final saya = _id == db.auth.currentUser?.id;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: tautikaBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OtherProfilePage(userId: _id)),
                );
                widget.onKembali?.call();
              },
              child: Row(
                children: [
                  AvatarBulat(
                      url: d['avatar_url'] as String?,
                      nama: d['nama'] as String?,
                      ukuran: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${d['nama']}',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: tautikaInk, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (d['username'] != null) '@${d['username']}',
                            if (d['jurusan'] != null) '${d['jurusan']}',
                          ].join(' • '),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: tautikaMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!saya)
            _ikuti
                ? OutlinedButton(
                    onPressed: _proses ? null : _toggle, child: const Text('Mengikuti'))
                : FilledButton(
                    onPressed: _proses ? null : _toggle, child: const Text('Ikuti')),
        ],
      ),
    );
  }
}
