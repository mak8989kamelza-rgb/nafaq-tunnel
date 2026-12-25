import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/tunnel_config.dart';
import '../services/config_store.dart';
import '../services/vpn_bridge.dart';
import 'config_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ConfigStore _store = ConfigStore();
  List<TunnelConfig> _configs = <TunnelConfig>[];
  String? _selectedId;
  bool _loading = true;
  bool _busy = false;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final List<TunnelConfig> configs = await _store.loadConfigs();
    final String? selected = await _store.loadSelectedId();
    final bool running = await VpnBridge.isRunning();
    if (!mounted) return;
    setState(() {
      _configs = configs;
      _selectedId = selected ?? (configs.isEmpty ? null : configs.first.id);
      _running = running;
      _loading = false;
    });
  }

  TunnelConfig? get _selected {
    if (_configs.isEmpty) return null;
    for (final TunnelConfig config in _configs) {
      if (config.id == _selectedId) return config;
    }
    return _configs.first;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Future<void> _importConfig() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final PickedConfigFile? picked = await VpnBridge.pickConfigFile();
      if (picked == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final TunnelConfig config = ConfigParser.parse(fileName: picked.name, content: picked.content);
      final List<TunnelConfig> updated = <TunnelConfig>[..._configs, config];
      await _store.saveConfigs(updated);
      await _store.saveSelectedId(config.id);
      if (!mounted) return;
      setState(() {
        _configs = updated;
        _selectedId = config.id;
        _busy = false;
      });
      _toast(config.hasServer ? 'اتضاف: ${config.name}' : 'اتضاف، بس مش لاقي فيه سيرفر واضح');
    } on VpnBridgeException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('حصل خطأ وأنا بستورد الملف');
    }
  }

  Future<void> _toggleConnection() async {
    if (_busy) return;
    if (_running) {
      setState(() => _busy = true);
      try {
        await VpnBridge.stop();
      } on VpnBridgeException catch (e) {
        if (!mounted) return;
        setState(() => _busy = false);
        _toast(e.message);
        return;
      }
      if (!mounted) return;
      setState(() {
        _running = false;
        _busy = false;
      });
      _toast('اتفصل');
      return;
    }

    if (_selected == null) {
      _toast('استورد ملف إعداد واختاره الأول');
      return;
    }

    setState(() => _busy = true);
    try {
      final bool granted = await VpnBridge.requestPermission();
      if (!granted) {
        if (!mounted) return;
        setState(() => _busy = false);
        _toast('من غير إذن الـVPN مفيش اتصال');
        return;
      }
      await VpnBridge.start();
      if (!mounted) return;
      setState(() {
        _running = true;
        _busy = false;
      });
      _toast('الإذن اتاخد — البروتوكول لسه مش متفعّل في النسخة دي');
    } on VpnBridgeException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast('حصل خطأ وأنا بحاول أشغّل الـVPN');
    }
  }

  Future<void> _selectConfig(TunnelConfig config) async {
    await _store.saveSelectedId(config.id);
    if (!mounted) return;
    setState(() => _selectedId = config.id);
    _toast('اتختار: ${config.name}');
  }

  Future<void> _deleteConfig(TunnelConfig config) async {
    final List<TunnelConfig> updated =
        _configs.where((TunnelConfig item) => item.id != config.id).toList();
    await _store.saveConfigs(updated);
    final String? nextSelected =
        _selectedId == config.id ? (updated.isEmpty ? null : updated.first.id) : _selectedId;
    await _store.saveSelectedId(nextSelected);
    if (!mounted) return;
    setState(() {
      _configs = updated;
      _selectedId = nextSelected;
    });
    _toast('اتحذف: ${config.name}');
  }

  Future<void> _openDetails(TunnelConfig config) async {
    final ConfigDetailAction? action = await Navigator.of(context).push<ConfigDetailAction>(
      MaterialPageRoute<ConfigDetailAction>(
        builder: (_) => ConfigDetailScreen(
          config: config,
          isSelected: config.id == _selected?.id,
        ),
      ),
    );
    if (action == ConfigDetailAction.deleted) {
      await _deleteConfig(config);
    } else if (action == ConfigDetailAction.selected) {
      await _selectConfig(config);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
            : RefreshIndicator(
                color: AppColors.accent,
                backgroundColor: AppColors.surface,
                onRefresh: _bootstrap,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
                  children: <Widget>[
                    _header(),
                    const SizedBox(height: 20),
                    _statusCard(),
                    const SizedBox(height: 14),
                    _notice(),
                    const SizedBox(height: 24),
                    _configsHeader(),
                    const SizedBox(height: 12),
                    if (_configs.isEmpty) _emptyState() else ..._configs.map(_configTile),
                    const SizedBox(height: 22),
                    _roadmap(),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _busy ? null : _importConfig,
        backgroundColor: AppColors.accent,
        foregroundColor: const Color(0xFF04231F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: <Color>[AppColors.accent, AppColors.accent2],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
          ),
          child: const Icon(Icons.wifi_tethering_rounded, color: Color(0xFF04231F), size: 24),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('نفق', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            SizedBox(height: 2),
            Text(
              'عميل ترنل عربي · نسخة تجريبية',
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.stroke),
          ),
          child: const Text('v0.1', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ),
      ],
    );
  }

  Widget _statusCard() {
    final Color accent = _running ? AppColors.danger : AppColors.accent;
    final TunnelConfig? selected = _selected;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF11212A), Color(0xFF0B1116)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                _running ? 'متصل' : 'غير متصل',
                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                selected == null ? 'مفيش إعداد مختار' : selected.protocol,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GestureDetector(
            onTap: _busy ? null : _toggleConnection,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 148,
              height: 148,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: <Color>[
                    accent.withValues(alpha: 0.22),
                    accent.withValues(alpha: 0.03),
                  ],
                ),
                border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.6),
                boxShadow: <BoxShadow>[
                  BoxShadow(color: accent.withValues(alpha: 0.18), blurRadius: 34, spreadRadius: 2),
                ],
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (_busy)
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(strokeWidth: 2.6, color: accent),
                      )
                    else
                      Icon(Icons.power_settings_new_rounded, size: 46, color: accent),
                    const SizedBox(height: 10),
                    Text(
                      _busy ? 'لحظة…' : (_running ? 'افصل' : 'اتصل'),
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            selected == null
                ? 'استورد ملف إعداد الأول عشان تقدر تتصل'
                : 'الإعداد المختار: ${selected.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _notice() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.amber.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.amber.withValues(alpha: 0.25)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline_rounded, color: AppColors.amber, size: 19),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'النسخة دي بتجهّز الواجهة وإذن الـVPN بس. البروتوكول والتوصيل الفعلي لسه مش متبني، فمفيش ترافيك هيمشي دلوقتي.',
              style: TextStyle(fontSize: 12, height: 1.65, color: AppColors.amber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _configsHeader() {
    return Row(
      children: <Widget>[
        const Text('الإعدادات المحفوظة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${_configs.length}',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
        const Spacer(),
        TextButton.icon(
          onPressed: _busy ? null : _importConfig,
          icon: const Icon(Icons.file_upload_outlined, size: 17),
          label: const Text('استيراد', style: TextStyle(fontSize: 12.5)),
          style: TextButton.styleFrom(foregroundColor: AppColors.accent),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(color: AppColors.surfaceAlt, shape: BoxShape.circle),
            child: const Icon(Icons.folder_open_rounded, color: AppColors.textMuted, size: 26),
          ),
          const SizedBox(height: 12),
          const Text('مفيش إعدادات محفوظة',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text(
            'استورد ملف .hc أو .ovpn أو .conf أو .json من موبايلك، وهيتحفظ هنا.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _importConfig,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('استورد ملف إعداد'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accent,
              side: BorderSide(color: AppColors.accent.withValues(alpha: 0.5)),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _configTile(TunnelConfig config) {
    final bool selected = config.id == _selected?.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? AppColors.surfaceAlt : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDetails(config),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected ? AppColors.accent.withValues(alpha: 0.45) : AppColors.stroke,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.stroke),
                  ),
                  child: const Icon(Icons.dns_rounded, size: 19, color: AppColors.accent2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        config.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${config.endpoint} · ${config.protocol}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle_rounded, color: AppColors.accent, size: 20)
                else
                  const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roadmap() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text('اللي جاي في النسخ اللي بعده',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _roadmapRow('١', 'بروتوكول حقيقي يوصّل الترافيك (HTTP Custom / OpenVPN / V2Ray)'),
          _roadmapRow('٢', 'سيرفرات وإدارة حسابات'),
          _roadmapRow('٣', 'إحصاءات سرعة واستهلاك'),
        ],
      ),
    );
  }

  Widget _roadmapRow(String step, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(step, style: const TextStyle(fontSize: 10.5, color: AppColors.accent)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
