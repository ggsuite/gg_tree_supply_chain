// @license
// Copyright (c) ggsuite
//
// Use of this source code is governed by terms that can be
// found in the LICENSE file in the root of this package.

import 'package:supply_chain/supply_chain.dart';

// #############################################################################
/// Adds nodes that work without a tick
extension RealtimeNodes<T> on NodeBluePrint<T> {
  // ...........................................................................
  /// Creates the node in [scope] with the priority `realtime`.
  ///
  /// By default a node waits for the next tick of the supply chain manager.
  /// Without one every node must be created this way, also those that only
  /// hold a value. A single node waiting for a tick that
  /// never comes keeps a timer running that checks for timeouts.
  Node<T> addTo(Scope scope) =>
      instantiate(scope: scope)..ownPriority = Priority.realtime;
}
