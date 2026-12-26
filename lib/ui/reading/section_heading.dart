import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../content/content.dart';
import '../../providers.dart';
import '../type.dart';
import 'heading.dart';

class SectionHeading extends ConsumerWidget {
  const SectionHeading(this.id, {super.key});

  final SectionId id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref
        .watch(sectionsProvider)
        .firstWhere((section) => section.id == id);
    return Heading(section.title, level: 2, style: context.type.sectionHeading);
  }
}
