import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/delivery.dart';
import '../providers/delivery_store.dart';
import '../providers/theme_store.dart';
import '../services/device_preferences.dart';
import '../widgets/route_map.dart';
import 'job_screen.dart';
import 'earnings_screen.dart';

class CourierScreen extends StatefulWidget {
  const CourierScreen({super.key});
  @override
  State<CourierScreen> createState() => _CourierScreenState();
}

class _CourierScreenState extends State<CourierScreen>
    with WidgetsBindingObserver {
  Timer? _timer;
  bool _camera = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
  }

  void _poll() {
    if (!mounted ||
        _camera ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final s = context.read<DeliveryStore>();
    if (s.online) unawaited(s.refresh(quiet: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _poll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _action(Delivery o) async {
    final s = context.read<DeliveryStore>();
    if (o.status == 'accepted' && !s.started) {
      await s.start(o.id);
      return;
    }
    String photo = '';
    if (o.status == 'in_transit') {
      if (_camera) return;
      setState(() => _camera = true);
      try {
        final data = await DevicePreferences.channel.invokeMethod<String>(
          'photo',
        );
        if (data == null || data.isEmpty || !mounted) return;
        photo = data;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Камера недоступна. Проверь настройки эмулятора.'),
            ),
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _camera = false);
      }
    }
    final success = await s.advance(o, photo: photo);
    if (mounted && success && photo.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Доставлено  •  +1 000 ₸')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<DeliveryStore>();
    final o = s.current;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? mint : green;
    final drop = o?.status == 'in_transit';
    final leg = o == null
        ? Leg.idle
        : drop
        ? Leg.dropoff
        : s.started
        ? Leg.pickup
        : Leg.offer;
    final now = DateTime.now();
    final count = s.orders.where((d) {
      final t = DateTime.tryParse(d.finished)?.toLocal();
      return d.isMine &&
          d.isDelivered &&
          t != null &&
          DateUtils.isSameDay(now, t);
    }).length;
    final disabled = s.busy || s.sending || _camera;
    final toggle = s.active == null && !s.sending ? s.toggle : null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: RefreshIndicator(
              onRefresh: () => s.refresh(),
              color: accent,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: toggle,
                          borderRadius: BorderRadius.circular(15),
                          child: Row(
                            children: [
                              Switch(
                                value: s.online,
                                activeTrackColor: green,
                                activeThumbColor: Colors.white,
                                onChanged: toggle == null
                                    ? null
                                    : (_) => toggle(),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  s.online ? 'На линии' : 'Не на линии',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: s.online ? accent : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Тема',
                        onPressed: () =>
                            context.read<ThemeStore>().changeTheme(!dark),
                        icon: Icon(
                          dark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Доход и история',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => const EarningsScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.receipt_long_outlined),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  RouteMap(leg),
                  const SizedBox(height: 12),
                  if (s.busy || s.sending)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  if (s.error != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Text(s.error!),
                            TextButton(
                              onPressed: disabled ? null : () => s.refresh(),
                              child: const Text('Повторить · Retry'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (s.cacheFailed)
                    const Text('Не удалось сохранить заказы на устройстве.'),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (o == null) ...[
                            Text(
                              s.online ? 'Ищем заказы' : 'Готов к смене?',
                              style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              s.online
                                  ? 'Новый заказ появится здесь автоматически.'
                                  : 'Выйди на линию, чтобы получать заказы из Campus Store.',
                            ),
                            const SizedBox(height: 18),
                            if (s.online && s.skippedAny)
                              TextButton(
                                onPressed: s.restoreOffers,
                                child: const Text('Вернуть пропущенные'),
                              ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: green,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: toggle,
                              child: Text(
                                s.online ? 'Завершить смену' : 'Выйти на линию',
                              ),
                            ),
                          ] else ...[
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              runSpacing: 6,
                              children: [
                                Text(
                                  o.isAvailable
                                      ? 'Новый заказ'
                                      : drop
                                      ? 'К клиенту · B'
                                      : s.started
                                      ? 'В магазин · A'
                                      : 'Заказ принят',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text(
                                  '1 000 ₸',
                                  style: TextStyle(
                                    fontSize: 27,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.8,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _Stop('A', 'Забрать', pickup, !drop),
                            const SizedBox(height: 12),
                            _Stop('B', 'Доставить', o.address, drop),
                            const Divider(height: 26),
                            InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => JobScreen(id: o.id),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 20,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        o.items,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                if (o.isAvailable) ...[
                                  Expanded(
                                    flex: 5,
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(0, 52),
                                        foregroundColor: accent,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),
                                      onPressed: disabled
                                          ? null
                                          : () => s.skip(o.id),
                                      child: const Text(
                                        'Пропустить',
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  flex: 6,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 52),
                                      backgroundColor: green,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                    ),
                                    onPressed: disabled
                                        ? null
                                        : () => _action(o),
                                    child: Text(
                                      o.isAvailable
                                          ? 'Принять'
                                          : drop
                                          ? 'Фото и завершение'
                                          : s.started
                                          ? 'Забрал'
                                          : 'Старт',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const EarningsScreen(),
                      ),
                    ),
                    style: TextButton.styleFrom(foregroundColor: accent),
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    label: Text(
                      'Сегодня  •  ${count * Delivery.deliveryFee} ₸  ·  История',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop(this.letter, this.label, this.address, this.active);
  final String letter, label, address;
  final bool active;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(
        radius: 17,
        backgroundColor: letter == 'A' ? green : gold,
        foregroundColor: letter == 'A' ? Colors.white : Colors.black87,
        child: Text(
          letter,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(
              address,
              style: TextStyle(
                fontSize: 16,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
