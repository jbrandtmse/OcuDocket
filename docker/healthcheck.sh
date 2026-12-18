#!/bin/sh
# Healthy only when the ready marker exists. The after-start command writes it last; the before-start command removes it first.
[ -f "${OCUDOCKET_DURABLE:-/durable}/ocudocket/ready" ]
