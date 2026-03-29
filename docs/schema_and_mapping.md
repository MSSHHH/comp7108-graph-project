# Task A Schema and Property Mapping

## 1. Graph Model

For Task A, the PaySim CSV is transformed into a property graph with one node type and one relationship type:

- Node: `(:Account)`
- Relationship: `(:Account)-[:TXN]->(:Account)`

This design keeps the graph simple and directly supports traversal-based fraud analysis. Accounts become graph nodes, and each transaction becomes a directed relationship from the sender to the receiver.

## 2. Schema Description

- Every unique `nameOrig` or `nameDest` value becomes an `Account` node.
- `accountId` stores the original account identifier from the CSV.
- `accountType` is derived from the account prefix:
  - `C` -> `customer`
  - `M` -> `merchant`
- Each transaction row becomes one `TXN` relationship from `nameOrig` to `nameDest`.
- The relationship stores the original transaction properties so later queries can filter by time, amount, type, and fraud flags.

## 3. Simple Structure Diagram

```mermaid
flowchart LR
    A["Account\naccountId\naccountType"] -->|"TXN\nstep, type, amount,\nold/new balances,\nisFraud, isFlaggedFraud"| B["Account\naccountId\naccountType"]
```

## 4. CSV to Graph Mapping

| CSV Column | Graph Element | Property / Usage |
| --- | --- | --- |
| `step` | `TXN` | `step` |
| `type` | `TXN` | `type` |
| `amount` | `TXN` | `amount` |
| `nameOrig` | start node | `Account.accountId` |
| `oldbalanceOrg` | `TXN` | `oldbalanceOrg` |
| `newbalanceOrig` | `TXN` | `newbalanceOrig` |
| `nameDest` | end node | `Account.accountId` |
| `oldbalanceDest` | `TXN` | `oldbalanceDest` |
| `newbalanceDest` | `TXN` | `newbalanceDest` |
| `isFraud` | `TXN` | `isFraud` |
| `isFlaggedFraud` | `TXN` | `isFlaggedFraud` |

## 5. Import Files Used by Neo4j

The preprocessing step produces two bulk-import files:

- `accounts.csv`
  - columns: `accountId:ID(Account), accountType:string, :LABEL`
- `transactions.csv`
  - columns: `:START_ID(Account), :END_ID(Account), step:int, type:string, amount:double, oldbalanceOrg:double, newbalanceOrig:double, oldbalanceDest:double, newbalanceDest:double, isFraud:int, isFlaggedFraud:int, :TYPE`

## 6. Why This Schema Fits the Project

- It keeps relationships as first-class data, which is exactly what we need for multi-hop money flow analysis.
- It preserves all transaction-level properties required by later fraud queries.
- It avoids unnecessary node types in Task A, which keeps import and validation simpler.
- It supports direct reuse in Tasks B to E without changing the graph model later.
