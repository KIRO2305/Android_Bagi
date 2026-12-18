import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/kit_store.dart';
import '../services/local_cache.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _budget;

  @override
  void initState() {
    super.initState();
    _budget = TextEditingController(
      text: (context.read<KitStore>().budget / 100).toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  int? _cents(String raw) {
    final text = raw.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d{1,6}(\.\d{1,2})?$').hasMatch(text)) return null;
    final cents = (double.parse(text) * 100).round();
    return cents > 0 && cents <= LocalCache.maxBudget ? cents : null;
  }

  Future<void> _apply() async {
    if (!_form.currentState!.validate()) return;
    final kit = context.read<KitStore>();
    kit.setBudget(_cents(_budget.text)!);
    await kit.saved;
    if (!mounted) return;
    if (kit.storageError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Changes are only available for this session.'),
        ),
      );
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final kit = context.watch<KitStore>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings', overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  SwitchListTile.adaptive(
                    key: const Key('dark-mode'),
                    contentPadding: EdgeInsets.zero,
                    value: kit.isDark,
                    title: const Text('Dark mode'),
                    onChanged: (v) => context.read<KitStore>().changeTheme(v),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Semester budget',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Set a spending limit in US dollars. You can still add items if you go over.',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('budget-input'),
                    controller: _budget,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Limit (USD)',
                      prefixText: r'$ ',
                    ),
                    validator: (v) => _cents(v ?? '') == null
                        ? 'Enter 0.01 to 999999.99'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: kit.saving ? null : _apply,
                    child: const Text('Save budget'),
                  ),
                  if (kit.storageError)
                    const Text(
                      'Storage is unavailable. Changes may be lost on restart.',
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
