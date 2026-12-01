import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:berani_kamaimo/core/network/api_client.dart';
import 'package:berani_kamaimo/core/network/api_exception.dart';
import 'package:berani_kamaimo/core/theme/app_colors.dart';
import 'package:berani_kamaimo/core/widgets/kamaimo_image.dart';

import '../data/admin_content.dart';
import 'admin_entity_form_dialog.dart';
import 'desa_wisata_form_dialog.dart';
import 'jarak_desa_form_dialog.dart';

/// Admin content list backed by be-kamaimo.
class CrudScreen extends StatefulWidget {
  final String title;
  final String entityType;
  final List<Map<String, dynamic>> initialData;

  const CrudScreen({
    super.key,
    required this.title,
    required this.entityType,
    this.initialData = const [],
  });

  @override
  State<CrudScreen> createState() => _CrudScreenState();
}

class _CrudScreenState extends State<CrudScreen> {
  late List<Map<String, dynamic>> _data;
  final _searchCtrl = TextEditingController();
  String _filter = '';
  bool _loading = true;
  String? _loadError;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _data = List.from(widget.initialData);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncFromBackend();
    });
  }

  @override
  void didUpdateWidget(covariant CrudScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entityType != widget.entityType) {
      setState(() {
        _filter = '';
        _searchCtrl.clear();
        _data = List.from(widget.initialData);
      });
      _syncFromBackend();
    }
  }

  Future<void> _syncFromBackend() async {
    final version = ++_loadVersion;
    final type = widget.entityType;
    setState(() {
      _loading = true;
      _loadError = null;
      _data = [];
    });
    try {
      final api = context.read<ApiClient>();
      final rows = await AdminContent.load(api, type);
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _data = rows.map((row) => AdminContent.display(type, row)).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted || version != _loadVersion) return;
      setState(() {
        _loadError = error is ApiException
            ? error.userMessage
            : 'Gagal memuat data dari backend. Periksa koneksi API.';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _getFiltered() {
    if (_filter.isEmpty) return _data;
    final q = _filter.toLowerCase();
    return _data.where((e) {
      return e.values.any((v) => v.toString().toLowerCase().contains(q));
    }).toList();
  }

  Widget _contentImage(
    String source, {
    required double height,
    BoxFit fit = BoxFit.cover,
  }) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: KamaimoImage(
        path: source,
        height: height,
        width: double.infinity,
        fit: fit,
        errorWidget: _imageFallback(height),
      ),
    );
  }

  Widget _imageFallback(double height) => Container(
    height: height,
    width: double.infinity,
    color: AppColors.surfaceElevated,
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.image_outlined, color: AppColors.textTertiary, size: 28),
        SizedBox(height: 4),
        Text(
          'Gambar belum tersedia',
          style: TextStyle(fontSize: 11, color: AppColors.textTertiary),
        ),
      ],
    ),
  );

  void _showFullImage(String source, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black87,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.72,
                maxWidth: MediaQuery.sizeOf(context).width * 0.9,
              ),
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: KamaimoImage(
                    path: source,
                    fit: BoxFit.contain,
                    errorWidget: _imageFallback(220),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _showForm([Map<String, dynamic>? item]) async {
    final type = widget.entityType;
    final api = context.read<ApiClient>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) {
        Future<void> save(Map<String, dynamic> body) => item == null
            ? AdminContent.create(api, type, body)
            : AdminContent.update(api, type, item['id'], body);
        final row = item?['raw'] as Map<String, dynamic>?;
        return type == 'desaWisata'
            ? DesaWisataFormDialog(api: api, row: row, onSave: save)
            : type == 'jarakDesa'
            ? JarakDesaFormDialog(api: api, row: row, onSave: save)
            : AdminEntityFormDialog(
                title: widget.title,
                entityType: type,
                api: api,
                row: row,
                onSave: save,
              );
      },
    );
    if (saved == true && mounted) {
      await _syncFromBackend();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              item == null
                  ? 'Data berhasil ditambahkan.'
                  : 'Data berhasil diperbarui.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final api = context.read<ApiClient>();
    final type = widget.entityType;
    var saving = false;
    String? error;
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Yakin ingin menghapus "${item['name']}"?'),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: AppColors.error)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await AdminContent.delete(api, type, item['id']);
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext, true);
                        }
                      } catch (failure) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            error = failure is ApiException
                                ? failure.userMessage
                                : 'Gagal menghapus data.';
                            saving = false;
                          });
                        }
                      }
                    },
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                backgroundColor: AppColors.error,
              ),
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Hapus'),
            ),
          ],
        ),
      ),
    );
    if (deleted == true && mounted) {
      await _syncFromBackend();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Data berhasil dihapus.')));
      }
    }
  }

  void _showReplyDialog(Map<String, dynamic> item) {
    final raw = item['raw'] as Map<String, dynamic>? ?? {};
    final currentReply = item['balasanAdmin'] ?? raw['balasan_admin'] ?? '';
    final ctrl = TextEditingController(text: currentReply.toString());
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Balas Ulasan: ${item['name'] ?? 'Pengunjung'}'),
          content: SizedBox(
            width: MediaQuery.sizeOf(context).width < 500 ? double.maxFinite : 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Komentar Pengunjung (${item['tag'] ?? ''}):',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '"${item['desc'] ?? ''}"',
                        style: const TextStyle(fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tanggapan Resmi Pengelola / Dinas Pariwisata:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.pine900,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: ctrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Tuliskan tanggapan atau terima kasih atas masukan pengunjung...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final text = ctrl.text.trim();
                      if (text.isEmpty) return;
                      setDialogState(() => saving = true);
                      try {
                        final api = context.read<ApiClient>();
                        await AdminContent.update(api, 'ulasan', item['id'], {
                          'balasan_admin': text,
                        });
                        if (mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Balasan admin berhasil disimpan dan dipublikasikan!'),
                              backgroundColor: AppColors.pine700,
                            ),
                          );
                          _syncFromBackend();
                        }
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal menyimpan balasan: $e'),
                              backgroundColor: AppColors.error,
                            ),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(backgroundColor: AppColors.pine700),
              child: saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Kirim Balasan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailInfoRow(String label, dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text == 'null') return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
          const SizedBox(height: 2),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: AppColors.textPrimary,
              fontFamily: 'PlusJakartaSans',
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildFullDetailRows(Map<String, dynamic> raw) {
    const labelMap = <(String, String)>[
      ('namaDesa_en', 'Nama Wisata (Inggris)'),
      ('lokasi_en', 'Lokasi (Inggris)'),
      ('jenisDesa', 'Jenis Desa'),
      ('kategori', 'Kategori'),
      ('wilayah', 'Wilayah'),
      ('deskripsi_en', 'Deskripsi (Inggris)'),
      ('description_en', 'Deskripsi Event (Inggris)'),
      ('startdate', 'Tanggal Mulai'),
      ('enddate', 'Tanggal Selesai'),
      ('durasi', 'Durasi'),
      ('tipe', 'Tipe Paket'),
      ('fasilitas', 'Fasilitas'),
      ('kontak', 'Kontak / WhatsApp'),
      ('telepon', 'Telepon'),
      ('jumlah_kamar', 'Jumlah Kamar'),
      ('jumlah_tempatTidur', 'Jumlah Tempat Tidur'),
      ('harga_minimum', 'Harga Minimum'),
      ('harga_maximum', 'Harga Maksimum'),
      ('website', 'Website'),
      ('link_gmaps', 'Tautan Google Maps'),
      ('maps_url', 'Tautan Google Maps'),
      ('latitude', 'Latitude'),
      ('longitude', 'Longitude'),
      ('rating', 'Rating'),
      ('total_ulasan', 'Total Ulasan'),
      ('rating_count', 'Jumlah Rating'),
      ('link_video', 'Link Video'),
      ('jalur_laut', 'Jalur Laut'),
      ('jalur_darat', 'Jalur Darat'),
      ('jalur_udara', 'Jalur Udara'),
      ('username', 'Username'),
      ('role', 'Role'),
      ('jenis_kelamin', 'Jenis Kelamin'),
    ];
    return [
      for (final entry in labelMap)
        if (raw.containsKey(entry.$1))
          _detailInfoRow(entry.$2, raw[entry.$1]),
    ];
  }

  void _showDetail(Map<String, dynamic> item) {
    final raw = item['raw'] as Map<String, dynamic>? ?? {};
    final fullRows = _buildFullDetailRows(raw);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        contentPadding: const EdgeInsets.all(20),
        title: Text(
          item['name'] as String? ?? 'Detail',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            fontFamily: 'PlusJakartaSans',
          ),
        ),
        content: SizedBox(
          width: MediaQuery.sizeOf(context).width < 580 ? double.maxFinite : 520,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.72,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item['image'] != null) ...[
                    GestureDetector(
                      onTap: () => _showFullImage(
                        item['image'] as String,
                        item['name'] as String? ?? 'Pratinjau Foto',
                      ),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: _contentImage(
                                item['image'] as String,
                                height: 240,
                                fit: BoxFit.contain,
                              ),
                            ),
                            Positioned(
                              right: 8,
                              bottom: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.zoom_in_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Lihat Full',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (item['badge'] != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item['badge'] as String,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emerald600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (item['loc'] != null)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: AppColors.pine500,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item['loc'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (item['price'] != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      item['price'] as String,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.pine700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  if ((item['desc'] as String? ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      item['desc'] as String,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.5,
                        color: AppColors.textBody,
                      ),
                    ),
                  ],
                  if (item['dariPalu'] != null) ...[
                    const Divider(height: 20),
                    const Text(
                      'Dari Palu:',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item['dariPalu'] as String,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Dari Luwuk:',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item['dariLuwuk'] as String,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (item['extra'] != null) ...[
                    const Divider(height: 20),
                    Text(
                      'Fasilitas / Info: ${item['extra']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.pine700,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (fullRows.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text(
                      'Informasi Lengkap',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.pine900,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...fullRows,
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          if (widget.entityType != 'adminUser')
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _showForm(item);
              },
              child: const Text(
                'Edit',
                style: TextStyle(fontFamily: 'PlusJakartaSans'),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'Tutup',
              style: TextStyle(fontFamily: 'PlusJakartaSans'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFiltered();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header title & count
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                  Text(
                    _loading
                        ? 'Memuat data backend...'
                        : _loadError != null
                        ? 'Data gagal dimuat'
                        : '${filtered.length} Konten Terdaftar',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: () => _showForm(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text(
                      'Tambah Data',
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.pine700,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Muat ulang data',
                    onPressed: _syncFromBackend,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Search box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _filter = v),
              decoration: InputDecoration(
                hintText: 'Cari ${widget.title.toLowerCase()}...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontFamily: 'PlusJakartaSans',
                  color: AppColors.textTertiary,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 20),
          // List / Grid kartu
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_loadError != null)
            Center(
              child: Column(
                children: [
                  Text(
                    _loadError!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  TextButton(
                    onPressed: _syncFromBackend,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          else if (filtered.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(40),
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 48,
                      color: AppColors.textTertiary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _filter.isEmpty
                          ? 'Belum ada ${widget.title.toLowerCase()} di backend.'
                          : 'Tidak ada ${widget.title.toLowerCase()} yang cocok.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontFamily: 'PlusJakartaSans',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 16),
              itemBuilder: (_, i) => _buildItemCard(filtered[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item) {
    final hasImage = item['image'] != null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.pine900.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage)
            GestureDetector(
              onTap: () => _showFullImage(
                item['image'] as String,
                item['name'] as String? ?? 'Pratinjau Foto',
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: Stack(
                  children: [
                    _contentImage(item['image'] as String, height: 180),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.fullscreen_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Lihat Full',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (item['badge'] != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald100,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item['badge'] as String,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.emerald600,
                            letterSpacing: 0.3,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (item['tag'] != null)
                      Flexible(
                        child: Text(
                          item['tag'] as String,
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
                const SizedBox(height: 8),
                Text(
                  item['name'] as String? ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.pine900,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
                if (item['loc'] != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_rounded,
                        size: 13,
                        color: AppColors.pine500,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          item['loc'] as String,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                      ),
                      if (item['rating'] != null) ...[
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.star_rounded,
                          size: 14,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          item['rating'] as String,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'PlusJakartaSans',
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  item['desc'] as String? ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textBody,
                    height: 1.4,
                    fontFamily: 'PlusJakartaSans',
                  ),
                ),
                if (item['price'] != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    item['price'] as String,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.pine700,
                      fontFamily: 'PlusJakartaSans',
                    ),
                  ),
                ],
                if (item['balasanAdmin'] != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.emerald50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.emerald100),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.reply_rounded, size: 14, color: AppColors.pine700),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Balasan Admin: ${item['balasanAdmin']}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.pine900,
                              fontFamily: 'PlusJakartaSans',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (widget.entityType == 'ulasan')
                      FilledButton.icon(
                        onPressed: () => _showReplyDialog(item),
                        icon: const Icon(Icons.reply_rounded, size: 14),
                        label: Text(
                          item['balasanAdmin'] != null ? 'Ubah Balasan' : 'Balas Ulasan',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          backgroundColor: AppColors.pine700,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    OutlinedButton(
                      onPressed: () => _showDetail(item),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Detail',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      key: Key('admin-edit-${item['id']}'),
                      onPressed: () => _showForm(item),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    FilledButton(
                      onPressed: () => _confirmDelete(item),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 36),
                        backgroundColor: AppColors.error.withValues(alpha: 0.1),
                        foregroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Hapus',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }
}
