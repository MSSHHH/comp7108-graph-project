# 资源索引

## 优先阅读

1. `README.md`
   - 组员交接总说明
   - 项目目标、Task A 结果、数据库连接方式、后续任务如何衔接

2. `docs/schema_and_mapping.md`
   - 图模型
   - 节点和关系属性
   - CSV 字段映射

3. `results/task_a_run_summary.json`
   - Task A 运行摘要
   - 节点数、关系数、交易分布、耗时

## 如果要继续写查询

- `results/verification_output.txt`
  - 当前数据库中的验证结果
- `scripts/verify_neo4j.cypher`
  - 已经可运行的 Cypher 验证查询

## 如果要重跑 Task A

- `scripts/prepare_paysim_for_neo4j.py`
- `scripts/import_neo4j_full.sh`
- `scripts/run_verification.sh`

## 如果要写最终报告

- `docs/task_a_report.md`
  - Task A 报告草稿

## 如果要看数据核验

- `results/precheck_summary.json`
  - 原始 CSV 的统计与 fraud 分布
- `results/sample_crosscheck.json`
  - Neo4j 抽样结果与原始 CSV 的交叉验证
