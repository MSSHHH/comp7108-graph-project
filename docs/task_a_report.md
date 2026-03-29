# Task A Report Draft

## 1. Why Neo4j Instead of a Traditional SQL Database

Neo4j is a better fit for this project because the main goal is not just to store transactions, but to follow how money moves through chains of accounts. In a relational database, this kind of analysis would need repeated self-joins on a large transaction table. Once the number of hops increases, the query becomes harder to write and usually much more expensive to run. In a graph database, the relationships are stored directly, so following paths across multiple accounts is more natural and more efficient.

Neo4j is also a practical choice for handling large connected data. It is graph-native, fully ACID compliant, and widely used for fraud detection examples, which makes it easier to find documentation and reference material. For this project, the built-in Neo4j Browser is useful for quick graph inspection, and the bulk import tool is important because the PaySim dataset has more than six million rows.

The query language used by Neo4j is Cypher. Cypher is well suited to traversal-based fraud detection because it expresses patterns directly as paths between nodes. Queries such as fan-out, circular movement, and shortest path are much easier to describe in Cypher than in SQL with multiple recursive joins.

Neo4j also has features that are directly relevant to later tasks in the project. These include Neo4j Browser for exploration and visualization, `neo4j-admin` for large-scale data import, and the Graph Data Science ecosystem for algorithms such as PageRank, community detection, and betweenness centrality.

## 2. Property Graph Model Design

The graph model for this project uses one node type and one relationship type:

- `(:Account)`
- `(:Account)-[:TXN]->(:Account)`

Each unique account ID in `nameOrig` or `nameDest` becomes one `Account` node. The node keeps two properties:

- `accountId`
- `accountType`

`accountType` is derived from the identifier prefix. Accounts that start with `C` are treated as customer accounts, while accounts that start with `M` are treated as merchant accounts.

Each transaction row becomes one directed `TXN` relationship from the sender account to the destination account. The relationship stores:

- `step`
- `type`
- `amount`
- `oldbalanceOrg`
- `newbalanceOrig`
- `oldbalanceDest`
- `newbalanceDest`
- `isFraud`
- `isFlaggedFraud`

This schema keeps the graph simple while preserving all fields needed for fraud analysis in later tasks.

## 3. Ingestion Process and Optimization

The full PaySim CSV was first preprocessed into two files for Neo4j bulk import:

- `accounts.csv`
- `transactions.csv`

The preprocessing step does two things in one pass over the original CSV:

1. It extracts all unique accounts and assigns `accountType`.
2. It writes each transaction into a relationship import file with the required Neo4j column format.

The main import method is `neo4j-admin database import full`. This was chosen because it is Neo4j's native bulk import tool and is more appropriate for a dataset of this size than loading rows one by one through Cypher.

In this environment, the implementation used:

- Neo4j version: `2026.02.3`
- Browser URL: `http://localhost:7474`
- Source CSV: `PS_20174392719_1491204439457_log.csv`
- Source row count: `6,362,620`
- Unique account count after preprocessing: `9,073,900`

Two explicit optimization techniques are used:

1. **Native bulk import with `neo4j-admin`**
   This avoids slow row-by-row insertion and is designed for large datasets.
2. **Unique constraint / index on `Account.accountId`**
   After the import, a uniqueness constraint is created on the account identifier so later pattern queries can match accounts efficiently.

As an additional practical optimization, the preprocessing step deduplicates account nodes before import instead of letting the database resolve duplicates later.

The preprocessing step completed in about `25.956` seconds on the local machine. The bulk import itself completed in about `17` seconds and loaded:

- `9,073,900` nodes
- `6,362,620` relationships
- `75,411,380` properties

## 4. Results, Issues Encountered, and Reflection

The validation stage checks the following:

- total number of `Account` nodes
- total number of `TXN` relationships
- number of `customer` and `merchant` accounts
- transaction type distribution
- fraud and flagged-fraud distribution by transaction type
- random sampled transaction records to compare against the original CSV

The main issues to record in this task are:

- installation and environment setup for Neo4j on macOS ARM
- preprocessing time for generating import files
- import time for the full dataset
- disk usage and any memory observations during import
- any CSV compatibility or type-conversion issues

The actual validation results from this run were:

- `Account` nodes: `9,073,900`
- `TXN` relationships: `6,362,620`
- `customer` accounts: `6,923,499`
- `merchant` accounts: `2,150,401`
- transaction type distribution:
  - `CASH_IN`: `1,399,284`
  - `CASH_OUT`: `2,237,500`
  - `DEBIT`: `41,432`
  - `PAYMENT`: `2,151,495`
  - `TRANSFER`: `532,909`
- fraud distribution:
  - `CASH_OUT`: `4,116`
  - `TRANSFER`: `4,097`
- flagged fraud distribution:
  - `TRANSFER`: `16`

For the sample validation, five transaction relationships were randomly selected from Neo4j and checked against the original CSV. All five matched exactly.

One environment issue did appear during setup: the local shell was using an older Java 8 installation by default, which caused `cypher-shell` to fail at first. This was fixed by forcing the Neo4j scripts to use Java 21, which is the version installed through Homebrew. Also, `brew services start neo4j` did not immediately give a healthy service state in this environment, so the database was started successfully in console mode with Java 21 during validation.

Overall, Neo4j is a strong match for this assignment because it supports both the initial ingestion work in Task A and the multi-hop fraud analysis required in the later tasks.
