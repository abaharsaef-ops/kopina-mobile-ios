import 'dart:async';

import 'package:url_launcher/url_launcher.dart';

import 'tepoki_screen.dart';
import 'complaint_screen.dart';
import 'shopping_screen.dart';
import 'shu_screen.dart';
import 'savings_screen.dart';
import 'rat_screen.dart';
import 'member_card_screen.dart';

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../core/currency_formatter.dart';
import '../models/member_model.dart';
import '../models/member_card_model.dart';
import '../models/menu_model.dart';
import '../services/live_api_service.dart';

class DashboardScreen extends StatefulWidget {
  final MemberModel member;

  const DashboardScreen({super.key, required this.member});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;

  late MemberModel _member;
  MemberModel get member => _member;
  bool _refreshing = false;
  bool _closing = false;
  bool _openingSembako = false;
  bool _stale = false;
  DateTime _lastSuccess = DateTime.now();

  // Foto pribadi hanya berada di memori selama sesi aktif.
  ImageProvider<Object>? _profilePhoto;
  late final Object _profileSession;
  bool _photoForeground = true;
  bool _loadingProfilePhoto = false;
  int _photoGeneration = 0;

  @override
  void initState() {
    super.initState();
    _member = widget.member;
    _profileSession = LiveApiService.sessionIdentity;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _photoForeground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    // Login dan tampilan Beranda tidak menunggu unduhan foto.
    _scheduleProfilePhoto();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clearProfilePhoto();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || _closing) return;
    final foreground = state == AppLifecycleState.resumed;
    if (_photoForeground != foreground) {
      _photoForeground = foreground;
      if (foreground) {
        _scheduleProfilePhoto();
      } else {
        setState(_clearProfilePhoto);
      }
    }
    if (state == AppLifecycleState.resumed &&
        mounted &&
        ModalRoute.of(context)?.isCurrent == true) {
      _refreshIfOld();
    }
  }

  void _scheduleProfilePhoto() {
    final generation = _photoGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_photoIsCurrent(generation)) {
        unawaited(_loadProfilePhoto());
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool _photoIsCurrent(int generation) =>
      mounted && !_closing && _photoForeground &&
      generation == _photoGeneration &&
      identical(_profileSession, LiveApiService.sessionIdentity);

  void _dropProfilePhoto() {
    final old = _profilePhoto;
    _profilePhoto = null;
    if (old != null) {
      unawaited(old.evict().then<void>((_) {}, onError: (Object _) {}));
    }
  }

  void _clearProfilePhoto() {
    _photoGeneration++;
    _loadingProfilePhoto = false;
    _dropProfilePhoto();
  }

  Future<void> _loadProfilePhoto() async {
    final generation = _photoGeneration;
    if (!_photoIsCurrent(generation) || _loadingProfilePhoto) return;
    _loadingProfilePhoto = true;
    final expectedId = member.idAnggota;
    try {
      // Server menentukan identitas dari token dan DeviceID,
      // bukan ID, URL, atau Drive File ID dari aplikasi.
      final result = await LiveApiService.memberCardPhoto();
      if (!_photoIsCurrent(generation) || member.idAnggota != expectedId) {
        return;
      }
      final photo = MemberCardPhoto.fromApi(result);
      final bytes = photo.bytes;
      setState(() {
        _dropProfilePhoto();
        if (bytes != null) {
          _profilePhoto = ResizeImage.resizeIfNeeded(
            256, null, MemoryImage(bytes),
          );
        }
      });
    } on LiveApiException catch (error) {
      if (!_photoIsCurrent(generation)) return;
      if (error.sessionInvalid) {
        _closeSession();
        return;
      }
      // Gangguan foto bukan gangguan dashboard.
      setState(_dropProfilePhoto);
    } catch (_) {
      if (_photoIsCurrent(generation)) setState(_dropProfilePhoto);
    } finally {
      if (_photoIsCurrent(generation)) _loadingProfilePhoto = false;
    }
  }

  Widget _memberAvatar({
    required double radius,
    required double iconSize,
    required Color background,
  }) {
    final fallback = Icon(Icons.person, size: iconSize, color: AppTheme.primary);
    final photo = _photoIsCurrent(_photoGeneration) ? _profilePhoto : null;
    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      child: photo == null
          ? fallback
          : ClipOval(
              child: Image(
                image: photo,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                semanticLabel: 'Foto anggota',
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
            ),
    );
  }

  void _refreshIfOld() {
    if (DateTime.now().difference(_lastSuccess) >= const Duration(minutes: 2)) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (_refreshing || _closing || !mounted) return;
    setState(() => _refreshing = true);
    try {
      final next = await LiveApiService.dashboard();
      if (!mounted || _closing) return;
      if (next.idAnggota != member.idAnggota) {
        throw const LiveApiException('INVALID_SESSION');
      }
      setState(() {
        _member = next;
        _lastSuccess = DateTime.now();
        _stale = false;
      });
      unawaited(_loadProfilePhoto());
    } catch (error) {
      if (!mounted || _closing) return;
      if (error is LiveApiException && error.sessionInvalid) {
        _closeSession();
        return;
      }
      setState(() => _stale = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pembaruan gagal. Data terakhir tetap ditampilkan.'),
        ),
      );
    } finally {
      if (mounted && !_closing) setState(() => _refreshing = false);
    }
  }

  IconData _menuIcon(String icon) {
    switch (icon) {
      case 'wallet':
        return Icons.account_balance_wallet_outlined;
      case 'pie_chart':
        return Icons.pie_chart_outline;
      case 'shopping_basket':
        return Icons.shopping_basket_outlined;
      case 'payments':
        return Icons.payments_outlined;
      case 'shopping_cart':
        return Icons.shopping_cart_outlined;
      case 'trending_up':
        return Icons.trending_up;
      case 'restaurant':
        return Icons.restaurant;
      case 'groups':
        return Icons.groups_outlined;
      case 'support_agent':
        return Icons.support_agent;
      case 'badge':
        return Icons.badge_outlined;
      default:
        return Icons.apps;
    }
  }

  Future<void> _openAnnouncements() async {
    if (_closing || !mounted) return;

    final announcements =
        List<String>.of(LiveApiService.announcements);

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Pengumuman KOPINA'),
          ),
          body: SafeArea(
            child: announcements.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notifications_none,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text('Belum ada pengumuman'),
                        SizedBox(height: 8),
                        Text(
                          'Informasi terbaru akan tampil di sini.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: announcements.length,
                    itemBuilder: (context, index) {
                      final item = announcements[index];
                      final separator = item.indexOf('\n');

                      final title = separator < 0
                          ? item
                          : item.substring(0, separator);

                      final content = separator < 0
                          ? ''
                          : item.substring(separator + 1);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.campaign_outlined,
                                    color: Color(0xFF065F46),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'INFORMASI KOPINA',
                                    style: TextStyle(
                                      color: Color(0xFF065F46),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SelectableText(
                                content,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );

    if (mounted && !_closing) {
      _refreshIfOld();
    }
  }
  
  Future<void> _openSembako() async {
    debugPrint('[KM SSO] Menu Sembako diklik');

    if (_openingSembako || _closing || !mounted) {
      debugPrint('[KM SSO] Pembukaan diblokir');
      return;
    }

    final identity = LiveApiService.sessionIdentity;
    setState(() => _openingSembako = true);

    try {
      debugPrint('[KM SSO] Meminta tiket SSO');

      final uri = await LiveApiService.sembakoLoginUrl();

      debugPrint('[KM SSO] Tiket SSO diterima');

      if (!mounted || _closing ||
          !identical(identity, LiveApiService.sessionIdentity)) {
        debugPrint('[KM SSO] Sesi berubah');
        return;
      }

      debugPrint('[KM SSO] Membuka browser');

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      debugPrint('[KM SSO] Browser opened: $opened');

      if (!opened) {
        throw StateError('Browser tidak tersedia.');
      }
    } catch (error) {
      debugPrint('[KM SSO] Error type: ${error.runtimeType}');

      if (error is LiveApiException) {
        debugPrint('[KM SSO] API code: ${error.code}');
      }

      if (!mounted || _closing ||
          !identical(identity, LiveApiService.sessionIdentity)) {
        return;
      }

      if (error is LiveApiException && error.sessionInvalid) {
        _closeSession();
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sembako belum dapat dibuka. Silakan coba lagi.',
          ),
        ),
      );
    } finally {
      if (mounted && !_closing) {
        setState(() => _openingSembako = false);
      }
    }
  }

  Future<void> _openMenu(MenuModel menu) async {
    if (_closing || _refreshing || _openingSembako) return;
    if (menu.menuId == 'M003' || menu.target == 'sembako') {
      await _openSembako();
      return;
    }
    if (['complaint', 'complaints', 'pengaduan'].contains(menu.target.toLowerCase())) {
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ComplaintScreen()));
      return;
    }
    if (![
      'savings',
      'shu',
      'member_card',
      'shopping',
      'tepoki',
      'rat',
    ].contains(menu.target)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Layanan ini belum terintegrasi dengan API aktual.'),
        ),
      );
      return;
    }
    switch (menu.target) {
      case 'savings':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => SavingsScreen(member: member),
          ),
        );
        break;

      case 'shu':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => ShuScreen(member: member),
          ),
        );
        break;

      case 'shopping':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => ShoppingScreen(member: member),
          ),
        );
        break;

      case 'tepoki':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => TepokiScreen(member: member),
          ),
        );
        break;

      case 'rat':
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => RatScreen(member: member),
          ),
        );
        break;

      case 'member_card':
        setState(() => _selectedIndex = 2);
        break;

      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Layanan ${menu.menuName} '
              'masih dalam pengembangan.',
            ),
          ),
        );
    }
    if (mounted) _refreshIfOld();
  }

  Future<void> _logout() async {
    if (_closing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda akan kembali ke halaman login.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted && !_closing) {
      _closeSession();
    }
  }

  void _closeSession() {
    if (_closing || !mounted) return;
    setState(() {
      _closing = true;
      _clearProfilePhoto();
    });
    unawaited(LiveApiService.logout());
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Widget _simulationBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '${member.snapshotLabel}${_stale ? ' • DATA LAMA' : ''}',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFF92400E),
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _home() {
    final menus = LiveApiService.menus
        .where((menu) => menu.target != 'investment')
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _memberAvatar(
                    radius: 28,
                    iconSize: 32,
                    background: Colors.white,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Assalamu’alaikum',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          member.nama,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          member.noAnggota,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.totalSimpanan == null
                          ? 'Simpanan Wajib + Sukarela'
                          : 'Total Simpanan',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.rupiah(
                        member.totalSimpanan ?? member.subtotalSimpanan,
                      ),
                      style: const TextStyle(
                        fontSize: 29,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                    const Divider(height: 28),
                    Text(
                      'Estimasi SHU ${member.tahunBuku}',
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.rupiah(member.totalShu),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Layanan Anggota',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: menus.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 105,
                ),
                itemBuilder: (context, index) {
                  final menu = menus[index];

                  return Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: _openingSembako ? null : () => _openMenu(menu),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _menuIcon(menu.icon),
                                color: AppTheme.primary,
                                size: 26,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              menu.menuName,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              Card(
                color: Colors.white,
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: _closing || _refreshing
                      ? null
                      : _openAnnouncements,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.campaign_outlined,
                                color: AppTheme.primary),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text('Pengumuman KOPINA',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                            if (LiveApiService.announcements.isNotEmpty)
                              Text(
                                '${LiveApiService.announcements.length} aktif',
                                style: const TextStyle(
                                    color: AppTheme.primary, fontSize: 12),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          LiveApiService.announcements.isEmpty
                              ? 'Belum ada pengumuman terbaru.'
                              : LiveApiService.announcements.first.split('\n').first,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text('Lihat semua pengumuman',
                                style: TextStyle(color: AppTheme.primary,
                                    fontSize: 12, fontWeight: FontWeight.bold)),
                            SizedBox(width: 6),
                            Icon(Icons.chevron_right, size: 18,
                                color: AppTheme.primary),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _simulationBanner(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _history() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Belanja Anggota',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          color: Colors.white,
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Belanja ${member.tahunBuku}'),
                const SizedBox(height: 10),
                Text(
                  CurrencyFormatter.rupiah(member.totalBelanja),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Rincian transaksi belanja anggota '
          'dan anak anggota akan tersedia '
          'pada tahap pengembangan berikutnya.',
        ),
        const SizedBox(height: 20),
        _simulationBanner(),
      ],
    );
  }

  Widget _profile() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _memberAvatar(
          radius: 42,
          iconSize: 46,
          background: const Color(0xFFD1FAE5),
        ),
        const SizedBox(height: 18),
        Text(
          member.nama,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 24),
        ListTile(
          leading: const Icon(Icons.badge_outlined),
          title: const Text('Nomor Anggota'),
          subtitle: Text(member.noAnggota),
        ),
        ListTile(
          leading: const Icon(Icons.business_outlined),
          title: const Text('Unit Kerja'),
          subtitle: Text(member.unitKerja),
        ),
        ListTile(
          leading: const Icon(Icons.verified_outlined),
          title: const Text('Status Keanggotaan'),
          subtitle: Text(member.status),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar dari Akun'),
        ),
        const SizedBox(height: 20),
        _simulationBanner(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_closing) return const Scaffold(body: SizedBox.shrink());
    final pages = [
      RefreshIndicator(onRefresh: _refresh, child: _home()),
      _history(),
      MemberCardScreen(
        member: member,
        active: _selectedIndex == 2,
        onSessionInvalid: _closeSession,
      ),
      _profile(),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'KOPINA Mobile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Perbarui data',
            onPressed: _refreshing || _closing ? null : _refresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Pengumuman',
            onPressed: _closing || _refreshing
                ? null
                : _openAnnouncements,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.notifications_outlined),
                if (LiveApiService.announcements.isNotEmpty)
                  Positioned(
                    right: -5,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        LiveApiService.announcements.length > 99
                            ? '99+'
                            : '${LiveApiService.announcements.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_stale)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Data terakhir • pembaruan gagal',
                  textAlign: TextAlign.center,
                ),
              ),
            Expanded(
              child: IndexedStack(index: _selectedIndex, children: pages),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(
            icon: Icon(Icons.badge_outlined),
            label: 'Kartu',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
