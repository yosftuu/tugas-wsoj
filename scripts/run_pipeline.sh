#!/bin/bash

SCRIPT_DIR="$HOME/weather-pipeline/scripts"

"$SCRIPT_DIR/ingest.sh" && "$SCRIPT_DIR/transform.sh"
