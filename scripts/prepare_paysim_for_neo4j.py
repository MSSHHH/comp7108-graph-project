#!/usr/bin/env python3
from __future__ import annotations

import argparse
import csv
import json
import random
import time
from collections import Counter, defaultdict
from pathlib import Path


EXPECTED_COLUMNS = [
    "step",
    "type",
    "amount",
    "nameOrig",
    "oldbalanceOrg",
    "newbalanceOrig",
    "nameDest",
    "oldbalanceDest",
    "newbalanceDest",
    "isFraud",
    "isFlaggedFraud",
]


def account_type(account_id: str) -> str:
    if account_id.startswith("C"):
        return "customer"
    if account_id.startswith("M"):
        return "merchant"
    return "unknown"


def write_json(path: Path, payload: object) -> None:
    path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")


def reservoir_append(sample: list[dict[str, str]], row_number: int, row: dict[str, str], k: int = 5) -> None:
    slim = {
        "row_number": row_number,
        "step": row["step"],
        "type": row["type"],
        "amount": row["amount"],
        "nameOrig": row["nameOrig"],
        "nameDest": row["nameDest"],
        "isFraud": row["isFraud"],
        "isFlaggedFraud": row["isFlaggedFraud"],
    }
    if len(sample) < k:
        sample.append(slim)
        return
    pick = random.randint(1, row_number)
    if pick <= k:
        sample[pick - 1] = slim


def main() -> None:
    parser = argparse.ArgumentParser(description="Prepare PaySim CSV for Neo4j bulk import.")
    parser.add_argument("--input", type=Path, required=True, help="Path to the original PaySim CSV.")
    parser.add_argument("--out-dir", type=Path, required=True, help="Directory to write import files and summary.")
    args = parser.parse_args()

    out_dir = args.out_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    accounts_path = out_dir / "accounts.csv"
    txns_path = out_dir / "transactions.csv"
    summary_path = out_dir / "precheck_summary.json"

    started_at = time.time()

    unique_accounts: dict[str, str] = {}
    type_counter: Counter[str] = Counter()
    fraud_type_counter: Counter[str] = Counter()
    flagged_type_counter: Counter[str] = Counter()
    orig_prefix_counter: Counter[str] = Counter()
    dest_prefix_counter: Counter[str] = Counter()
    fraud_samples: list[dict[str, str]] = []
    row_count = 0

    with (
        args.input.open("r", encoding="utf-8", newline="") as src,
        accounts_path.open("w", encoding="utf-8", newline="") as accounts_file,
        txns_path.open("w", encoding="utf-8", newline="") as txns_file,
    ):
        reader = csv.DictReader(src)
        if reader.fieldnames != EXPECTED_COLUMNS:
            raise ValueError(
                f"Unexpected columns. Got {reader.fieldnames}, expected {EXPECTED_COLUMNS}."
            )

        accounts_writer = csv.writer(accounts_file)
        txns_writer = csv.writer(txns_file)

        accounts_writer.writerow(["accountId:ID(Account)", "accountType:string", ":LABEL"])
        txns_writer.writerow(
            [
                ":START_ID(Account)",
                ":END_ID(Account)",
                "step:int",
                "type:string",
                "amount:double",
                "oldbalanceOrg:double",
                "newbalanceOrig:double",
                "oldbalanceDest:double",
                "newbalanceDest:double",
                "isFraud:int",
                "isFlaggedFraud:int",
                ":TYPE",
            ]
        )

        for row in reader:
            row_count += 1

            orig = row["nameOrig"]
            dest = row["nameDest"]
            orig_kind = account_type(orig)
            dest_kind = account_type(dest)

            if orig not in unique_accounts:
                unique_accounts[orig] = orig_kind
                accounts_writer.writerow([orig, orig_kind, "Account"])
            if dest not in unique_accounts:
                unique_accounts[dest] = dest_kind
                accounts_writer.writerow([dest, dest_kind, "Account"])

            txns_writer.writerow(
                [
                    orig,
                    dest,
                    row["step"],
                    row["type"],
                    row["amount"],
                    row["oldbalanceOrg"],
                    row["newbalanceOrig"],
                    row["oldbalanceDest"],
                    row["newbalanceDest"],
                    row["isFraud"],
                    row["isFlaggedFraud"],
                    "TXN",
                ]
            )

            txn_type = row["type"]
            type_counter[txn_type] += 1
            if row["isFraud"] == "1":
                fraud_type_counter[txn_type] += 1
                reservoir_append(fraud_samples, row_count, row)
            if row["isFlaggedFraud"] == "1":
                flagged_type_counter[txn_type] += 1

            orig_prefix_counter[orig[:1]] += 1
            dest_prefix_counter[dest[:1]] += 1

    elapsed = time.time() - started_at

    summary = {
        "source_csv": str(args.input),
        "source_size_bytes": args.input.stat().st_size,
        "generated_at_unix": int(time.time()),
        "processing_seconds": round(elapsed, 3),
        "row_count": row_count,
        "unique_account_count": len(unique_accounts),
        "account_type_counts": dict(
            sorted(Counter(unique_accounts.values()).items(), key=lambda kv: kv[0])
        ),
        "transaction_type_counts": dict(sorted(type_counter.items(), key=lambda kv: kv[0])),
        "fraud_transaction_type_counts": dict(
            sorted(fraud_type_counter.items(), key=lambda kv: kv[0])
        ),
        "flagged_transaction_type_counts": dict(
            sorted(flagged_type_counter.items(), key=lambda kv: kv[0])
        ),
        "nameOrig_prefix_counts": dict(sorted(orig_prefix_counter.items(), key=lambda kv: kv[0])),
        "nameDest_prefix_counts": dict(sorted(dest_prefix_counter.items(), key=lambda kv: kv[0])),
        "fraud_samples": fraud_samples,
        "import_files": {
            "accounts_csv": str(accounts_path),
            "transactions_csv": str(txns_path),
        },
    }
    write_json(summary_path, summary)
    print(json.dumps(summary, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
