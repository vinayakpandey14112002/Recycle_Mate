// OrderTimelinePage.dart
// Ultra-premium neon / glassmorphism timeline (StatefulWidget).
// Input: final Map<String, dynamic> orderData

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // for formatting timestamp if present

class OrderTimelinePage extends StatefulWidget {
  final Map<String, dynamic> orderData;

  const OrderTimelinePage({super.key, required this.orderData});

  @override
  State<OrderTimelinePage> createState() => _OrderTimelinePageState();
}

class _OrderTimelinePageState extends State<OrderTimelinePage> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _stagger;

  final List<String> steps = ["Pending", "Assigned", "Accepted", "Picked Up", "Completed"];

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

    _stagger = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String statusValue() {
    return (widget.orderData['status'] ?? 'Pending').toString();
  }

  int currentStepIndex() {
    final idx = steps.indexOf(statusValue());
    return idx < 0 ? 0 : idx;
  }

  Color colorForStep(int index) {
    final s = statusValue();
    if (s == 'Rejected') return Colors.redAccent;
    final current = currentStepIndex();
    if (index < current) return const Color(0xFF00E676);
    if (index == current) return const Color(0xFF00B0FF);
    return Colors.grey.shade700;
  }

  IconData iconForStep(String step) {
    switch (step) {
      case "Pending":
        return Icons.hourglass_bottom;
      case "Assigned":
        return Icons.person_search;
      case "Accepted":
        return Icons.check_circle_outline;
      case "Picked Up":
        return Icons.local_shipping;
      case "Completed":
        return Icons.verified_rounded;
      default:
        return Icons.circle;
    }
  }

  String formattedTimestamp(dynamic ts) {
    if (ts == null) return "";
    try {
      final date = (ts is DateTime) ? ts : (ts is Map ? null : ts);
      if (date is DateTime) {
        return DateFormat('dd MMM yyyy, hh:mm a').format(date);
      }
      return ts.toString();
    } catch (_) {
      return ts.toString();
    }
  }

  Widget buildGlassyCard(Widget child, {double blur = 8, EdgeInsets? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding ?? const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.45),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }

  Widget glowingDot(Color color, bool active, int delayIndex) {
    return AnimatedBuilder(
      animation: _stagger,
      builder: (context, child) {
        final t = (_stagger.value - (delayIndex * 0.08)).clamp(0.0, 1.0);
        final scale = active ? (1 + 0.08 * t) : (0.9 + 0.1 * t);
        final blur = active ? (18.0 * t) : (4.0 * t);
        return Transform.scale(
          scale: scale,
          child: Container(
            width: active ? 26 : 20,
            height: active ? 26 : 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              boxShadow: active
                  ? [
                      BoxShadow(color: color.withOpacity(0.45), blurRadius: 14 + blur),
                      BoxShadow(color: color.withOpacity(0.18), blurRadius: 30 + blur),
                    ]
                  : [BoxShadow(color: Colors.black.withOpacity(0.6), blurRadius: 6)],
              border: Border.all(color: Colors.white.withOpacity(0.12), width: 1.5),
            ),
            child: Center(
              child: Icon(
                iconForStep(steps[delayIndex]),
                color: Colors.white,
                size: active ? 14 : 12,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildVerticalProgressLine(int stepCount) {
    final current = currentStepIndex();
    final progress = (current + 1) / stepCount;
    return SizedBox(
      width: 64,
      child: Center(
        child: Container(
          width: 6,
          height: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white.withOpacity(0.04), Colors.white.withOpacity(0.04)],
            ),
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: progress.clamp(0.02, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF00E676), Color(0xFF00B0FF)],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildStepRow(int index, String title, bool done, String? ts) {
    final color = colorForStep(index);
    final active = index == currentStepIndex();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
            child: Column(
              children: [const SizedBox(height: 6), glowingDot(color, active || done, index)],
            ),
          ),
          Expanded(
            child: AnimatedOpacity(
              opacity: (done || active) ? 1.0 : 0.9,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOut,
              child: Transform.translate(
                offset: Offset(0, active ? -2 : 0),
                child: buildGlassyCard(
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            colors: [color.withOpacity(0.95), color.withOpacity(0.6)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                color: done || active ? Colors.white : Colors.grey[300],
                                fontSize: active ? 18 : 16,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                                shadows: active
                                    ? [
                                        Shadow(
                                          color: color.withOpacity(0.28),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (ts != null && ts.isNotEmpty)
                              Text(ts, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOut,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.14),
                          shape: BoxShape.circle,
                          border: Border.all(color: color.withOpacity(0.28)),
                        ),
                        child: Icon(iconForStep(title), color: color, size: 18),
                      ),
                    ],
                  ),
                  blur: 10,
                  padding: const EdgeInsets.all(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildCollectorCard() {
    final cName = widget.orderData['collectorName']?.toString() ?? '';
    final cPhone = widget.orderData['collectorPhone']?.toString() ?? '';
    final assignedAt = widget.orderData['assignedAt'];
    final tsStr = assignedAt != null ? formattedTimestamp(assignedAt) : '';

    if (cName.isEmpty && cPhone.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18.0),
      child: buildGlassyCard(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [Color(0xFF00B0FF), Color(0xFF00E676)]),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.45), blurRadius: 8)],
                  ),
                  child: const Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text("Phone: $cPhone", style: const TextStyle(color: Colors.white70)),
                      if (tsStr.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          "Assigned at: $tsStr",
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Call $cPhone')));
                  },
                  icon: const Icon(Icons.call, size: 18),
                  label: const Text("Call"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B0FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        blur: 12,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = statusValue();
    final idx = currentStepIndex();
    final totalSteps = steps.length;

    final createdAt = widget.orderData['createdAt'];
    final assignedAt = widget.orderData['assignedAt'];
    final acceptedAt = widget.orderData['acceptedAt'];
    final pickedUpAt = widget.orderData['pickedUpAt'];
    final completedAt = widget.orderData['completedAt'];

    final stepTimes = <String?>[
      formattedTimestamp(createdAt),
      formattedTimestamp(assignedAt),
      formattedTimestamp(acceptedAt),
      formattedTimestamp(pickedUpAt),
      formattedTimestamp(completedAt),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF05070A),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text("Order Timeline", style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8),
          child: Column(
            children: [
              // header card
              buildGlassyCard(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Status • $s",
                      style: TextStyle(
                        color: s == 'Rejected' ? Colors.redAccent : const Color(0xFF00E676),
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.orderData['userName']?.toString() ?? '',
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.orderData['address']?.toString() ?? '',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(14),
                blur: 8,
              ),
              const SizedBox(height: 16),
              // timeline + vertical line
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            width: 160,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFF00E676).withOpacity(0.06),
                                  const Color(0xFF00B0FF).withOpacity(0.04),
                                  Colors.transparent,
                                ],
                                radius: 0.8,
                                center: const Alignment(-0.6, -0.6),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // left column: vertical line
                          SizedBox(
                            width: 72,
                            child: Column(
                              children: [
                                const SizedBox(height: 4),
                                Expanded(child: buildVerticalProgressLine(totalSteps)),
                              ],
                            ),
                          ),
                          // right column: steps + collector
                          Expanded(
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Padding(
                                padding: const EdgeInsets.only(left: 6, right: 6, bottom: 36),
                                child: Column(
                                  children: [
                                    ...List.generate(totalSteps, (i) {
                                      final title = steps[i];
                                      final done = i < idx;
                                      final active = i == idx;
                                      final ts = (stepTimes[i] ?? '').isEmpty ? null : stepTimes[i];
                                      return FadeTransition(
                                        opacity: Tween<double>(begin: 0, end: 1).animate(
                                          CurvedAnimation(
                                            parent: _controller,
                                            curve: Interval(
                                              (i * 0.12).clamp(0.0, 1.0),
                                              1.0,
                                              curve: Curves.easeOut,
                                            ),
                                          ),
                                        ),
                                        child: SlideTransition(
                                          position:
                                              Tween<Offset>(
                                                begin: const Offset(0, 0.04),
                                                end: Offset.zero,
                                              ).animate(
                                                CurvedAnimation(
                                                  parent: _controller,
                                                  curve: Interval(
                                                    (i * 0.12).clamp(0.0, 1.0),
                                                    1.0,
                                                    curve: Curves.easeOut,
                                                  ),
                                                ),
                                              ),
                                          child: buildStepRow(i, title, done || active, ts),
                                        ),
                                      );
                                    }),
                                    if (widget.orderData['collectorName'] != null &&
                                        widget.orderData['collectorName'].toString().isNotEmpty)
                                      buildCollectorCard(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // footer buttons
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(const SnackBar(content: Text('Support tapped')));
                      },
                      icon: const Icon(Icons.support_agent_rounded),
                      label: const Text("Support"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF24262B),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(const SnackBar(content: Text('Details tapped')));
                      },
                      icon: const Icon(Icons.share),
                      label: const Text("Share"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF00B0FF),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
