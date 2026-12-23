// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:supply_chain/supply_chain.dart';
import 'package:test/test.dart';

void main() {
  test('addTo(scope) creates a node that produces without a tick', () async {
    final scope = Scope.root(key: 'garden', scm: Scm());
    final water = const NodeBluePrint<int>(
      key: 'water',
      initialProduct: 30,
    ).addTo(scope);
    final double = NodeBluePrint<int>(
      key: 'double',
      initialProduct: 0,
      suppliers: const ['water'],
      produce: (components, _, _) => (components.first as int) * 2,
    ).addTo(scope);

    water.product = 50;
    await Future<void>.delayed(Duration.zero);
    expect(double.product, 100);
  });
}
