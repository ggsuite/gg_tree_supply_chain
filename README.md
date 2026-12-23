<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# gg_tree_supply_chain

[![pub package](https://img.shields.io/pub/v/gg_tree_supply_chain.svg)](https://pub.dev/packages/gg_tree_supply_chain)

The bridge between gg_tree and supply_chain: depend on values of a tree in the
supply chain, and write results back into the tree.

## Motivation

A `gg_tree` holds what is structured or set. A `supply_chain` computes what
follows from it, and only what is needed. Most apps need both, and a second
tree of nodes kept in step by hand is what makes that tiresome. This package
connects the two instead:

- One node of the supply chain reports the changes of the whole tree
- Filters keep everything asleep a change does not concern
- A value node delivers the effective value at a node, inherited ones too
- A sink writes a result back into the tree

## Installation

```bash
dart pub add gg_tree_supply_chain
```

## Usage

Compute the minutes a bed is watered from the water it inherits:

```dart
// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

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
```

It prints:

```text
10 minutes
```

## Limitations

- All nodes get the priority `realtime`, so nothing has to tick. Create your
  own nodes with `addTo(scope)`, which does the same. A single node with
  another priority waits for a tick
- Do not create a node per node of a tree. Connect what is computed only
- Never write to the tree while a node produces. Use a sink

## Documentation

- [API reference](https://pub.dev/documentation/gg_tree_supply_chain/latest/)
- [Changelog](CHANGELOG.md)

## Status

New. The API is used by few apps so far. Breaking changes come with a new
major version.

## License

MIT — see [LICENSE](LICENSE).
