import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Member controller removal and safe disposal test', () async {
    // Simulates the controller lifecycle during member addition and removal
    final members = <Map<String, dynamic>>[];
    final controllersToDispose = <TextEditingController>[];

    Map<String, dynamic> createMember(int number) {
      return {
        'memberNumber': number,
        'controllers': {
          'firstName': TextEditingController(text: 'First $number'),
          'lastName': TextEditingController(text: 'Last $number'),
        },
      };
    }

    // Step 1: Initialize with 1 member
    members.add(createMember(1));
    expect(members.length, 1);

    // Step 2: User enters 5 rapidly -> count increases to 5
    for (int i = members.length; i < 5; i++) {
      members.add(createMember(i + 1));
    }
    expect(members.length, 5);

    // Step 3: User enters 10 -> count increases to 10
    for (int i = members.length; i < 10; i++) {
      members.add(createMember(i + 1));
    }
    expect(members.length, 10);

    // Step 4: User clears / types 1 -> count decreases from 10 to 1
    const newCount = 1;
    for (int i = members.length - 1; i >= newCount; i--) {
      final member = members[i];
      for (var controller in (member['controllers'] as Map).values) {
        if (controller is TextEditingController) {
          controllersToDispose.add(controller);
        }
      }
      members.removeAt(i);
    }

    expect(members.length, 1);
    expect(controllersToDispose.length, 18); // 9 members * 2 controllers

    // Verify all controllers are still intact and not disposed prematurely
    for (final controller in controllersToDispose) {
      expect(controller.text.isNotEmpty, true);
    }

    // Now safely dispose post-frame
    for (final controller in controllersToDispose) {
      controller.dispose();
    }
    controllersToDispose.clear();
  });
}
