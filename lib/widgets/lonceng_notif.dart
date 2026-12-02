import 'package:flutter/material.dart';

import '../app_colors.dart';
import '../helpers.dart';
import '../notification.dart';

/// Ikon lonceng dengan badge jumlah notifikasi yang belum dibaca.
class LoncengNotif extends StatefulWidget {
  const LoncengNotif({super.key, this.warna = tautikaInk});

  final Color warna;

  @override
  State<LoncengNotif> createState() => _LoncengNotifState();
}

class _LoncengNotifState extends State<LoncengNotif> {
  int _jumlah = 0;

  @override
  void initState() {
    super.initState();
    perubahanData.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    perubahanData.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final n = await db.rpc('jumlah_notif_baru');
      if (mounted) setState(() => _jumlah = (n as num).toInt());
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final ada = _jumlah > 0;
    return IconButton(
      tooltip: ada ? '$_jumlah notifikasi baru' : 'Notifikasi',
      onPressed: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotificationsPage()),
        );
        _muat();
      },
      icon: Badge(
        isLabelVisible: ada,
        backgroundColor: Colors.red,
        label: Text(_jumlah > 9 ? '9+' : '$_jumlah'),
        child: Icon(
          ada ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
          color: ada ? tautikaBlue : widget.warna,
          size: 28,
        ),
      ),
    );
  }
}
