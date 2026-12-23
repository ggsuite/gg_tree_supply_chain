// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:test/test.dart' show expect, group, test;

void main() {
  group('GgTreeSupplyChain', () {
    test('greets with the greeting', () {
      expect(const GgTreeSupplyChain(greeting: 'Hi').greet('Ada'), 'Hi, Ada!');
    });

    test('example() greets with Hello', () {
      expect(GgTreeSupplyChain.example().greet('Ada'), 'Hello, Ada!');
      expect(GgTreeSupplyChain.example(greeting: 'Hey').greeting, 'Hey');
    });
  });
}
