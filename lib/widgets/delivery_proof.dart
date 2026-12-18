import 'dart:convert';
import 'package:flutter/material.dart';

class DeliveryProof extends StatelessWidget {
  const DeliveryProof({super.key, required this.photo});
  final String photo;
  @override
  Widget build(BuildContext context) {
    try {
      return Image.memory(
        base64Decode(photo),
        errorBuilder: (_, _, _) => const Text('Photo unavailable'),
      );
    } on FormatException {
      return const Text('Photo unavailable');
    }
  }
}
