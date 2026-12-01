import 'dart:ui';
import 'dart:ui' as ui;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/utils/constants.dart';
import '../../../data/repositories/atraksi_repository.dart';
import '../../../data/repositories/desa_wisata_repository.dart';
import '../../../data/repositories/gis_repository.dart';
import '../../../data/repositories/weather_repository.dart';
import '../../../models/gis_marker.dart';
import '../../../models/weather.dart';
import '../event/detail_event_screen.dart';
import '../event/event_data.dart';

import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/kamaimo_image.dart';
import '../../../core/widgets/kamaimo_logo.dart';
import '../destinasi/destinasi_screen.dart';
import '../detail_wisata/detail_wisata_screen.dart';
import '../detail_wisata/widgets/destinasi_share_sheet.dart';
import '../eksplor/eksplor_screen.dart';
import '../event/event_screen.dart';
import '../paket/paket_screen.dart';
import 'semua_destinasi_screen.dart';

/// Shell user: nav floating 5 tab + beranda, mengikuti Figma node 4273:55.
class UserShell extends StatefulWidget {
  static void switchTab(BuildContext context, int tabIndex) {
    final state = context.findAncestorStateOfType<_UserShellState>();
    state?.setTab(tabIndex);
  }
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _currentIndex = 0;

  void setTab(int i) {
    if (mounted) setState(() => _currentIndex = i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          HomeScreen(),
          DestinasiScreen(),
          EventScreen(),
          PaketScreen(),
          EksplorScreen(),
        ],
      ),
      bottomNavigationBar: _FloatingBottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

// ─── Floating Bottom Nav ──────────────────────────────────────────────────────

class _FloatingBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FloatingBottomNav({required this.currentIndex, required this.onTap});

  static const _itemsId = [
    (icon: Icons.home_rounded, label: 'Beranda'),
    (icon: Icons.map_rounded, label: 'Destinasi'),
    (icon: Icons.event, label: 'Event'),
    (icon: Icons.receipt_long, label: 'Paket'),
    (icon: Icons.explore, label: 'Eksplor'),
  ];

  static const _itemsEn = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.map_rounded, label: 'Destinations'),
    (icon: Icons.event, label: 'Events'),
    (icon: Icons.receipt_long, label: 'Packages'),
    (icon: Icons.explore, label: 'Explore'),
  ];

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final items = isEn ? _itemsEn : _itemsId;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              height: 70,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(9999),
                boxShadow: AppColors.shadowFloating,
              ),
              child: Row(
                children: List.generate(items.length, (i) {
                  final item = items[i];
                  final active = i == currentIndex;
                  final color = active ? AppColors.pine800 : AppColors.textMuted;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => onTap(i),
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(item.icon, size: 19, color: color),
                          const SizedBox(height: 3),
                          Text(
                            item.label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              color: color,
                              fontFamily: 'PlusJakartaSans',
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (active)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: AppColors.pine800,
                                shape: BoxShape.circle,
                              ),
                            )
                          else
                            const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Beranda ──────────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        controller: _scroll,
        slivers: const [
          SliverPersistentHeader(
            pinned: true,
            delegate: KamaimoBarDelegate(),
          ),
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 12),
                _HeroSection(),
                SizedBox(height: 16),
                _QuickPills(),
                SizedBox(height: 24),
                _PetaSection(),
                SizedBox(height: 24),
                _UnggulanSection(),
                SizedBox(height: 28),
                _EventSection(),
                SizedBox(height: 28),
                KamaimoFooter(),
                KamaimoNavClearance(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Navbar (sticky, gaya kaca — dipakai beranda & destinasi) ─────────────────

class KamaimoBarDelegate extends SliverPersistentHeaderDelegate {
  final bool showToggle;

  const KamaimoBarDelegate({this.showToggle = true});

  @override
  double get minExtent => 76;
  @override
  double get maxExtent => 76;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          height: 76,
          decoration: const BoxDecoration(
            color: Color(0x33F6F8F5),
            border: Border(bottom: BorderSide(color: Color(0xFFE7ECE6))),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _KamaimoLogoWidget(),
                  if (showToggle) const _LanguageToggle(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(KamaimoBarDelegate old) => false;
}

class _KamaimoLogoWidget extends StatelessWidget {
  const _KamaimoLogoWidget();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        KamaimoLogoIcon(
          size: 38,
          padding: 6.5,
          borderRadius: 8.5,
          backgroundColor: Color(0xFF35644A),
        ),
        SizedBox(width: 10),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BERANI',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.pine900,
                letterSpacing: 1.1,
                height: 1.2,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
            Text(
              'KAMAIMO',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.pine500,
                letterSpacing: 1.1,
                height: 1.2,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final langProv = context.watch<LanguageProvider>();
    final isEn = langProv.isEnglish;

    return Container(
      height: 46,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _tab(context, 'ID', !isEn),
          const SizedBox(width: 3),
          _tab(context, 'EN', isEn),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, String label, bool active) {
    return GestureDetector(
      onTap: () => context.read<LanguageProvider>().setLanguage(label.toLowerCase()),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: active ? AppColors.pine800 : Colors.transparent,
          borderRadius: BorderRadius.circular(9999),
        ),
        alignment: Alignment.center,
        height: 36,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? Colors.white : AppColors.textMuted,
            fontFamily: 'PlusJakartaSans',
          ),
        ),
      ),
    );
  }
}

// ─── Hero Section ─────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  const _HeroSection();

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 16),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  isEn
                      ? 'Explore the Hidden\nParadise in the\nHeart of Sulawesi'
                      : 'Jelajahi Surga\nTersembunyi di\nJantung Sulawesi',
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pine900,
                    height: 1.25,
                    letterSpacing: -0.65,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const _WeatherWidget(),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              isEn
                  ? 'Discover crystal marine charm, majestic karst labyrinths,\nand the grandeur of the oldest megalithic civilization\nin the Archipelago.'
                  : 'Temukan pesona bahari kristal, labirin karst megah,\ndan keagungan peradaban megalitikum tertua di\nNusantara.',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textBody,
                height: 21.13 / 13,
                fontFamily: 'PlusJakartaSans',
              ),
            ),
          ),
          const SizedBox(height: 14),
          const _SearchBar(),
        ],
      ),
    );
  }
}

class _WeatherWidget extends StatefulWidget {
  const _WeatherWidget();

  @override
  State<_WeatherWidget> createState() => _WeatherWidgetState();
}

