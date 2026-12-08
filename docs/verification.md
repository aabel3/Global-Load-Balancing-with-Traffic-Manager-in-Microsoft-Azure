# Verification

Run these checks after the build is complete. The scripted version of tests 1 and 2 is [`scripts/verify-traffic-routing.ps1`](../scripts/verify-traffic-routing.ps1).

## Checklist

| # | Check | How | Expected |
|---|-------|-----|----------|
| 1 | Resource group and names | Portal → Resource groups | `<prefix>-RG` holds every resource; names follow [topology.md](topology.md) |
| 2 | Address spaces | Portal → each VNet | Only your assigned ranges, default ones deleted, no overlap |
| 3 | Web pages | Browse to each VM | Name, region and VM name shown on every page |
| 4 | Load balancers | Portal → each LB | Standard, backend pool of two VMs, probe healthy, session persistence **None** |
| 5 | Traffic Manager | Profile → Endpoints | Performance routing, both endpoints **Online** |
| 6 | Local computer | FQDN in one tab, refresh | Canada servers, alternating |
| 7 | `South-Africa` VM | FQDN in one tab, refresh | Spain servers, alternating |
| 8 | Failover (optional) | Stop both Canada VMs | Local computer is served from Spain |

## Test 1: Closest region from your local computer

1. Open a browser window and go to `http://<prefix>-tm.trafficmanager.net`.
2. Refresh **the same tab** repeatedly (do not open a new browser). The page alternates between `Canada-webServer1` (green) and `Canada-webServer2` (yellow).

## Test 2: Closest region from the South Africa VM

1. Connect to `South-Africa` with Remote Desktop and open the same address.
2. Refresh the same tab. The page alternates between `Spain-webServer1` (light blue) and `Spain-webServer2` (orange).

If the page does not switch servers, the browser is reusing one connection. Wait a few seconds and refresh again, or press `Ctrl+F5`. Confirm session persistence is **None** on the load balancing rule.

## Test 3: Scripted check

On each machine, in PowerShell:

```
PS> .\verify-traffic-routing.ps1 <prefix>-tm.trafficmanager.net Canada 20

##################################################
  Azure Traffic Manager + Load Balancer - Verification
  Target:   <prefix>-tm.trafficmanager.net
  Expected: Canada
  Requests: 20
##################################################

1. DNS resolution
[ OK ]   <prefix>-tm.trafficmanager.net resolves to an IP (<canada-lb-ip>)
2. TCP connectivity on port 80
[ OK ]   TCP 80 reachable on <prefix>-tm.trafficmanager.net
3. HTTP response
[ OK ]   HTTP GET returns 200 (got 200)
4. Sending 20 requests
   Canada-webServer1    10 responses
   Canada-webServer2    10 responses
5. Region and round robin
[ OK ]   At least one server answered
[ OK ]   Only Canada servers answered
[ OK ]   Both servers in the region answered (round robin)

Result: 6 passed, 0 failed
```

On the `South-Africa` VM use `Spain` as the expected region.

## Test 4: DNS answer

```
PS> Resolve-DnsName <prefix>-tm.trafficmanager.net
Name                           Type   Data
----                           ----   ----
<prefix>-tm.trafficmanager.net CNAME  <prefix>-canada.canadacentral.cloudapp.azure.com
<prefix>-canada.canadacentral.cloudapp.azure.com A  <canada-lb-ip>
```

The answer changes with the client: from South Africa it points at the Spain load balancer.

## What to show when you present it

- Who you are, and the lab account signed in
- The resource group, the VMs and the naming prefix
- The address spaces of the VNets and subnets
- The load balancer settings and the Traffic Manager profile with its routing method
- The FQDN opened from your local computer and from the `South-Africa` VM, refreshing the same tab each time
