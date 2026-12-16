# Reproduce DecisionOS

Download the complete repository. For an offline tour, browse the [dashboard gallery](../README.md#dashboard-tour) or open the [Excel simulator](../excel/DecisionOS_Scenario_Simulator.xlsx) with automatic calculation. The [workbook guide](simulator.md) includes input limits and reference cases. Obtain the raw data separately.

## Python and notebook reproduction

I installed the unchanged [requirements](../requirements.txt) into a fresh Python 3.13.5 virtual environment on Windows. All seven imports and `pip check` passed. The global interpreter had mysql-connector-python 26.7.0, outside the declared range of 9.0 through versions below 10. An isolated installation selected 9.7.0. I left the global interpreter and the original dependency bounds unchanged.

| Direct dependency | Tested version |
|---|---|
| pandas | 2.3.3 |
| numpy | 2.5.5 |
| matplotlib | 3.11.2 |
| scipy | 1.18.1 |
| notebook | 7.7.0 |
| ipykernel | 7.4.0 |
| mysql-connector-python | 9.7.0 |

Use a separate working copy for reruns. The historical exports and validation result filenames are reused by the original analyses. Place all nine [Olist files](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) directly under `data/raw/`. Keep their original filenames. Start PowerShell in the project root.

```powershell
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe -m pip check
.\.venv\Scripts\python.exe -m notebook
```

Choose the virtual environment kernel. The numbered notebooks use the CSV snapshot and do not require a live database. For a focused reproduction without rerunning all notebooks, use the stored aggregate SQL and DAX exports with the original CSVs and existing controls.

```powershell
.\.venv\Scripts\python.exe validation/phase4.py validation/fixtures/phase4-mysql.tsv validation/fixtures/phase4-desktop.csv
```

This writes the matrix and sensitivity CSVs under docs. The isolated test reproduced both approved files byte for byte, with 82 comparisons including 69 three-way checks. It reused the original query exports. It did not query a new server or execute the loader. For fresh exports follow the [Phase 4 procedure](methodology.md#reproduce-only-the-supplementary-checks).

## MySQL setup

**Never run load_mysql.py against the populated database.** It truncates the nine source tables before inserting data, and MySQL commits truncation implicitly. A failed import can leave a partial database. The script defaults to localhost, uses a fixed database name and can default to a privileged user. No load or schema changes are needed for a normal demonstration.

- For a populated installation, use MySQL 8 and an existing account with SELECT access to `decisionos`. See the [table and relationship contract](mysql-mapping.md) and [validation SQL](../validation/phase1_readonly.sql). Use only a fresh reader session. Never put a password in a command, notebook, connection string or Git file.
- If you need to provision a separate instance, use an isolated, disposable MySQL 8 server with no existing DecisionOS data. Have the database owner confirm host, port and absence of existing objects before any creation or import. The [schema](../sql/01_schema.sql) defines nine tables. Import the original CSVs by header into the empty tables with UTF-8, quoted fields and empty dates mapped to NULL. Preserve ZIP prefixes as text, multiline reviews and original column spellings. Omit the generated source_row_id fields. The [views](../sql/02_analytical_views.sql) use CREATE OR REPLACE and belong only in that approved fresh setup. Check all 39 controls after import. This provisioning path was not executed during release testing.

## Power BI reference

Browse the [eight screenshots](../README.md#dashboard-tour), [50 measures](../powerbi/DAX-Measures.md) and [relationship diagram](mysql-mapping.md#semantic-model-and-filter-direction). [Download DecisionOS.pbix](https://raw.githubusercontent.com/Sahil-Singh01/DecisionOS/main/powerbi/DecisionOS.pbix) and open it in Power BI Desktop for Windows. Skip refresh to use the embedded snapshot. Refresh requires a compatible local MySQL installation, Connector/NET and your own read-only credentials. The public Power Query step replaces seller cities containing an @ sign with “Unknown”. This affected one seller and left the verified KPIs unchanged. The embedded Olist data is shared under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). See [attribution and adaptations](../README.md#data-attribution). The [41 recorded checks](phase6-live-dax.csv) document the results of the [dashboard queries](../validation/dashboard.dax). Use the stored exports above to reproduce the comparisons without a live model.