class _WeatherWidgetState extends State<_WeatherWidget> {
  WeatherInfo? _weather;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchWeather());
  }

  Future<void> _fetchWeather() async {
    try {
      final repo = context.read<WeatherRepository>();
      final data = await repo.getCurrentWeather(city: 'Palu');
      if (mounted) {
        setState(() {
          _weather = data;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _translateWeatherDesc(String raw, bool isEn) {
    if (!isEn) return raw;
    final lower = raw.toLowerCase();
    if (lower.contains('cerah berawan')) return 'Partly Cloudy';
    if (lower.contains('cerah')) return 'Sunny';
    if (lower.contains('berawan')) return 'Cloudy';
    if (lower.contains('hujan ringan')) return 'Light Rain';
    if (lower.contains('hujan')) return 'Rainy';
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final tempStr = _weather != null ? '${_weather!.temp}°C' : '29°C';
    final descStr = _translateWeatherDesc(_weather?.description ?? 'Cerah Berawan', isEn);
    final locationStr = _weather?.location ?? 'Palu';

    return Container(
      width: 96,
      constraints: const BoxConstraints(minHeight: 88),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(8),
            ),
            child: _loading
                ? const Center(
                    child: SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(strokeWidth: 1.5),
                    ),
                  )
                : const Icon(
                    Icons.wb_sunny_rounded,
                    color: AppColors.warning,
                    size: 14,
                  ),
          ),
          const SizedBox(height: 4),
          Text(
            tempStr,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.pine900,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          Row(
            children: [
              const Icon(Icons.place_rounded, color: AppColors.pine500, size: 8),
              const SizedBox(width: 2),
              Expanded(
                child: Text(
                  locationStr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: AppColors.pine900,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ),
            ],
          ),
          Text(
            descStr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w500,
              color: AppColors.textTertiary,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final TextEditingController _ctrl = TextEditingController();
  List<dynamic> _destinasiList = [];

  // Kandidat A pintu admin: ketik kode rahasia di pencarian (PRD §6.3)
  static const String _secretCode = 'adminBK2025';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchDestinasi());
  }

  Future<void> _fetchDestinasi() async {
    try {
      final repo = context.read<DesaWisataRepository>();
      final list = await repo.getAll();
      if (list.isNotEmpty && mounted) {
        setState(() => _destinasiList = list);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onSubmit(String value) {
    final text = value.trim();
    if (text == _secretCode) {
      _ctrl.clear();
      setState(() {});
      Navigator.of(context).pushNamed('/admin-login');
      return;
    }
    if (text.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SemuaDestinasiScreen(initialQuery: text),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final q = _ctrl.text.trim().toLowerCase();

    List<dynamic> matches = [];
    if (q.isNotEmpty) {
      if (_destinasiList.isNotEmpty) {
        matches = _destinasiList.where((d) {
          final nama = (d.namaDesa_id ?? '').toString().toLowerCase();
          final namaEn = (d.namaDesa_en ?? '').toString().toLowerCase();
          final lokasi = (d.lokasi_id ?? '').toString().toLowerCase();
          final kat = (d.kategori ?? '').toString().toLowerCase();
          return nama.contains(q) || namaEn.contains(q) || lokasi.contains(q) || kat.contains(q);
        }).take(4).toList();
      } else {
        // Fallback default
        const defaults = [
          {'id': 1, 'nama': 'Luk Panenteng & Danau Paisu Pok', 'kab': 'Banggai Kepulauan', 'foto': 'assets/images/beranda/kartu_kolam_kaca.png'},
          {'id': 2, 'nama': 'Kepulauan Sombori', 'kab': 'Morowali', 'foto': 'assets/images/destinasi/card_togean.png'},
          {'id': 3, 'nama': 'Lembah Bada', 'kab': 'Poso', 'foto': 'assets/images/destinasi/card_bada.png'},
          {'id': 4, 'nama': 'Pulau Dua Balantak', 'kab': 'Banggai', 'foto': 'assets/images/destinasi/card_pulo_dua.png'},
        ];
        matches = defaults.where((d) =>
          d['nama'].toString().toLowerCase().contains(q) ||
          d['kab'].toString().toLowerCase().contains(q)
        ).take(4).toList();
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(matches.isNotEmpty ? 16 : 9999),
            boxShadow: AppColors.shadowCard,
          ),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: AppColors.textTertiary, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  onChanged: (v) {
                    if (v.trim() == _secretCode) {
                      _ctrl.clear();
                      setState(() {});
                      Navigator.of(context).pushNamed('/admin-login');
                      return;
                    }
                    setState(() {});
                  },
                  onSubmitted: _onSubmit,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                    fontFamily: 'PlusJakartaSans',
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    filled: false,
                    fillColor: Colors.transparent,
                    hintText: isEn ? 'Search destinations or regencies...' : 'Cari destinasi atau kabupaten...',
                    hintStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textTertiary,
                      fontFamily: 'PlusJakartaSans',
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (_ctrl.text.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _ctrl.clear();
                    setState(() {});
                  },
                  child: const Icon(Icons.close_rounded, size: 16, color: AppColors.textTertiary),
                ),
            ],
          ),
        ),
        if (matches.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: AppColors.shadowFloating,
              border: Border.all(color: AppColors.borderLight),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ...matches.map((m) {
                    final isMap = m is Map;
                    final id = isMap ? (m['id'] as int? ?? 1) : (m.id as int? ?? 1);
                    final nama = isMap ? (m['nama'] as String) : (m.namaDesa_id as String? ?? '');
                    final kab = isMap ? (m['kab'] as String) : (m.lokasi_id ?? 'Sulawesi Tengah');
                    final foto = isMap ? (m['foto'] as String) : (m.foto ?? 'assets/images/beranda/kartu_kolam_kaca.png');

                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: KamaimoImage(
                              path: foto,
                              fit: BoxFit.cover,
                              fallbackAsset: 'assets/images/destinasi/card_togean.png',
                            ),
                          ),
                        ),
                        title: Text(
                          nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.pine900,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                        subtitle: Text(
                          kab,
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.pine500,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 11, color: AppColors.textTertiary),
                        onTap: () {
                          _ctrl.clear();
                          setState(() {});
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DetailWisataScreen(
                                desaId: id,
                                namaDesa: nama,
                                lokasi: kab,
                                foto: foto,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                  const Divider(height: 1, color: AppColors.borderLight),
                  InkWell(
                    onTap: () => _onSubmit(_ctrl.text),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Center(
                        child: Text(
                          isEn ? 'See all results for "$q" →' : 'Lihat semua hasil untuk "$q" →',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.pine700,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Quick Pills ──────────────────────────────────────────────────────────────

class _QuickPills extends StatefulWidget {
  const _QuickPills();

  @override
  State<_QuickPills> createState() => _QuickPillsState();
}

class _QuickPillsState extends State<_QuickPills> {
  int _selected = 0;

  static const _pills = [
    (icon: Icons.grid_view_rounded, label: 'Semua'),
    (icon: Icons.phishing, label: 'Bahari & Karst'),
    (icon: Icons.account_balance_rounded, label: 'Megalitikum'),
    (icon: Icons.water_drop_rounded, label: 'Danau & Air Terjun'),
  ];

  static const _pillsEn = [
    'All',
    'Marine & Karst',
    'Megalithic',
    'Lakes & Waterfalls',
  ];

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;

    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _pills.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (ctx, i) {
          final active = i == _selected;
          return GestureDetector(
            onTap: () {
              setState(() => _selected = i);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SemuaDestinasiScreen(
                    initialFilter: _pills[i].label,
                  ),
                ),
              );
            },
            child: Container(
              height: 33,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: active ? AppColors.pine700 : Colors.white,
                borderRadius: BorderRadius.circular(9999),
                border: active ? null : Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _pills[i].icon,
                    size: 14,
                    color: active ? Colors.white : AppColors.pine500,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    isEn ? _pillsEn[i] : _pills[i].label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      color: active ? Colors.white : AppColors.pine900,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Peta Interaktif ──────────────────────────────────────────────────────────

class _PetaSection extends StatefulWidget {
  const _PetaSection();

  @override
  State<_PetaSection> createState() => _PetaSectionState();
}

class _PetaSectionState extends State<_PetaSection> {
  final MapController _mapController = MapController();
  static const _defaultMarkers = [
    GisMarker(
      id: 'desa-23',
      refId: 23,
      type: 'desa_wisata',
      kategori: 'DESA_UNGGULAN',
      nama: 'Desa Wisata Luk Panenteng',
      lokasi: 'Desa Luk Panenteng, Kec. Bulagi Utara, Kab. Banggai Kepulauan',
      lat: -1.25,
      lng: 123.12,
      rating: 4.9,
      totalUlasan: 1400,
      foto: '/uploads/1775528789816.jpeg',
    ),
    GisMarker(
      id: 'desa-9',
      refId: 9,
      type: 'desa_wisata',
      kategori: 'DESA_WISATA',
      nama: 'Desa Wisata Bone Baru',
      lokasi: 'Desa Bone Baru, Kab. Banggai Laut',
      lat: -1.62,
      lng: 123.48,
      rating: 4.5,
      totalUlasan: 310,
      foto: '/uploads/1774944086313.webp',
    ),
    GisMarker(
      id: 'desa-13',
      refId: 13,
      type: 'desa_wisata',
      kategori: 'DESA_WISATA',
      nama: 'Desa Wisata Labuan Belanda',
      lokasi: 'Desa Labuan, Kec. Ratolindo, Kab. Tojo Una-Una',
      lat: -0.88,
      lng: 121.61,
      rating: 4.7,
      totalUlasan: 520,
      foto: '/uploads/1774943231628.jpg',
    ),
    GisMarker(
      id: 'desa-15',
      refId: 15,
      type: 'desa_wisata',
      kategori: 'DESA_WISATA',
      nama: 'Desa Wisata Pokekea',
      lokasi: 'Desa Hanggira, Kec. Lore Tengah, Kab. Poso',
      lat: -1.45,
      lng: 120.35,
      rating: 4.8,
      totalUlasan: 450,
      foto: '/uploads/1774988597218.jpg',
    ),
    GisMarker(
      id: 'desa-16',
      refId: 16,
      type: 'desa_wisata',
      kategori: 'DESA_WISATA',
      nama: 'Desa Wisata Towale',
      lokasi: 'Desa Towale, Kec. Banawa Tengah, Kab. Donggala',
      lat: -0.95,
      lng: 119.8,
      rating: 4.7,
      totalUlasan: 380,
      foto: '/uploads/1774988935341.jpg',
    ),
    GisMarker(
      id: 'desa-32',
      refId: 32,
      type: 'desa_wisata',
      kategori: 'DESA_UNGGULAN',
      nama: 'Kawasan Kepulauan Togean',
      lokasi: 'Kabupaten Tojo Una Una',
      lat: -0.398157,
      lng: 121.924556,
      rating: 4.9,
      totalUlasan: 2100,
      foto: '/uploads/1777347000472.jpg',
    ),
  ];

  int _selectedChip = 0;
  List<GisMarker> _markers = _defaultMarkers;
  GisMarker? _selectedMarker = _defaultMarkers.first;
  bool _loading = false;

  static const LatLng _sultengCenter = LatLng(-1.15, 121.45);
  static const double _defaultZoom = 6.5;

  static const _chipLabels = [
    'Semua',
    'Banggai',
    'Poso',
    'Togean / Tojo',
    'Palu & Sigi',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchMarkers());
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _fetchMarkers() async {
    try {
      final repo = context.read<GisRepository>();
      final list = await repo.getMarkers();
      if (mounted) {
        setState(() {
          _markers = list;
          _selectedMarker = list.isNotEmpty ? list.first : null;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<GisMarker> get _filteredMarkers {
    if (_selectedChip == 0) return _markers;
    final label = _chipLabels[_selectedChip].toLowerCase();
    return _markers.where((m) {
      final text = '${m.lokasi} ${m.nama}'.toLowerCase();
      if (label.contains('togean')) {
        return text.contains('togean') || text.contains('tojo') || text.contains('ampana');
      }
      if (label.contains('palu')) {
        return text.contains('palu') || text.contains('sigi') || text.contains('moutong') || text.contains('parigi');
      }
      return text.contains(label);
    }).toList();
  }

  void _onSelectChip(int i) {
    setState(() {
      _selectedChip = i;
      final filtered = _filteredMarkers;
      _selectedMarker = filtered.isNotEmpty
          ? filtered.first
          : (_markers.isNotEmpty ? _markers.first : null);
    });
    final filtered = _filteredMarkers;
    if (i == 0) {
      _mapController.move(_sultengCenter, _defaultZoom);
    } else if (filtered.isNotEmpty) {
      final first = filtered.first;
      _mapController.move(LatLng(first.lat, first.lng), 8.8);
    }
  }

  void _onSelectMarker(GisMarker m) {
    setState(() => _selectedMarker = m);
    _mapController.move(LatLng(m.lat, m.lng), 9.5);
  }

  Color _markerColor(GisMarker m) {
    if (m.type == 'atraksi' || m.kategori == 'EVENT') {
      return const Color(0xFFF59E0B);
    }
    if (m.kategori == 'DESA_UNGGULAN') {
      return const Color(0xFF10B981);
    }
    return const Color(0xFF3B82F6);
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final activeMarker = _selectedMarker;
    final filtered = _filteredMarkers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            isEn ? 'Interactive Tourism Map' : 'Peta Interaktif Wisata',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.pine900,
              letterSpacing: -0.45,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 27,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _chipLabels.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final active = i == _selectedChip;
              final chipText = (isEn && i == 0) ? 'All' : _chipLabels[i];
              return GestureDetector(
                onTap: () => _onSelectChip(i),
                child: Container(
                  height: 25,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: active ? AppColors.pine700 : Colors.white,
                    borderRadius: BorderRadius.circular(9999),
                    border: active ? null : Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    chipText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.pine900,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 340,
          decoration: BoxDecoration(
            color: AppColors.mapBackground,
            borderRadius: BorderRadius.circular(26),
            boxShadow: AppColors.shadowCard,
            border: Border.all(color: AppColors.borderLight),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              children: [
                // Peta Leaflet / OpenStreetMap asli berbasis koordinat GPS
                Positioned.fill(
                  child: FlutterMap(
                    mapController: _mapController,
                    options: const MapOptions(
                      initialCenter: _sultengCenter,
                      initialZoom: _defaultZoom,
                      minZoom: 5.0,
                      maxZoom: 18.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.berani.kamaimo',
                      ),
                      if (!_loading)
                        MarkerLayer(
                          markers: filtered.map((m) {
                            final isSelected = m.id == activeMarker?.id;
                            final pinColor = _markerColor(m);
                            return Marker(
                              point: LatLng(m.lat, m.lng),
                              width: isSelected ? 44 : 34,
                              height: isSelected ? 44 : 34,
                              child: GestureDetector(
                                onTap: () => _onSelectMarker(m),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    color: isSelected ? AppColors.pine700 : Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected ? Colors.white : pinColor,
                                      width: isSelected ? 2.5 : 2.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.28),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    m.type == 'atraksi'
                                        ? Icons.event_rounded
                                        : Icons.location_on_rounded,
                                    size: isSelected ? 22 : 17,
                                    color: isSelected ? Colors.white : pinColor,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
                // Pill Legenda Kategori di Kiri Atas
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(9999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LegendDot(
                          color: const Color(0xFF10B981),
                          label: isEn ? 'Featured' : 'Unggulan',
                        ),
                        const SizedBox(width: 8),
                        _LegendDot(
                          color: const Color(0xFF3B82F6),
                          label: isEn ? 'Nature' : 'Wisata Alam',
                        ),
                        const SizedBox(width: 8),
                        _LegendDot(
                          color: const Color(0xFFF59E0B),
                          label: isEn ? 'Event / Culture' : 'Event / Budaya',
                        ),
                      ],
                    ),
                  ),
                ),
                // Tombol Kontrol Zoom (+ / - / Reset Tengah) di Kanan Atas
                Positioned(
                  right: 12,
                  top: 12,
                  child: Column(
                    children: [
                      _MapControlButton(
                        icon: Icons.add_rounded,
                        onTap: () {
                          final cam = _mapController.camera;
                          _mapController.move(cam.center, (cam.zoom + 1).clamp(5.0, 18.0));
                        },
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.remove_rounded,
                        onTap: () {
                          final cam = _mapController.camera;
                          _mapController.move(cam.center, (cam.zoom - 1).clamp(5.0, 18.0));
                        },
                      ),
                      const SizedBox(height: 6),
                      _MapControlButton(
                        icon: Icons.my_location_rounded,
                        onTap: () {
                          _mapController.move(_sultengCenter, _defaultZoom);
                        },
                      ),
                    ],
                  ),
                ),
                // Kartu Info Lokasi Terpilih di Bawah Peta
                Positioned(
                  left: 11,
                  right: 11,
                  bottom: 10,
                  child: activeMarker != null
                      ? _DesaCard(marker: activeMarker)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: AppColors.pine900,
            fontFamily: 'PlusJakartaSans',
          ),
        ),
      ],
    );
  }
}

class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapControlButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 17, color: AppColors.pine900),
      ),
    );
  }
}

class _DesaCard extends StatelessWidget {
  final GisMarker marker;

  const _DesaCard({required this.marker});

  String _translateMarkerCategory(String raw, bool isEn) {
    final clean = raw.replaceAll('_', ' ');
    if (!isEn) return clean;
    return switch (clean.toUpperCase()) {
      'DESA UNGGULAN' => 'FEATURED VILLAGE',
      'DESA WISATA' => 'TOURISM VILLAGE',
      'BUDAYA' => 'CULTURE',
      'BAHARI' => 'MARINE',
      'EKOWISATA' => 'ECOTOURISM',
      _ => clean,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;

    return Container(
      height: 78,
      padding: const EdgeInsets.fromLTRB(12, 11, 11, 11),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 56,
              height: 56,
              child: KamaimoImage(
                path: marker.foto,
                fit: BoxFit.cover,
                fallbackAsset: 'assets/images/beranda/thumb_luk_panenteng.png',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.emerald100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _translateMarkerCategory(marker.kategori, isEn),
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: AppColors.emerald600,
                          letterSpacing: 0.2,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.star_rounded, color: AppColors.warning, size: 11),
                    const SizedBox(width: 2),
                    Text(
                      marker.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pine500,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  marker.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.pine900,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
                Text(
                  '${marker.lokasi} (${marker.lat.toStringAsFixed(2)}, ${marker.lng.toStringAsFixed(2)})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textTertiary,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () {
              if (marker.type == 'atraksi') {
                final allSeed = [EventSeed.featured, ...EventSeed.agenda];
                final matches = allSeed.where((s) =>
                    s.nama.trim().toLowerCase() == marker.nama.trim().toLowerCase());
                final photo = (marker.foto != null && marker.foto!.isNotEmpty)
                    ? marker.foto!
                    : (matches.isNotEmpty ? matches.first.foto : 'assets/images/beranda/event_danau_poso.png');
                final targetEvent = EventItem(
                  foto: photo,
                  kategori: matches.isNotEmpty ? matches.first.kategori : 'BUDAYA',
                  lokasi: marker.lokasi,
                  wilayah: marker.lokasi,
                  nama: marker.nama,
                  deskripsi: isEn
                      ? 'Featured cultural & tourism event in ${marker.lokasi}.'
                      : 'Event budaya & pariwisata unggulan di ${marker.lokasi}.',
                  rentangTanggal: isEn ? 'Coming Soon' : 'Segera Hadir',
                  start: matches.isNotEmpty ? matches.first.start : DateTime.now().add(const Duration(days: 30)),
                  end: matches.isNotEmpty ? matches.first.end : null,
                  harga: matches.isNotEmpty ? matches.first.harga : null,
                  rating: matches.isNotEmpty ? matches.first.rating : 4.8,
                  ratingCount: matches.isNotEmpty ? matches.first.ratingCount : 120,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetailEventScreen(event: targetEvent),
                  ),
                );
              } else {
                Navigator.pushNamed(
                  context,
                  AppConstants.routeDetailDesa,
                  arguments: {
                    'desaId': marker.refId,
                    'namaDesa': marker.nama,
                    'lokasi': marker.lokasi,
                    'foto': marker.foto ?? '',
                  },
                );
              }
            },
            child: Container(
              width: 62,
              height: 28,
              decoration: BoxDecoration(
                color: AppColors.pine700,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isEn ? 'Open' : 'Buka',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.arrow_forward_rounded, size: 9, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholderThumb() {
    return Container(
      color: AppColors.emerald100,
      child: const Icon(Icons.terrain, color: AppColors.emerald600, size: 24),
    );
  }
}

// ─── Wisata Unggulan (cover-flow carousel) ────────────────────────────────────

class _WisataData {
  final int? id;
  final String? foto;
  final String badge;
  final Color? badgeColor;
  final String kabupaten;
  final String nama;
  final String deskripsi;
  final String? deskripsiEn;
  final String rating;
  final String ulasan;

  const _WisataData({
    this.id,
    this.foto,
    required this.badge,
    this.badgeColor,
    required this.kabupaten,
    required this.nama,
    required this.deskripsi,
    this.deskripsiEn,
    required this.rating,
    required this.ulasan,
  });
}

class _UnggulanSection extends StatefulWidget {
  const _UnggulanSection();

  @override
  State<_UnggulanSection> createState() => _UnggulanState();
}

class _UnggulanState extends State<_UnggulanSection> {
  final PageController _page = PageController(viewportFraction: 0.82);
  int _index = 0;
  List<_WisataData> _items = _defaultItems;

  static const _defaultItems = [
    _WisataData(
      id: 23,
      foto: '/uploads/1775528789816.jpeg',
      badge: 'UNGGULAN',
      kabupaten: 'BANGGAI KEPULAUAN',
      nama: 'Desa Wisata Luk Panenteng',
      deskripsi: 'Air danau sebening kaca dengan vegetasi hutan alami di Banggai Kepulauan.',
      deskripsiEn: 'Crystal-clear lake waters with natural forest vegetation in Banggai Islands.',
      rating: '4.9',
      ulasan: '(1.4k ulasan)',
    ),
    _WisataData(
      id: 9,
      foto: '/uploads/1774944086313.webp',
      badge: 'BAHARI',
      badgeColor: AppColors.orangeBadge,
      kabupaten: 'BANGGAI LAUT',
      nama: 'Desa Wisata Bone Baru',
      deskripsi: 'Wisata bahari pesisir dan kegiatan ekonomi masyarakat Desa Bone Baru.',
      deskripsiEn: 'Marine tourism and community coastal activities in Bone Baru Village.',
      rating: '4.5',
      ulasan: '(310 ulasan)',
    ),
    _WisataData(
      id: 13,
      foto: '/uploads/1774943231628.jpg',
      badge: 'BAHARI',
      kabupaten: 'TOJO UNA-UNA',
      nama: 'Desa Wisata Labuan Belanda',
      deskripsi: 'Wisata bahari bersejarah dengan perairan jernih di Tojo Una-Una.',
      deskripsiEn: 'Historic marine tourism with clear waters in Tojo Una-Una.',
      rating: '4.7',
      ulasan: '(520 ulasan)',
    ),
    _WisataData(
      id: 15,
      foto: '/uploads/1774988597218.jpg',
      badge: 'BUDAYA',
      kabupaten: 'POSO',
      nama: 'Desa Wisata Pokekea',
      deskripsi: 'Situs megalitikum bersejarah dan peninggalan purbakala Lore Lindu.',
      deskripsiEn: 'Historic megalithic site and ancient heritage in Lore Lindu.',
      rating: '4.8',
      ulasan: '(450 ulasan)',
    ),
    _WisataData(
      id: 16,
      foto: '/uploads/1774988935341.jpg',
      badge: 'BAHARI',
      kabupaten: 'DONGGALA',
      nama: 'Desa Wisata Towale',
      deskripsi: 'Pusat tenun tradisional Donggala dan keindahan pantai pesisir Banawa.',
      deskripsiEn: 'Traditional Donggala weaving center and beautiful coastal beaches.',
      rating: '4.7',
      ulasan: '(380 ulasan)',
    ),
    _WisataData(
      id: 32,
      foto: '/uploads/1777347000472.jpg',
      badge: 'BAHARI',
      kabupaten: 'TOJO UNA-UNA',
      nama: 'Kawasan Kepulauan Togean',
      deskripsi: 'Taman Nasional Kepulauan Togean dengan keanekaragaman hayati laut dunia.',
      deskripsiEn: 'Togean Islands National Park with world-class marine biodiversity.',
      rating: '4.9',
      ulasan: '(2.1k ulasan)',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchDesa());
  }

  Future<void> _fetchDesa() async {
    try {
      final repo = context.read<DesaWisataRepository>();
      final list = await repo.getAll();
      if (list.isNotEmpty && mounted) {
        setState(() {
          _items = list.map((d) => _WisataData(
            id: d.id,
            foto: d.foto,
            badge: d.kategori.isNotEmpty ? d.kategori.toUpperCase() : (d.jenisDesa == 'DESA_UNGGULAN' ? 'UNGGULAN' : 'WISATA'),
            kabupaten: d.lokasi_id.toUpperCase(),
            nama: d.namaDesa_id,
            deskripsi: d.deskripsi_id,
            deskripsiEn: d.deskripsi_en,
            rating: d.rating,
            ulasan: '(${d.total_ulasan} ulasan)',
          )).toList();
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.star_rounded, color: AppColors.warning, size: 14),
              const SizedBox(width: 6),
              Text(
                isEn ? 'BEST CHOICES' : 'PILIHAN TERBAIK',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppColors.pine500,
                  letterSpacing: 0.4,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 3),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  isEn ? 'Featured Destinations' : 'Wisata Unggulan Sulteng',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pine900,
                    letterSpacing: -0.45,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  UserShell.switchTab(context, 1);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isEn ? 'See All' : 'Semua',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pine700,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, size: 13, color: AppColors.pine700),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 540,
          child: PageView.builder(
            controller: _page,
            padEnds: false,
            itemCount: _items.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (ctx, i) => Container(
              padding: EdgeInsets.only(
                left: 16,
                right: i == _items.length - 1 ? 16 : 0,
              ),
              child: _CarouselCard(item: _items[i], active: i == _index),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_items.length, (i) {
            return Container(
              width: 6,
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: i == _index ? AppColors.pine700 : AppColors.border,
                shape: BoxShape.circle,
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _CarouselCard extends StatefulWidget {
  final _WisataData item;
  final bool active;

  const _CarouselCard({required this.item, required this.active});

  @override
  State<_CarouselCard> createState() => _CarouselCardState();
}

class _CarouselCardState extends State<_CarouselCard> {

  String _translateBadge(String raw, bool isEn) {
    if (!isEn) return raw;
    return switch (raw.toUpperCase()) {
      'KOLAM KACA' => 'GLASS LAKE',
      'PASIR EMAS TENTENA' => 'TENTENA GOLDEN SAND',
      'UNGGULAN' => 'FEATURED',
      'WISATA' => 'DESTINATION',
      _ => raw,
    };
  }

  String _translateLabelHarga(String raw, bool isEn) {
    if (!isEn) return raw;
    return switch (raw.toUpperCase()) {
      'MULAI DARI' => 'STARTING FROM',
      'PAKET TUR' => 'TOUR PACKAGE',
      _ => raw,
    };
  }

  String _translateSatuan(String raw, bool isEn) {
    if (!isEn) return raw;
    return raw.replaceAll('/orang', '/person').replaceAll('/tur', '/tour');
  }

  bool _cardHovered = false;
  bool _shareHovered = false;
  bool _sharePressed = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final descText = (isEn && item.deskripsiEn != null && item.deskripsiEn!.isNotEmpty)
        ? item.deskripsiEn!
        : item.deskripsi;
    final ulasanText = isEn ? item.ulasan.replaceAll('ulasan', 'reviews') : item.ulasan;

    return MouseRegion(
      onEnter: (_) => setState(() => _cardHovered = true),
      onExit: (_) => setState(() => _cardHovered = false),
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.pushNamed(
          context,
          AppConstants.routeDetailDesa,
          arguments: {
            'desaId': item.id ?? 1,
            'namaDesa': item.nama,
            'lokasi': item.kabupaten,
            'foto': item.foto ?? '',
          },
        );
      },
      child: AnimatedScale(
        scale: _cardHovered ? 1.015 : 1.0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: AppColors.shadowCard,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Column(
            children: [
              // Foto area
              Expanded(
                flex: 6,
                child: SizedBox(
                  width: double.infinity,
                  child: Stack(
                  children: [
                    Positioned.fill(
                      child: KamaimoImage(
                        path: item.foto,
                        fit: BoxFit.cover,
                        fallbackAsset: 'assets/images/destinasi/card_togean.png',
                      ),
                    ),

                    // Badge (menutup badge yang ter-bake di foto kartu pertama)
                    Positioned(
                      left: 14,
                      top: 14,
                      child: Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: item.badgeColor != null
                              ? item.badgeColor!.withValues(alpha: 0.9)
                              : Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          _translateBadge(item.badge, isEn),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: item.badgeColor != null ? Colors.white : AppColors.pine700,
                            letterSpacing: 0.2,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                      ),
                    ),
                    // Share button (hover overlay)
                    Positioned(
                      right: 14,
                      top: 14,
                      child: AnimatedOpacity(
                        opacity: (_cardHovered || _shareHovered) ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 180),
                        child: MouseRegion(
                          onEnter: (_) => setState(() => _shareHovered = true),
                          onExit: (_) => setState(() => _shareHovered = false),
                          child: GestureDetector(
                            onTapDown: (_) => setState(() => _sharePressed = true),
                            onTapUp: (_) => setState(() => _sharePressed = false),
                            onTapCancel: () => setState(() => _sharePressed = false),
                            onTap: () => showDestinasiShareSheet(
                              context,
                              namaDesa: item.nama,
                              lokasi: item.kabupaten,
                              foto: item.foto ?? '',
                            ),
                            child: AnimatedScale(
                              scale: _sharePressed ? 0.92 : (_shareHovered ? 1.1 : 1.0),
                              duration: const Duration(milliseconds: 120),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.95),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.12),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.ios_share_rounded,
                                  size: 18,
                                  color: AppColors.pine900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Rating chip menutup chip ter-bake
                    Positioned(
                      left: 14,
                      bottom: 14,
                      child: Container(
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: AppColors.warning, size: 12),
                            const SizedBox(width: 3),
                            Text(
                              item.rating,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFamily: 'PlusJakartaSans',
                              ),
                            ),
                            if (ulasanText.isNotEmpty) ...[
                              const SizedBox(width: 4),
                              Text(
                                ulasanText,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontFamily: 'PlusJakartaSans',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                ),
              ),
              // Info area
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.kabupaten,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.pine500,
                              letterSpacing: 0.3,
                              fontFamily: 'PlusJakartaSans',
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.pine900,
                              fontFamily: 'PlusJakartaSans',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            descText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textBody,
                              fontFamily: 'PlusJakartaSans',
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 1,
                            color: AppColors.divider,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isEn ? 'CATEGORY' : 'KATEGORI',
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textTertiary,
                                        letterSpacing: 0.4,
                                        fontFamily: 'PlusJakartaSans',
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _translateBadge(item.badge, isEn),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.pine700,
                                        fontFamily: 'PlusJakartaSans',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              _cardButton(context, isEn),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    ));
  }

  Widget _cardButton(BuildContext context, bool isEn) {
    final item = widget.item;
    final active = widget.active;
    if (active) {
      // Tombol kartu aktif: pill gelap "Detail →" (87×28)
      return GestureDetector(
        onTap: () {
          Navigator.pushNamed(
            context,
            AppConstants.routeDetailDesa,
            arguments: {
              'desaId': item.id ?? 1,
              'namaDesa': item.nama,
              'lokasi': item.kabupaten,
              'foto': item.foto ?? '',
            },
          );
        },
        child: Container(
          width: 87,
          height: 28,
          decoration: BoxDecoration(
            color: AppColors.pine700,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isEn ? 'Details' : 'Detail',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.arrow_forward_rounded, size: 9, color: Colors.white),
            ],
          ),
        ),
      );
    }
    // Kartu tidak aktif: pill abu "Info Detail"
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          AppConstants.routeDetailDesa,
          arguments: {
            'desaId': item.id ?? 1,
            'namaDesa': item.nama,
            'lokasi': item.kabupaten,
            'foto': item.foto ?? '',
          },
        );
      },
      child: Container(
        width: 82,
        height: 29,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariantSoft,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: Center(
          child: Text(
            isEn ? 'More Info' : 'Info Detail',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.pine900,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Atraksi & Event ─────────────────────────────────────────────────────────

class _EventData {
  final String foto;
  final String tanggal;
  final String countdown;
  final String lokasi;
  final String nama;
  final String deskripsi;

  const _EventData({
    required this.foto,
    required this.tanggal,
    required this.countdown,
    required this.lokasi,
    required this.nama,
    required this.deskripsi,
  });
}

class _EventSection extends StatefulWidget {
  const _EventSection();

  @override
  State<_EventSection> createState() => _EventSectionState();
}

class _EventSectionState extends State<_EventSection> {
  List<_EventData> _events = [];

  static const _defaultEvents = [
    _EventData(
      foto: 'assets/images/beranda/thumb_event1.png',
      tanggal: '24 OKT',
      countdown: 'H-45 Hari',
      lokasi: 'Tentena, Poso',
      nama: 'Festival Danau Poso ke-24',
      deskripsi: 'Parade budaya, tari mogele, & lomba perahu naga.',
    ),
    _EventData(
      foto: 'assets/images/beranda/thumb_event2.png',
      tanggal: '18 NOV',
      countdown: 'H-45 Hari',
      lokasi: 'Parigi Moutong',
      nama: 'Festival Teluk Tomini (FTT)',
      deskripsi: 'Eksplorasi bawah laut, karnaval kostum bahari & expo UMKM.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchEvents());
  }

  Future<void> _fetchEvents() async {
    try {
      final repo = context.read<AtraksiRepository>();
      final list = await repo.getAll();
      if (list.isNotEmpty && mounted) {
        final months = ['', 'JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGT', 'SEP', 'OKT', 'NOV', 'DES'];
        setState(() {
          _events = list.map((a) {
            final dt = DateTime.tryParse(a.startdate) ?? DateTime.now();
            return _EventData(
              foto: a.foto ?? 'assets/images/beranda/thumb_event1.png',
              tanggal: '${dt.day} ${months[dt.month]}',
              countdown: 'Event Resmi',
              lokasi: a.lokasi_id,
              nama: a.nameEvent,
              deskripsi: a.deskripsi_id,
            );
          }).toList();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final shown = _events.isNotEmpty ? _events : _defaultEvents;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event_available_rounded, color: AppColors.pine500, size: 14),
              const SizedBox(width: 6),
              Text(
                isEn ? 'NUSANTARA CHARISMA EVENTS 2025' : 'KARISMA EVENT NUSANTARA 2025',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: AppColors.pine500,
                  letterSpacing: 0.4,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  isEn ? 'Cultural Attractions & Events' : 'Atraksi & Event Budaya',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pine900,
                    letterSpacing: -0.45,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  UserShell.switchTab(context, 2);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isEn ? 'See All' : 'Semua',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.pine700,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, size: 13, color: AppColors.pine700),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...shown.take(4).map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _EventCard(event: e),
              )),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final _EventData event;

  const _EventCard({required this.event});

  void _openDetail(BuildContext context) {
    final allSeed = [EventSeed.featured, ...EventSeed.agenda];
    final matches = allSeed.where((s) =>
      s.nama.trim().toLowerCase() == event.nama.trim().toLowerCase());
    final match = matches.isNotEmpty ? matches.first : null;
    
    // Selalu prioritaskan foto asli event dari database/kartu
    final photo = event.foto.isNotEmpty
        ? event.foto
        : (match?.foto ?? 'assets/images/beranda/thumb_event1.png');

    final targetEvent = EventItem(
      foto: photo,
      kategori: match?.kategori ?? 'BUDAYA',
      lokasi: event.lokasi.isNotEmpty ? event.lokasi : (match?.lokasi ?? 'Sulawesi Tengah'),
      wilayah: match?.wilayah ?? event.lokasi,
      nama: event.nama,
      deskripsi: event.deskripsi.isNotEmpty ? event.deskripsi : (match?.deskripsi ?? ''),
      rentangTanggal: event.tanggal,
      start: match?.start ?? DateTime.now().add(const Duration(days: 45)),
      end: match?.end,
      harga: match?.harga,
      rating: match?.rating ?? 4.8,
      ratingCount: match?.ratingCount ?? 120,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailEventScreen(event: targetEvent),
      ),
    );
  }

  String _translateDesc(String raw, bool isEn) {
    if (!isEn) return raw;
    if (raw.contains('Parade budaya')) {
      return 'Cultural parade, Mogele dance, & dragon boat race.';
    }
    if (raw.contains('Eksplorasi bawah laut')) {
      return 'Underwater exploration, marine costume carnival & MSME expo.';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final tgl = isEn ? event.tanggal.replaceAll('OKT', 'OCT') : event.tanggal;
    final cd = isEn ? event.countdown.replaceAll('H-', 'In ').replaceAll('Hari', 'Days') : event.countdown;

    return GestureDetector(
      onTap: () => _openDetail(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 101),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: AppColors.shadowCard,
        ),
        padding: const EdgeInsets.all(11),
        child: Row(
        children: [
          // Thumbnail + tanggal (56×64)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 56,
              height: 64,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: KamaimoImage(
                      path: event.foto,
                      fit: BoxFit.cover,
                      fallbackAsset: 'assets/images/beranda/thumb_event1.png',
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 18,
                      color: AppColors.pine700,
                      alignment: Alignment.center,
                      child: Text(
                        tgl,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.goldChipBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.goldChipBorder),
                      ),
                      child: Text(
                        cd,
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: AppColors.goldChipText,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        event.lokasi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.pine500,
                          fontFamily: 'PlusJakartaSans',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  event.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.pine900,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _translateDesc(event.deskripsi, isEn),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textBody,
                    height: 1.4,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 66,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                isEn ? 'Details' : 'Detail',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.pine900,
                  fontFamily: 'PlusJakartaSans',
                ),
              ),
            ),
          ),
        ],
      ),
      ),
);
  }
}

// ─── Footer ──────────────────────────────────────────────────────────────────

/// Ketinggian yang pas supaya footer tidak tertutup nav floating, dan sisa
/// bawah halaman kosong agar nav pill berdiri sendiri.
class KamaimoNavClearance extends StatelessWidget {
  const KamaimoNavClearance({super.key});

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).bottom;
    return SizedBox(height: inset + 92);
  }
}

class KamaimoFooter extends StatelessWidget {
  const KamaimoFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final isEn = context.watch<LanguageProvider>().isEnglish;
    final links = isEn
        ? ['Hotels & Lodging', 'Local Culinary', 'Tour Packages', 'Contact Us']
        : ['Hotel & Penginapan', 'Kuliner Khas', 'Paket Wisata', 'Hubungi Kami'];

    void onLinkTap(int idx) {
      if (idx == 0 || idx == 1) {
        UserShell.switchTab(context, 4); // Eksplor
      } else if (idx == 2) {
        UserShell.switchTab(context, 3); // Paket
      } else if (idx == 3) {
        launchUrl(
          Uri.parse('https://wa.me/6281234567890?text=Halo%20Dinas%20Pariwisata%20Sulteng'),
          mode: LaunchMode.externalApplication,
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.eco_rounded, color: AppColors.pine700, size: 16),
                const SizedBox(width: 6),
                Text(
                  isEn
                      ? 'Central Sulawesi Provincial Tourism Office'
                      : 'Dinas Pariwisata Provinsi Sulawesi Tengah',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pine700,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isEn
                ? 'Berani Kamaimo • Central Sulawesi Sustainable Tourism & Creative Economy'
                : 'Berani Kamaimo • Gerakan Wisata Berkelanjutan & Ekraf Sulteng',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textBody,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              for (var i = 0; i < links.length; i++) ...[
                if (i > 0)
                  const Text(
                    '•',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.pine500,
                    ),
                  ),
                GestureDetector(
                  onTap: () => onLinkTap(i),
                  child: Text(
                    links[i],
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.pine500,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _SocialCircle(
                customIcon: _InstagramGlyph(color: AppColors.pine700, size: 15),
                tooltip: 'Instagram @dinaspariwisatasulteng',
                url: 'https://www.instagram.com/dinaspariwisatasulteng/',
              ),
              SizedBox(width: 12),
              _SocialCircle(
                customIcon: _YouTubeGlyph(color: AppColors.pine700, size: 16),
                tooltip: 'YouTube Dinas Pariwisata Sulteng',
                url: 'https://www.youtube.com/@DinasPariwisataSulteng',
              ),
              SizedBox(width: 12),
              _SocialCircle(
                icon: Icons.public_rounded,
                tooltip: 'Portal Pariwisata Sulteng',
                url: 'https://pariwisata.sultengprov.go.id/',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isEn
                ? '© ${DateTime.now().year} Central Sulawesi Tourism Department. All Rights Reserved.'
                : '© ${DateTime.now().year} Dinas Pariwisata Sulawesi Tengah. Hak Cipta Dilindungi.',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textTertiary,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialCircle extends StatelessWidget {
  final IconData? icon;
  final Widget? customIcon;
  final String? url;
  final String? tooltip;
  final VoidCallback? onTap;

  const _SocialCircle({
    this.icon,
    this.customIcon,
    this.url,
    this.tooltip,
    this.onTap,
  });

  Future<void> _handleTap() async {
    if (onTap != null) {
      onTap!();
      return;
    }
    if (url != null && url!.isNotEmpty) {
      final uri = Uri.parse(url!);
      try {
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!launched) {
          await launchUrl(uri);
        }
      } catch (_) {
        try {
          await launchUrl(uri);
        } catch (_) {}
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget child = GestureDetector(
      onTap: _handleTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.shadowSoft,
        ),
        child: Center(
          child: customIcon ?? Icon(icon, color: AppColors.pine700, size: 16),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip, child: child);
    }
    return child;
  }
}

class _InstagramGlyph extends StatelessWidget {
  final Color color;
  final double size;

  const _InstagramGlyph({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _InstagramGlyphPainter(color),
    );
  }
}

class _InstagramGlyphPainter extends CustomPainter {
  final Color color;

  const _InstagramGlyphPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.115
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final inset = stroke.strokeWidth / 2;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      size.width - stroke.strokeWidth,
      size.height - stroke.strokeWidth,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.28)),
      stroke,
    );

    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.22,
      stroke,
    );

    final dot = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(size.width * 0.74, size.height * 0.26),
      size.width * 0.068,
      dot,
    );
  }

  @override
  bool shouldRepaint(covariant _InstagramGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _YouTubeGlyph extends StatelessWidget {
  final Color color;
  final double size;

  const _YouTubeGlyph({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _YouTubeGlyphPainter(color),
    );
  }
}

class _YouTubeGlyphPainter extends CustomPainter {
  final Color color;

  const _YouTubeGlyphPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final rectHeight = size.height * 0.72;
    final top = (size.height - rectHeight) / 2;
    final rect = Rect.fromLTWH(0, top, size.width, rectHeight);

    final bg = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(rectHeight * 0.28)),
      bg,
    );

    final cx = size.width / 2;
    final cy = size.height / 2;
    final triLeft = cx - size.width * 0.11;
    final triRight = cx + size.width * 0.17;
    final triHalfH = rectHeight * 0.24;

    final playPath = ui.Path()
      ..moveTo(triLeft, cy - triHalfH)
      ..lineTo(triRight, cy)
      ..lineTo(triLeft, cy + triHalfH)
      ..close();

    final fg = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawPath(playPath, fg);
  }

  @override
  bool shouldRepaint(covariant _YouTubeGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}
