import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../design.dart';
import '../models/patient.dart';

/// Private bytes never become a public URL or a disk-cached network image.
class PatientAvatar extends StatefulWidget {
  const PatientAvatar({
    super.key,
    required this.patient,
    required this.bytes,
    this.radius = 26,
    this.initialsStyle = AppText.cardTitle,
  });
  final Patient patient;
  final Uint8List? bytes;
  final double radius;
  final TextStyle initialsStyle;
  @override
  State<PatientAvatar> createState() => _PatientAvatarState();
}

class _PatientAvatarState extends State<PatientAvatar> {
  MemoryImage? _image;
  @override
  void initState() {
    super.initState();
    _image = widget.bytes == null ? null : MemoryImage(widget.bytes!);
  }

  @override
  void didUpdateWidget(PatientAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.bytes, oldWidget.bytes) ||
        widget.patient.id != oldWidget.patient.id) {
      _evict();
      _image = widget.bytes == null ? null : MemoryImage(widget.bytes!);
    }
  }

  void _evict() {
    final image = _image;
    if (image != null) unawaited(image.evict());
  }

  @override
  void dispose() {
    _evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(widget.patient.initials, style: widget.initialsStyle),
    );
    return Semantics(
      label: 'Ảnh đại diện của ${widget.patient.name}',
      image: true,
      excludeSemantics: true,
      child: ClipOval(
        child: SizedBox.square(
          dimension: widget.radius * 2,
          child: ColoredBox(
            color: AppColors.blueSoft,
            child: _image == null
                ? fallback
                : Image(
                    image: _image!,
                    fit: BoxFit.cover,
                    gaplessPlayback: false,
                    frameBuilder: (context, child, frame, synchronous) =>
                        frame == null ? fallback : child,
                    errorBuilder: (context, error, stack) => fallback,
                  ),
          ),
        ),
      ),
    );
  }
}
