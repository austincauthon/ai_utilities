#!/bin/bash
# set -x

# 1. Identify the active Droplet
DROPLET_ID=$(doctl compute droplet list --format ID,Name --no-header | grep "openclaw-active" | awk '{print $1}')

if [ -z "$DROPLET_ID" ]; then
    echo "No active OpenClaw droplet found."
    exit 1
fi

# 2. Power down & Snapshot
echo "Powering down droplet..."
doctl compute droplet-action shutdown $DROPLET_ID --wait

TIMESTAMP=$(date +%Y%m%d%H%M)
SNAPSHOT_NAME="openclaw-auto-$TIMESTAMP"
echo "Creating new snapshot: $SNAPSHOT_NAME..."
doctl compute droplet-action snapshot $DROPLET_ID --snapshot-name "$SNAPSHOT_NAME" --wait


# Safety check: Search the snapshot list for our specific name
CLEAN_NAME=$(echo "$SNAPSHOT_NAME" | tr -d '\r')
if doctl compute snapshot list --format Name --no-header | grep -q "^$CLEAN_NAME$"; then
    echo "Confirmed: Snapshot '$SNAPSHOT_NAME' exists."
else
    echo "ERROR: Snapshot '$SNAPSHOT_NAME' was not found in DigitalOcean!"
    echo "Aborting destroy to prevent data loss."
    exit 1
fi


# 3. Cleanup: Delete all older 'openclaw-auto' snapshots
echo "Cleaning up old snapshots..."
# This gets IDs of all snapshots starting with 'openclaw-auto-', 
# sorts them (newest first), skips the first one (the one we just made), 
# and deletes the rest.
OLD_SNAPSHOT_IDS=$(doctl compute snapshot list --format ID,Name --no-header | \
    grep "openclaw-auto-" | \
    sort -rk2 | \
    awk 'NR>1 {print $1}')

for ID in $OLD_SNAPSHOT_IDS; do
    echo "Deleting old snapshot ID: $ID"
    doctl compute snapshot delete $ID --force
done

# 4. Terraform Destroy
echo "Droplet is saved. Destroying infrastructure..."
terraform destroy -auto-approve