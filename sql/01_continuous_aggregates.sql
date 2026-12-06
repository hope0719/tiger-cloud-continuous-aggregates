-- GHW Open Source Week: Accelerate Dashboards with Continuous Aggregates
-- Service: ghw-open-source (Tiger Cloud / TimescaleDB 2.32.2, PostgreSQL 18.7)

-- Hourly rollup of the raw metrics hypertable
CREATE MATERIALIZED VIEW metrics_hourly
WITH (timescaledb.continuous) AS
SELECT time_bucket('1 hour', time) AS bucket,
       device_id,
       avg(temperature) AS avg_temp,
       max(temperature) AS max_temp,
       min(temperature) AS min_temp,
       avg(humidity)   AS avg_humidity
FROM metrics
GROUP BY bucket, device_id
WITH NO DATA;

-- Keep the rollup fresh automatically (refresh last 3 days, every hour)
SELECT add_continuous_aggregate_policy('metrics_hourly',
  start_offset      => INTERVAL '3 days',
  end_offset        => INTERVAL '1 hour',
  schedule_interval => INTERVAL '1 hour');

-- Backfill the whole history once
CALL refresh_continuous_aggregate('metrics_hourly', NULL, NULL);

-- Dashboard query: hourly average temperature per device, last 6 hours
SELECT bucket, device_id, round(avg_temp::numeric, 2) AS avg_temp
FROM metrics_hourly
WHERE bucket > now() - INTERVAL '6 hours'
ORDER BY bucket DESC, device_id;
