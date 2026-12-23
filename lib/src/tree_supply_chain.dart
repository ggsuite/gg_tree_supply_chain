// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'dart:async';

import 'package:gg_json/gg_json.dart';
import 'package:gg_tree/gg_tree.dart';
import 'package:supply_chain/supply_chain.dart';

import 'realtime.dart';

// #############################################################################
/// What has changed in a tree within one cycle
class TreeChanges {
  /// Constructor
  const TreeChanges(this.revision, this.changes);

  /// Grows with every report
  final int revision;

  /// The changes in the order they have happened
  final List<TreeChange<Json>> changes;

  /// Converts the changes to JSON
  Json toJson() => {
    'revision': revision,
    'changes': [for (final change in changes) '$change'],
  };
}

// #############################################################################
/// The bridge between a tree and the supply chain.
///
/// Supply chain nodes are expensive, a tree may have thousands of nodes. So
/// there is one generic node reporting the changes of the tree. Filters and
/// values are added below it where something is processed, and only there:
///
/// ```
/// tree -> changes -> filter -> value -> your processing -> sink -> tree
/// ```
///
/// All nodes have the priority `realtime`, so they produce without a tick.
class TreeSupplyChain {
  // ...........................................................................
  /// Constructor
  /// - [tree] The root of the tree
  /// - [parent] The scope the scope `tree` is created in
  TreeSupplyChain({required this.tree, required Scope parent}) {
    scope = const ScopeBluePrint(key: 'tree').instantiate(scope: parent);
    changes = const NodeBluePrint<TreeChanges>(
      key: 'changes',
      initialProduct: TreeChanges(0, []),
      documentation: 'Reports what has changed in the tree',
    ).addTo(scope);
    tree.addListener(_onChange);
  }

  /// The root of the tree
  final Tree<Json> tree;

  /// The scope of the bridge
  late final Scope scope;

  /// Reports what has changed, once per cycle
  late final Node<TreeChanges> changes;

  // ...........................................................................
  /// Removes the bridge
  void dispose() {
    tree.removeListener(_onChange);
    scope.dispose();
  }

  // ######################
  // Tree -> supply chain
  // ######################

  // ...........................................................................
  /// Adds a node that produces only when a change matches. What it produces
  /// is the revision of the last matching change.
  ///
  /// - [scope] and [key] Where the node is created
  /// - [matches] Is the change of interest?
  static Node<int> addFilter({
    required Scope scope,
    required String key,
    required bool Function(TreeChange<Json> change) matches,
  }) => NodeBluePrint<int>(
    key: key,
    initialProduct: 0,
    suppliers: const ['tree/changes'],
    propagateOnChangeOnly: true,
    produce: (components, previous, _) {
      final TreeChanges(:revision, :changes) = components.first as TreeChanges;
      return changes.any(matches) ? revision : previous;
    },
  ).addTo(scope);

  // ...........................................................................
  /// Matches everything at or below [node]
  static bool Function(TreeChange<Json>) below(Tree<Json> node) =>
      (change) =>
          _placeOf(change)
              .ancestors(includeSelf: true)
              .any((e) => identical(e, node));

  // ...........................................................................
  /// Adds a node delivering a value of the tree: the effective value at
  /// [node], which may be inherited from a node above.
  ///
  /// - [within] The key of the data the values are kept below. By default they
  ///   lie directly in the data of a node.
  /// - [path] The path of the value within them
  /// - [initial] What is delivered while there is no value
  static Node<T> addValue<T>({
    required Scope scope,
    required String key,
    required Tree<Json> node,
    String? within,
    required String path,
    required T initial,
  }) {
    final dataPath = _dataPath(within, path);
    T read() => node.getOrNull<T>('#$dataPath') ?? initial;

    // A node that is taken out of the tree is not below its parent anymore.
    // So the node of the change counts, and not the place it happened at.
    bool concerns(TreeChange<Json> change) {
      final isAbove = node
          .ancestors(includeSelf: true)
          .any((e) => identical(e, change.node));
      return isAbove &&
          (change is! TreeDataChange<Json> || change.touches(dataPath));
    }

    // The value is read again instead of taken from the change. So merged
    // or missed changes never leave an old value behind.
    return NodeBluePrint<T>(
      key: key,
      initialProduct: read(),
      suppliers: const ['tree/changes'],
      propagateOnChangeOnly: true,
      produce: (components, previous, _) =>
          (components.first as TreeChanges).changes.any(concerns)
          ? read()
          : previous,
    ).addTo(scope);
  }

  // ######################
  // Supply chain -> tree
  // ######################

  // ...........................................................................
  /// Adds a node that writes what [supplier] produces into the tree.
  ///
  /// Null is not written. A value that is there already is not written again,
  /// so a circle through tree and supply chain comes to rest.
  /// - [within] and [path] Where the value is written, see [addValue]
  static Node<Object?> addSink({
    required Scope scope,
    required String key,
    required String supplier,
    required Tree<Json> node,
    String? within,
    required String path,
  }) => NodeBluePrint<Object?>(
    key: key,
    initialProduct: null,
    suppliers: [supplier],
    produce: (components, _, _) {
      final value = components.first as Object?;
      final query = './#${_dataPath(within, path)}';
      if (value != null && node.getOrNull<Object>(query) != value) {
        // The tree is no node. It is written after the production.
        scheduleMicrotask(() => node.set<Object>(query, value, extend: true));
      }
      return value;
    },
  ).addTo(scope);

  // ######################
  // Private
  // ######################

  List<TreeChange<Json>> _pending = [];

  // ...........................................................................
  static String _dataPath(String? within, String path) =>
      within == null ? path : '$within/$path';

  // ...........................................................................
  void _onChange(TreeChange<Json> change) {
    if (_pending.isEmpty) {
      scheduleMicrotask(_report);
    }
    _pending.add(change);
  }

  // ...........................................................................
  void _report() {
    final pending = _pending;
    _pending = [];
    if (!scope.isDisposed) {
      changes.product = TreeChanges(changes.product.revision + 1, pending);
    }
  }

  // ...........................................................................
  /// The node of the tree a change belongs to. A removed node is not part of
  /// the tree anymore, so its former parent stands for it.
  static Tree<Json> _placeOf(TreeChange<Json> change) => switch (change) {
    TreeRemoveChange(:final parent) => parent,
    _ => change.node,
  };
}
