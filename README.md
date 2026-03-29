# COMP 7108 项目交接说明（面向后续 Task B/C/D/E）

这份说明是给后续继续做项目的组员看的。目标是让大家不用重新摸索 Task A，直接在现有基础上继续完成后面的任务。

## 1. 这个项目整体要做什么

这个项目的核心目标是：把 PaySim 金融交易数据放进图数据库，然后从图的角度去分析欺诈行为。

项目一共分成五个任务：

- `Task A`：数据导入和优化
- `Task B`：欺诈模式查询
- `Task C`：可视化 fraud ring
- `Task D`：图算法分析
- `Task E`：时间分析

可以把它理解成一条完整流程：

1. 先把原始 CSV 数据变成图数据库
2. 再在图上查 fraud pattern
3. 再做可视化、图算法和时间分析
4. 最后把结果写进报告

## 2. Task A 已经完成了什么

Task A 主要完成的是整个项目的基础建设，也就是后面所有任务要依赖的那部分。

已经完成的事情包括：

1. 选定数据库为 `Neo4j Community Edition`
2. 下载并使用官方全量 PaySim CSV
3. 设计好 Property Graph Model
4. 写好预处理脚本，把原始 CSV 转成 Neo4j bulk import 需要的格式
5. 使用 `neo4j-admin database import full` 完成全量导入
6. 跑完数据库验证查询
7. 做了数据库样本与原始 CSV 的交叉核验
8. 整理了 Task A 相关文档、脚本和结果文件

所以，后面的组员不需要重新设计 schema，也不需要重新导入数据，可以直接在现有图上开展 Task B、C、D、E。

## 3. 现在的图模型是什么

当前图模型非常简单，后续查询会比较方便：

- 节点：`(:Account)`
- 关系：`(:Account)-[:TXN]->(:Account)`

### 3.1 节点属性

每个 `Account` 节点有两个主要属性：

- `accountId`
- `accountType`

其中 `accountType` 是根据账号前缀推导出来的：

- `C` -> `customer`
- `M` -> `merchant`

### 3.2 关系属性

每条 `TXN` 关系保留了后面任务会用到的全部核心字段：

- `step`
- `type`
- `amount`
- `oldbalanceOrg`
- `newbalanceOrig`
- `oldbalanceDest`
- `newbalanceDest`
- `isFraud`
- `isFlaggedFraud`

### 3.3 对后续任务的意义

这个模型已经足够支持：

- 多跳路径查询
- fan-out 检测
- circular pattern 检测
- shortest path
- random walk
- fraud/flagged fraud 过滤
- 图算法
- 时间分析

## 4. 组员在自己电脑上应该怎么配置 Neo4j

因为后续组员使用的不是同一台电脑，所以不要直接照搬我本机的 `localhost` 密码或 Java 环境。  
更合适的做法是：每个组员在自己的电脑上按下面步骤配置一个本地 Neo4j 环境，然后再继续做 Task B、C、D、E。

### 4.1 基本配置步骤

1. 安装 `Neo4j Community Edition`
2. 安装或确认本机有 `Java 21`
3. 启动 Neo4j
4. 第一次登录时，设置你自己的 `neo4j` 密码
5. 用 Browser 或 `cypher-shell` 确认能够连接数据库

通常情况下，Neo4j 默认地址是：

- Browser URL: `http://localhost:7474`
- Bolt URL: `bolt://localhost:7687`

但用户名和密码应该由每个组员自己在本机初始化时设置，不要默认使用别人的本地密码。

### 4.2 推荐的本机检查方式

如果安装成功，下面三个命令通常应该可用：

- `neo4j`
- `neo4j-admin`
- `cypher-shell`

如果这些命令不可用，需要先把 Neo4j 安装好，或者把 Neo4j 的 `bin` 路径加到系统环境变量里。

### 4.3 Java 配置注意事项

Neo4j 新版本通常需要 `Java 21`。  
如果命令行运行 `cypher-shell` 或 `neo4j` 时出现 Java 版本报错，需要先把终端切到 Java 21。

在 macOS 上可以这样做：

```bash
export JAVA_HOME="$(/usr/libexec/java_home -v 21)"
export PATH="$JAVA_HOME/bin:$PATH"
```

如果是 Windows 或 Linux，就需要按各自系统的方式把 `JAVA_HOME` 指到 Java 21。

### 4.4 启动方式

如果 Neo4j 后台服务正常，可以直接用后台方式启动。  
如果后台服务不稳定，也可以直接前台启动，方便看日志和排错：

```bash
neo4j console --verbose
```

如果你的环境不是直接用 `neo4j start` / `neo4j stop` 来管理服务，也可以在运行导入脚本前先设置：

```bash
export NEO4J_START_CMD="你的启动命令"
export NEO4J_STOP_CMD="你的停止命令"
```

