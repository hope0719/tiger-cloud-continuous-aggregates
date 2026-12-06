# Accelerate Dashboards with Continuous Aggregates (Tiger Cloud)

MLH Global Hack Week: Open Source Week — *Accelerate Dashboards with Continuous Aggregates*.

Instead of scanning every raw row, the dashboard reads a pre-aggregated hourly rollup. Two continuous aggregates now live in the same Tiger Cloud service:

| Continuous aggregate | Parent hypertable | Size | Chunks |
| --- | --- | --- | --- |
| `public.metrics_hourly` | `public.metrics` | 72 KiB | 1 |
| `public.candles_1m` | `public.market_ticks` | 1.8 MiB | 1 |

## What was done

```sql
CREATE MATERIALIZED VIEW metrics_hourly
WITH (timescaledb.continuous) AS
SELECT time_bucket('1 hour', time) AS bucket, device_id,
       avg(temperature) AS avg_temp, max(temperature) AS max_temp,
       min(temperature) AS min_temp, avg(humidity) AS avg_humidity
FROM metrics GROUP BY bucket, device_id WITH NO DATA;

SELECT add_continuous_aggregate_policy('metrics_hourly',
  start_offset => INTERVAL '3 days',
  end_offset   => INTERVAL '1 hour',
  schedule_interval => INTERVAL '1 hour');

CALL refresh_continuous_aggregate('metrics_hourly', NULL, NULL);
```

- Raw rows: 289 → hourly buckets: **72 rows**. A dashboard over a week of data therefore reads dozens of rows instead of hundreds of thousands.
- Refresh policy job **1002** keeps the last 3 days current every hour; the retention policy (job 1001) drops raw data older than 7 days.

![Continuous aggregates in Tiger Cloud Explorer](screenshots/continuous-aggregates.png)

Full script: [`sql/01_continuous_aggregates.sql`](sql/01_continuous_aggregates.sql)
