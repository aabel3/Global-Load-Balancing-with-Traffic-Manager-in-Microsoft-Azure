# Global Load Balancing with Traffic Manager in Microsoft Azure

A hands-on **Microsoft Azure** project that publishes a company website in two regions and sends each visitor to the closest one. Two **Windows Server / IIS** web servers in **Canada Central** and two in **Spain Central** sit behind a **Standard public load balancer** in each region, which shares requests between them. **Azure Traffic Manager** with **Performance routing** answers DNS queries with the region closest to the user. A Windows 10 client in **South Africa North** acts as a remote tester.

![Platform](https://img.shields.io/badge/Platform-Microsoft%20Azure-0078D4)
![Compute](https://img.shields.io/badge/Compute-Windows%20Server%202022%20and%20IIS-5C2D91)
![Networking](https://img.shields.io/badge/Networking-Load%20Balancer%20and%20Traffic%20Manager-2E7D32)

**Last updated:** December 7, 2026

---

## 📚 Project Objectives

- Provision a resource group, three virtual networks with assigned address space, and five VMs across three regions
- Run two identical IIS websites in each of two regions for redundancy
- Distribute requests inside each region with an Azure Standard Load Balancer (round robin, no session persistence)
- Route users to the closest region with Azure Traffic Manager (Performance routing)
- Show each server's identity on its own page (your name, region and VM name)
- Test from a local computer and from a remote client in a third region using the Traffic Manager FQDN
- Show that traffic fails over to the other region when one region is down

---

## 🗺️ Network Topology

[![Network topology](docs/images/topology.svg)](docs/images/topology.svg)

---

## 📂 Repository Layout

```
Global-Load-Balancing-with-Traffic-Manager-in-Microsoft-Azure/
├── README.md
├── .gitignore
├── configs/
│   └── iis/
│       ├── canada-webserver1-iisstart.htm   # green page
│       ├── canada-webserver2-iisstart.htm   # yellow page
│       ├── spain-webserver1-iisstart.htm    # light blue page
│       └── spain-webserver2-iisstart.htm    # orange page
├── demo/
│   └── README.md                            # demo script; place the recording here
├── docs/
│   ├── images/topology.svg
│   ├── topology.md                          # resources, addressing, load balancers, Traffic Manager
│   ├── setup.md                             # full portal walkthrough (Parts 1-8)
│   ├── verification.md                      # tests and final checklist
│   └── troubleshooting.md
└── scripts/
    └── verify-traffic-routing.ps1           # client-side check, run on each client
```

---

## 🧰 Requirements

- An Azure subscription (or lab account) with permission to create networking, compute and Traffic Manager resources
- A /24 address block to split into three /26 ranges (the docs use `10.30.1.0/24` as an example)
- Quota for four `Standard_B2s` Windows Server VMs and one Windows 10 VM in three regions
- A browser for the Azure Portal and a Remote Desktop client
- A PowerShell session on each client for the optional verification script

---

## ⚙️ Setup

The full click-by-click walkthrough is in [docs/setup.md](docs/setup.md). The build order is:

1. **Resource group and networks:** create `<prefix>-RG`, then `<prefix>-VNet-R1` (Canada Central), `<prefix>-VNet-R2` (Spain Central) and `<prefix>-VNet-R3` (South Africa North) with non-overlapping ranges, and delete the defaults.
2. **Network security groups:** allow HTTP from anywhere on the web subnets and RDP from your own IP.
3. **Web server VMs:** create `Canada-webServer1/2` and `Spain-webServer1/2` (Windows Server 2022, zones 1 and 2).
4. **IIS:** install the web server role and replace the default page with the matching file from [configs/iis/](configs/iis/):

   ```
   PS> Install-WindowsFeature -Name Web-Server -IncludeManagementTools
   ```

5. **Load balancers:** create `<prefix>-LB-R1` and `<prefix>-LB-R2` (Standard, public) with a backend pool, an HTTP probe on port 80 and a rule with session persistence **None**.
6. **Traffic Manager:** create `<prefix>-TM` with Performance routing and add both load balancer public IPs as endpoints.
7. **Remote client:** create the Windows 10 VM `South-Africa` in South Africa North.
8. **Test:** open the FQDN from your computer and from `South-Africa`, refreshing the same tab each time.

---

## 🖥️ Configuration

Key settings (the complete tables are in [docs/topology.md](docs/topology.md)):

| VM | OS | Region | VNet / subnet |
|---|---|---|---|
| `Canada-webServer1`, `Canada-webServer2` | Windows Server 2022 | Canada Central | `<prefix>-VNet-R1` / `r1-subnet` |
| `Spain-webServer1`, `Spain-webServer2` | Windows Server 2022 | Spain Central | `<prefix>-VNet-R2` / `r2-subnet` |
| `South-Africa` | Windows 10 Pro | South Africa North | `<prefix>-VNet-R3` / `r3-subnet` |

| Item | Value |
|---|---|
| Address space | `10.30.1.0/26` (R1), `10.30.1.64/26` (R2), `10.30.1.128/26` (R3) |
| Load balancers | `<prefix>-LB-R1` and `<prefix>-LB-R2`, Standard, public, probe HTTP 80 `/` every 5 seconds |
| Load-balancing rule | TCP 80 to 80, session persistence **None** |
| Traffic Manager | `<prefix>-TM`, Performance routing, DNS TTL 10 seconds, HTTP monitor on port 80 |
| Endpoints | `canada` (`<prefix>-LB-R1-ip`) and `spain` (`<prefix>-LB-R2-ip`) |
| Website address | `http://<prefix>-tm.trafficmanager.net` |

---

## ✅ Usage & Verification

**On your local computer:** open `http://<prefix>-tm.trafficmanager.net` and refresh the same tab. The page alternates between the two Canada servers. **On `South-Africa`** the same address alternates between the two Spain servers.

Or run the scripted check on each machine:

```
PS> .\verify-traffic-routing.ps1 <prefix>-tm.trafficmanager.net Canada 20
Result: 6 passed, 0 failed
```

```
PS> Resolve-DnsName <prefix>-tm.trafficmanager.net
```

The DNS answer points at the Canada load balancer from your computer and at the Spain load balancer from South Africa. The full checklist is in [docs/verification.md](docs/verification.md).

---

## 🔍 How It Works

1. **Redundancy** – each region has two identical web servers in separate availability zones, so one server or zone can fail without taking the site down.
2. **Load balancing** – a Standard load balancer shares incoming connections across its two servers. The health probe removes a server that stops answering on port 80, and session persistence is off so no visitor is pinned to one server.
3. **Closest region** – Traffic Manager works through DNS. With Performance routing it replies with the endpoint that has the lowest network latency from the client's location, then steps out of the path.
4. **Name** – everyone uses one name, `<prefix>-tm.trafficmanager.net`. It resolves to a different load balancer depending on where the client is.
5. **Failover** – Traffic Manager probes both endpoints. If a region stops answering, it is dropped from DNS answers and users are sent to the other region.
6. **Open to the internet on purpose** – the load balancers are public, so the network security groups allow HTTP in, and RDP only from your own IP.
7. **Round robin caveat** – the Standard load balancer chooses a server per connection by hashing the connection details, so it behaves like round robin over many connections rather than strict alternation. Browsers reuse connections, so a refresh may stay on one server for a short time.

---

## 🎬 Demo

A walkthrough of the finished environment is recorded from the script in [demo/README.md](demo/README.md). Add the recording to that folder (for example `demo/global-load-balancing-demo.mp4`) and link it here.

---

## 💰 Cost & Cleanup

- Five VMs, four public IPs and two Standard load balancers bill while they exist. Stop (deallocate) the VMs between sessions.
- Traffic Manager bills per monitored endpoint and per million DNS queries, which is small for a lab.
- Review and finish your recording first. Then delete the resource group `<prefix>-RG`, which removes every resource in this project in one step.

---

## 🔐 Security Notes

This is a lab build. A few settings are deliberate shortcuts and should not be copied into production:

- The web servers serve plain HTTP on port 80. In production, use HTTPS with a certificate.
- The VMs have public IP addresses for Remote Desktop during setup. In production, remove them and use Azure Bastion or a VPN.
- Keep RDP restricted to your own public IP, and use a long unique password for every VM.
- Never commit `.rdp` files, passwords or subscription IDs. The `.gitignore` excludes `*.rdp`.

---

## 📖 References

- [Traffic Manager routing methods](https://learn.microsoft.com/en-us/azure/traffic-manager/traffic-manager-routing-methods)
- [Azure Traffic Manager documentation](https://learn.microsoft.com/en-us/azure/traffic-manager/)
- [Azure Load Balancer documentation](https://learn.microsoft.com/en-us/azure/load-balancer/)
- [Load Balancer distribution modes](https://learn.microsoft.com/en-us/azure/load-balancer/distribution-mode-concepts)
- [Availability zones in Azure](https://learn.microsoft.com/en-us/azure/reliability/availability-zones-overview)
- [Azure Virtual Network documentation](https://learn.microsoft.com/en-us/azure/virtual-network/)
