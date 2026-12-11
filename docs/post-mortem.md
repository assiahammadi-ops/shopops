# ShopOps - Post-mortem

## Incident

Controlled CrashLoopBackOff test.

## Context

A test container was intentionally configured
to terminate with an error.

## Impact

To be completed after the test.

## Detection

PrometheusRule: ShopOpsCrashLoopBackOff.

## Timeline

- Test start:
- Alert detected:
- Corrective action:
- Service recovery:

## Root cause

The test container exits with code 1.

## Corrective action

Delete the failing test Pod.

## Lessons learned

To be completed using the actual observations.

## Preventive actions

- Monitor Kubernetes workloads.
- Configure readiness and liveness probes.
- Test alerts regularly.
- Validate deployments before production.q