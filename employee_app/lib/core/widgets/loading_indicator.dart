// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key, this.centered = true});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    const indicator = CircularProgressIndicator();
    return centered ? const Center(child: indicator) : indicator;
  }
}
