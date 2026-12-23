#!/usr/bin/env dart

// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

// ignore_for_file: avoid_print

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:gg_tree_supply_chain/gg_tree_supply_chain.dart';
import 'package:supply_chain/supply_chain.dart';

Future<void> main() async {
  final basil = Tree<Json>(key: 'basil', data: {});
  final herbs = Tree<Json>(
    key: 'herbs',
    data: {'water': 30},
    children: [basil],
  );
  final scope = Scope.root(key: 'garden', scm: Scm());
  final bridge = TreeSupplyChain(tree: herbs, parent: scope);

  // The basil has no water of its own, so it takes the one of the herbs
  TreeSupplyChain.addValue<int>(
    scope: scope,
    key: 'water',
    node: basil,
    path: 'water',
    initial: 0,
  );
  NodeBluePrint<Object?>(
    key: 'minutes',
    initialProduct: null,
    suppliers: const ['water'],
    produce: (components, _, _) => (components.first as int) ~/ 5,
  ).addTo(scope);
  TreeSupplyChain.addSink(
    scope: scope,
    key: 'writeMinutes',
    supplier: 'minutes',
    node: basil,
    path: 'minutes',
  );

  herbs.set('./#water', 50);
  await Future<void>.delayed(Duration.zero);
  print('${basil.data['minutes']} minutes');
  bridge.dispose();
}
