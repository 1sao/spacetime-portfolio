import 'package:flutter/widgets.dart';

extension KeyRenderBox on GlobalKey {
  RenderBox? get renderBox => currentContext?.findRenderObject() as RenderBox?;
}
