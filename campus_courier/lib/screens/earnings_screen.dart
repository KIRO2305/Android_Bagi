import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/delivery_store.dart';
import '../models/delivery.dart';
import 'job_screen.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsState();
}

class _EarningsState extends State<EarningsScreen> {
  Timer? timer;
  String query = '';
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = context.watch<DeliveryStore>().orders.where(
      (o) => o.isMine && o.isDelivered,
    );
    final today = done
        .where(
          (o) => DateUtils.isSameDay(
            DateTime.tryParse(o.finished)?.toLocal(),
            DateTime.now(),
          ),
        )
        .length;
    final filtered = done.where(
      (o) => '${o.address} ${o.items}'.toLowerCase().contains(query),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Доход и история')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            'Сегодня  •  ${today * Delivery.deliveryFee} ₸',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text('Доставок за день — $today'),
          Text('За всё время — ${done.length * Delivery.deliveryFee} ₸'),
          const SizedBox(height: 18),
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Адрес или товар',
            ),
            onChanged: (v) {
              timer?.cancel();
              timer = Timer(const Duration(milliseconds: 350), () {
                if (mounted) setState(() => query = v.trim().toLowerCase());
              });
            },
          ),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('Нет завершённых заказов по этому запросу'),
            ),
          for (final o in filtered)
            Card(
              child: ListTile(
                title: Text(o.address),
                subtitle: Text('${o.items}\n+1 000 ₸'),
                isThreeLine: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => JobScreen(id: o.id)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
