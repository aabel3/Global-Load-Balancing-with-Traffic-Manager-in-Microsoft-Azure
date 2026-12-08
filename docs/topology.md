# Network Topology

Reference tables for every resource in the project. The diagram is in [images/topology.svg](images/topology.svg).

## Resource Hierarchy

```
<prefix>-RG
├── <prefix>-VNet-R1 (Canada Central)
│   └── r1-subnet           Canada-webServer1, Canada-webServer2
│       <prefix>-LB-R1      public Standard load balancer
├── <prefix>-VNet-R2 (Spain Central)
│   └── r2-subnet           Spain-webServer1, Spain-webServer2
│       <prefix>-LB-R2      public Standard load balancer
├── <prefix>-VNet-R3 (South Africa North)
│   └── r3-subnet           South-Africa (Windows 10 client)
└── <prefix>-TM             Traffic Manager profile (global)
```

The three VNets are not peered. Clients reach the web tier only through the public load balancers, as real users would.

## Naming

Every resource name starts with your prefix (your name) unless the project brief gives the exact name. Replace `<prefix>` below.

| Resource | Name |
|---|---|
| Resource group | `<prefix>-RG` |
| VNets | `<prefix>-VNet-R1`, `<prefix>-VNet-R2`, `<prefix>-VNet-R3` |
| Web servers, region 1 | `Canada-webServer1`, `Canada-webServer2` |
| Web servers, region 2 | `Spain-webServer1`, `Spain-webServer2` |
| Client VM, region 3 | `South-Africa` |
| Load balancers | `<prefix>-LB-R1`, `<prefix>-LB-R2` |
| Load balancer public IPs | `<prefix>-LB-R1-ip`, `<prefix>-LB-R2-ip` (DNS name labels `<prefix>-canada`, `<prefix>-spain`) |
| Network security groups | `<prefix>-NSG-R1`, `<prefix>-NSG-R2`, `<prefix>-NSG-R3` |
| Traffic Manager profile | `<prefix>-TM` (DNS name `<prefix>-tm.trafficmanager.net`) |

## Addressing (example)

Use your own assigned address space wherever the examples show `10.30.1.0/24`. Delete every default address range and subnet.

| Network | Range | Region |
|---|---|---|
| `<prefix>-VNet-R1` / `r1-subnet` | `10.30.1.0/26` | Canada Central |
| `<prefix>-VNet-R2` / `r2-subnet` | `10.30.1.64/26` | Spain Central |
| `<prefix>-VNet-R3` / `r3-subnet` | `10.30.1.128/26` | South Africa North |

## Virtual Machines

| VM | OS | Region | Zone | Size |
|---|---|---|---|---|
| `Canada-webServer1` | Windows Server 2022 Datacenter | Canada Central | 1 | Standard_B2s |
| `Canada-webServer2` | Windows Server 2022 Datacenter | Canada Central | 2 | Standard_B2s |
| `Spain-webServer1` | Windows Server 2022 Datacenter | Spain Central | 1 | Standard_B2s |
| `Spain-webServer2` | Windows Server 2022 Datacenter | Spain Central | 2 | Standard_B2s |
| `South-Africa` | Windows 10 Pro | South Africa North | none | Standard_B2s or larger |

## Load Balancers

| Setting | Value |
|---|---|
| SKU / type | Standard, public |
| Frontend | Static Standard public IP with a DNS name label, zone-redundant |
| Backend pool | The two web servers of that region |
| Health probe | HTTP, port 80, path `/`, interval 5 seconds |
| Rule | TCP 80 to 80, session persistence **None** |

## Traffic Manager

| Setting | Value |
|---|---|
| Routing method | **Performance** |
| DNS time to live | 10 seconds (short, so failover is quick to demonstrate) |
| Endpoint monitor | HTTP, port 80, path `/` |
| Endpoint 1 | `canada`, Azure endpoint, public IP `<prefix>-LB-R1-ip` |
| Endpoint 2 | `spain`, Azure endpoint, public IP `<prefix>-LB-R2-ip` |

## Why Traffic Manager with Performance routing

- **DNS-level and global.** Traffic Manager answers DNS queries with the endpoint that gives the client the lowest network latency, so users land in the closest healthy region without any traffic passing through Traffic Manager itself.
- **Health aware.** Endpoints that fail the monitor are removed from the answers, which gives regional failover for free.
- **Other options.** *Geographic* routing maps countries to endpoints explicitly and needs every location covered. *Front Door* and *Application Gateway* work at layer 7 and add cost and features this project does not need.

## SKUs and licensing

| Item | Choice | Notes |
|---|---|---|
| Web server image | Windows Server 2022 Datacenter | The Windows licence is included in the VM price |
| Client image | Windows 10 Pro | Used only as a remote test client |
| Load balancer | Standard | Required for availability zones. Standard is closed to inbound traffic until a network security group allows it |
| Traffic Manager | Profile plus DNS queries and endpoint health checks | Billed per million queries and per monitored endpoint |

There are no separate licence keys in this project.
