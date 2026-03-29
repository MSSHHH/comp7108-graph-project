CREATE CONSTRAINT account_id_unique IF NOT EXISTS
FOR (a:Account)
REQUIRE a.accountId IS UNIQUE;

MATCH (a:Account)
RETURN count(a) AS account_count;

MATCH ()-[t:TXN]->()
RETURN count(t) AS txn_count;

MATCH (a:Account)
RETURN a.accountType AS account_type, count(*) AS count
ORDER BY account_type;

MATCH ()-[t:TXN]->()
RETURN t.type AS transaction_type, count(*) AS count
ORDER BY transaction_type;

MATCH ()-[t:TXN]->()
WHERE t.isFraud = 1
RETURN t.type AS fraud_transaction_type, count(*) AS count
ORDER BY fraud_transaction_type;

MATCH ()-[t:TXN]->()
WHERE t.isFlaggedFraud = 1
RETURN t.type AS flagged_transaction_type, count(*) AS count
ORDER BY flagged_transaction_type;

MATCH (src:Account)-[t:TXN]->(dst:Account)
WITH src, t, dst
ORDER BY rand()
LIMIT 5
RETURN src.accountId AS nameOrig,
       dst.accountId AS nameDest,
       t.step AS step,
       t.type AS type,
       t.amount AS amount,
       t.oldbalanceOrg AS oldbalanceOrg,
       t.newbalanceOrig AS newbalanceOrig,
       t.oldbalanceDest AS oldbalanceDest,
       t.newbalanceDest AS newbalanceDest,
       t.isFraud AS isFraud,
       t.isFlaggedFraud AS isFlaggedFraud
LIMIT 5;