导入脚本在启动数据库后，会自动等待数据库 ready 再返回，所以后面再跑验证脚本会更稳。

### 4.5 组员拿到资源后该怎么做

组员不需要重新设计 Task A 的 schema，但如果要在自己的电脑上继续做后续任务，建议：

1. 先装好 Neo4j 和 Java 21
2. 先跑 `cypher-shell --version` 确认命令可用
3. 再根据 `scripts/` 里的脚本，在自己的机器上重建数据库，或者由负责数据库的同学统一提供可访问环境
4. 跑验证脚本前，先显式设置自己的 Neo4j 密码
5. 数据库能连通后，再开始写 Task B、C、D、E

验证脚本不再内置默认密码。  
组员需要在自己的电脑上显式提供密码，例如：

```bash
export NEO4J_PASSWORD="你自己设置的本地密码"
bash scripts/run_verification.sh results
```

## 5. Task A 这次实际跑出来的结果

这不是只写了方案，而是真实在本机跑通了全量导入和验证。

### 5.1 数据规模

- 原始 CSV 行数：`6,362,620`
- 唯一账户数：`9,073,900`

### 5.2 导入结果

- `Account` 节点数：`9,073,900`
- `TXN` 关系数：`6,362,620`

### 5.3 账户类型分布

- `customer`: `6,923,499`
- `merchant`: `2,150,401`

### 5.4 交易类型分布

- `CASH_IN`: `1,399,284`
- `CASH_OUT`: `2,237,500`
- `DEBIT`: `41,432`
- `PAYMENT`: `2,151,495`
- `TRANSFER`: `532,909`

### 5.5 fraud 分布

- `CASH_OUT`: `4,116`
- `TRANSFER`: `4,097`

### 5.6 flagged fraud 分布

- `TRANSFER`: `16`

### 5.7 耗时

- 预处理：约 `25.956` 秒
- bulk import：约 `17` 秒

## 6. 后续组员该怎么继续做

### 6.1 做 Task B 的同学

Task B 可以直接基于当前图数据库写 Cypher 查询，不需要重新导入数据。

重点会直接用到这些属性：

- `a.accountId`
- `a.accountType`
- `t.step`
- `t.type`
- `t.amount`
- `t.isFraud`
- `t.isFlaggedFraud`

建议的工作顺序：

1. 先连上 Neo4j Browser
2. 先写最简单的 fraud 过滤查询，熟悉字段
3. 再做 fan-out、circular、shortest path、random walk
4. 最后把查询整理成注释版 `queries.cypher`

### 6.2 做 Task C 的同学

Task C 最好建立在 Task B 查出来的可疑子图上做。  
也就是说，先让做 B 的同学找出一组清晰的 fraud ring，再拿那一组节点和关系去画图。

### 6.3 做 Task D 的同学

Task D 可以直接在当前图上继续做图算法。  
建议优先做：

- `PageRank`
- `Community Detection`

如果时间够，再做：

- `Betweenness Centrality`

### 6.4 做 Task E 的同学

Task E 可以基于数据库查询，也可以结合 Python 脚本。  
如果要快，建议：

- 时间分布图和统计图用 Python 画
- fraud / 高频账户 / anomaly 的筛选逻辑从数据库或 CSV 中取数

## 7. 这个交接目录里有什么

这个目录已经整理好了后续最常用的资源。

### 7.1 docs/

- `schema_and_mapping.md`
  - 图模型说明
  - CSV 到图结构的字段映射
- `task_a_report.md`
  - Task A 的正式报告草稿

### 7.2 scripts/

- `prepare_paysim_for_neo4j.py`
  - 原始 CSV -> `accounts.csv` / `transactions.csv`
- `import_neo4j_full.sh`
  - 全量 bulk import
- `run_verification.sh`
  - 验证脚本
- `verify_neo4j.cypher`
  - 验证查询

### 7.3 results/

- `task_a_run_summary.json`
  - Task A 本次运行的摘要结果
- `precheck_summary.json`
  - 原始数据预检查与统计
- `verification_output.txt`
  - 导入后验证查询输出
- `sample_crosscheck.json`
  - 样本与原始 CSV 的交叉核验结果

## 8. 提交和协作注意事项

1. 不要把原始 CSV 或导入生成的超大 CSV 文件放进最终课程提交 ZIP。
2. 后续任务尽量复用当前 schema，不要重新设计一套模型。
3. 如果有人要改数据库连接、密码或者本地启动方式，记得同步给组内。
4. 最终大报告里，Task A 的内容可以直接从 `docs/task_a_report.md` 中提炼。

## 9. 一句话总结

Task A 已经把这个项目从“原始 CSV 文件”推进到了“可直接查询、可验证、可复用的 Neo4j 图数据库”。  
后面的同学现在可以直接基于这套数据库继续做 Task B、C、D、E。
