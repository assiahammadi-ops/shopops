import json
import os
import uuid
import boto3

from datetime import datetime, timezone

dynamodb = boto3.resource("dynamodb")
s3 = boto3.client("s3")


def lambda_handler(event, context):

    incident_id = str(uuid.uuid4())

    incident = {
        "id": incident_id,
        "timestamp": datetime.now(
            timezone.utc
        ).isoformat(),
        "source": "CloudWatch-SNS",
        "status": "RECORDED",
        "event": json.dumps(event)
    }

    table = dynamodb.Table(
        os.environ["INCIDENT_TABLE"]
    )

    table.put_item(Item=incident)

    s3.put_object(
        Bucket=os.environ["REPORT_BUCKET"],
        Key=f"incidents/{incident_id}.json",
        Body=json.dumps(incident, indent=2),
        ContentType="application/json"
    )

    print(json.dumps(incident))

    return {
        "statusCode": 200,
        "body": json.dumps(incident)
    }