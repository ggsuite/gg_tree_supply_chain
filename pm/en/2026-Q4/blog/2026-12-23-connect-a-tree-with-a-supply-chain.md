<!--
@license
Copyright (c) ggsuite

Use of this source code is governed by terms that can be
found in the LICENSE file in the root of this package.
-->

# Connect a tree with a supply chain

## Motivation

- A `gg_tree` is made for what is structured and set, with values inherited
  from above. A `supply_chain` is made for what is computed from it, and
  computes only what has changed
- Used together, one of them tends to become a copy of the other: a node of
  the supply chain for every node of the tree, created and removed by hand

## Strategy

- Do not mirror the tree. Report its changes at one node, and connect only
  what is computed
- Keep both ways apart: values go into the supply chain by nodes that read,
  and come back by sinks that write
- Leave the vocabulary to the app. Where in a node the values lie is a
  parameter

## From the tree into the supply chain

- `TreeSupplyChain` adds one node that delivers all changes of a cycle at
  once. A hundred changes in a row make one update
- `addFilter` lets only changes through that concern somebody. Whatever lies
  behind the filter keeps sleeping
- `addValue` delivers the effective value at a node. When the value is
  inherited it follows the node it comes from, also when an own value is set
  or removed
- A value keeps working when its node leaves the tree, and delivers what was
  known last

## From the supply chain into the tree

- `addSink` writes what a node produces to a path of a tree node
- It writes after the cycle and not while a node produces. So a circle from
  the tree through the supply chain and back comes to rest

```mermaid
flowchart LR
  T[(tree)] -- changes --> C[change node]
  C --> F[filter] --> V[value node]
  V --> P[your nodes]
  P --> S[sink] -- writes --> T
```

## Without a tick

- A node with the usual priority waits for the next tick. For an app in which
  nothing moves, a clock that runs all the time is too much
- `addTo(scope)` creates a node with the priority `realtime`. It produces
  within a few microtasks, and tests settle on their own

## Open Points

- Every node has to be created that way. A single one with another priority
  waits for a tick that never comes
- Sinks write one value each. There is none yet that creates or removes nodes
