"""Mesh job: sor CSV -> sot Parquet (all rows) -> spec Parquet (status filter).

Writes only to S3 paths of partitions already declared in the Glue catalog.
Does not create/alter schema or partitions (no saveAsTable, insertInto,
MSCK REPAIR, or Glue CreatePartition/UpdatePartition).
Does not call S3 DeleteObject; overwrite is PutObject on a fixed key.
"""

import sys
from io import BytesIO

import boto3
from awsglue.context import GlueContext
from awsglue.job import Job
from awsglue.utils import getResolvedOptions
from pyspark.context import SparkContext
from pyspark.sql import functions as F

FIXED_OBJECT = "data.parquet"

DATASETS = (
    {
        "name": "transactions",
        "columns": ["id", "event_ts", "customer_id", "amount", "currency", "status"],
        "cast_double": ["amount"],
        "spec_status": "CONFIRMED",
    },
    {
        "name": "customers",
        "columns": ["customer_id", "event_ts", "name", "segment", "status"],
        "cast_double": [],
        "spec_status": "ACTIVE",
    },
)


def put_parquet(spark_df, bucket, key):
    pdf = spark_df.toPandas()
    buf = BytesIO()
    pdf.to_parquet(buf, index=False)
    boto3.client("s3").put_object(Bucket=bucket, Key=key, Body=buf.getvalue())


def process_dataset(spark, args, dt_partitions, dataset):
    name = dataset["name"]
    expected = dataset["columns"]
    sor_base = "s3://{}/{}/".format(args["SOR_BUCKET"], name)
    raw = (
        spark.read.option("header", "true")
        .option("inferSchema", "false")
        .option("basePath", sor_base)
        .csv(sor_base + "dt=*/*.csv")
    )

    data_cols = [c for c in raw.columns if c != "dt"]
    if set(data_cols) != set(expected):
        raise ValueError(
            "{} schema mismatch. expected={} got={}".format(name, expected, data_cols)
        )

    if raw.rdd.isEmpty():
        raise ValueError("{} sor is empty".format(name))

    select_cols = expected + (["dt"] if "dt" in raw.columns else [])
    typed = raw.select(select_cols)
    for col_name in dataset["cast_double"]:
        typed = typed.withColumn(col_name, F.col(col_name).cast("double"))
    if "dt" not in typed.columns:
        typed = typed.withColumn("dt", F.substring(F.col("event_ts"), 1, 10))

    unknown_dt = typed.filter(~F.col("dt").isin(dt_partitions))
    if unknown_dt.head(1):
        raise ValueError("{} rows with dt not declared in the catalog".format(name))

    for dt in dt_partitions:
        part = typed.filter(F.col("dt") == dt).drop("dt")
        put_parquet(
            part,
            args["SOT_BUCKET"],
            "{}/dt={}/{}".format(name, dt, FIXED_OBJECT),
        )
        recorte = part.filter(F.col("status") == dataset["spec_status"])
        put_parquet(
            recorte,
            args["SPEC_BUCKET"],
            "{}/dt={}/{}".format(name, dt, FIXED_OBJECT),
        )


def main():
    args = getResolvedOptions(
        sys.argv,
        ["JOB_NAME", "SOR_BUCKET", "SOT_BUCKET", "SPEC_BUCKET", "DT_PARTITIONS"],
    )
    dt_partitions = [p.strip() for p in args["DT_PARTITIONS"].split(",") if p.strip()]

    sc = SparkContext()
    glue_ctx = GlueContext(sc)
    spark = glue_ctx.spark_session
    job = Job(glue_ctx)
    job.init(args["JOB_NAME"], args)

    for dataset in DATASETS:
        process_dataset(spark, args, dt_partitions, dataset)

    job.commit()


if __name__ == "__main__":
    main()
