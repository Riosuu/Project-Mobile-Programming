import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import '../db_helper.dart';
import '../models.dart';
import 'dart:math';

class DrawScreen extends StatefulWidget {
  final Prize prize;
  const DrawScreen({super.key, required this.prize});

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  final ConfettiController _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  Participant? _selectedWinner;
  bool _isDrawing = false;

  Future<void> _runDraw() async {
    if (_isDrawing) return;

    setState(() => _isDrawing = true);

    // Simulate spinning/animation
    await Future.delayed(const Duration(seconds: 3));

    // Get all participants
    final participants = await DatabaseHelper.instance.readAllParticipants();
    if (participants.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada peserta!')),
        );
        setState(() => _isDrawing = false);
        return;
      }

    // Random winner
    final random = Random();
    _selectedWinner = participants[random.nextInt(participants.length)];

    // Save result
    final drawId = 'DRAW_${DateTime.now().millisecondsSinceEpoch}';
    final result = DrawResult(
      drawId: drawId,
      prizeId: widget.prize.id!,
      winnerId: _selectedWinner!.id!,
      drawDate: DateTime.now(),
    );
    await DatabaseHelper.instance.saveDrawResult(result);

    _confettiController.play(); // Confetti!

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pemenang: ${_selectedWinner!.name}'),
          backgroundColor: Colors.green,
        ),
      );
    }

    setState(() => _isDrawing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jalankan Undian')),
      body: Stack(
        children: [
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.casino,
                        size: 100,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.prize.name,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Hadiah: ${_selectedWinner?.name ?? "TBD"}',
                        style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton(
                        onPressed: _isDrawing ? null : _runDraw,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                        ),
                        child: _isDrawing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('JALANKAN UNDIAN', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: 0.5,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
