# Setup Guide

Full Azure Portal walkthrough, in build order. Replace `<prefix>` with your name, `<student-name>` with the name shown on the web pages, and use your own address space wherever the examples show `10.30.1.0/24`. Use only the lab-provided Azure account, and give every resource your prefix. Portal labels change from time to time, so match on the setting names.

| Part | Topic |
|---|---|
| 1 | [Resource group and virtual networks](#part-1-resource-group-and-virtual-networks) |
| 2 | [Network security groups](#part-2-network-security-groups) |
| 3 | [Web server VMs](#part-3-web-server-vms) |
| 4 | [IIS and the web pages](#part-4-iis-and-the-web-pages) |
| 5 | [Load balancers](#part-5-load-balancers) |
| 6 | [Traffic Manager](#part-6-traffic-manager) |
| 7 | [South Africa client VM](#part-7-south-africa-client-vm) |
| 8 | [Testing](#part-8-testing) |

Steps that have a PowerShell equivalent show it as an optional alternative to the GUI.

---

## Part 1: Resource Group and Virtual Networks

1. Sign in to the [Azure Portal](https://portal.azure.com) with the lab account.
2. Create the resource group `<prefix>-RG` (any region, for example Canada Central).

PowerShell alternative:

```
PS> New-AzResourceGroup -Name "<prefix>-RG" -Location "canadacentral"
```

3. Create three virtual networks in `<prefix>-RG`. Delete the default address range and the default subnet, and use only your assigned space:

| VNet | Region | Address space | Subnet |
|---|---|---|---|
| `<prefix>-VNet-R1` | Canada Central | `10.30.1.0/26` | `r1-subnet` `10.30.1.0/26` |
| `<prefix>-VNet-R2` | Spain Central | `10.30.1.64/26` | `r2-subnet` `10.30.1.64/26` |
| `<prefix>-VNet-R3` | South Africa North | `10.30.1.128/26` | `r3-subnet` `10.30.1.128/26` |

> The three ranges must not overlap. A /26 leaves 59 usable addresses, which is plenty.

---

## Part 2: Network Security Groups

A Standard load balancer and Standard public IPs are closed to inbound traffic until a network security group allows it. Create one NSG per region (`<prefix>-NSG-R1`, `-R2`, `-R3`) in the matching region and attach each to its subnet.

| NSG | Priority | Port | Source | Action |
|---|---|---|---|---|
| R1 and R2 | 100 | 80 (HTTP) | Any | Allow |
| All three | 110 | 3389 (RDP) | Your own public IP | Allow |

---

## Part 3: Web Server VMs

Create four VMs in `<prefix>-RG`, one at a time:

| Setting | Value |
|---|---|
| Names | `Canada-webServer1`, `Canada-webServer2` (Canada Central), `Spain-webServer1`, `Spain-webServer2` (Spain Central) |
| Availability zone | Zone 1 for `webServer1`, Zone 2 for `webServer2` |
| Image | Windows Server 2022 Datacenter |
| Size | `Standard_B2s` |
| Administrator account | a user name and strong password of your own |
| Virtual network / subnet | `<prefix>-VNet-R1` / `r1-subnet` (Canada), `<prefix>-VNet-R2` / `r2-subnet` (Spain) |
| Public IP | Standard, for RDP during setup (you can remove it afterwards) |
| NIC network security group | None (the subnet NSG applies) |

---

## Part 4: IIS and the Web Pages

Repeat on each of the four web servers (Connect → RDP, then PowerShell as Administrator):

1. Install the Web Server role:

```
PS> Install-WindowsFeature -Name Web-Server -IncludeManagementTools
```

2. Replace `C:\inetpub\wwwroot\iisstart.htm` with the matching file from [configs/iis/](../configs/iis/), changing `<student-name>` to the name you want shown. Each page shows your name, the region and the VM name, and has its own background colour so the server is obvious in the demo.

| VM | Page | Colour |
|---|---|---|
| `Canada-webServer1` | `canada-webserver1-iisstart.htm` | green |
| `Canada-webServer2` | `canada-webserver2-iisstart.htm` | yellow |
| `Spain-webServer1` | `spain-webserver1-iisstart.htm` | light blue |
| `Spain-webServer2` | `spain-webserver2-iisstart.htm` | orange |

3. Browse to `http://<vm-public-ip>` from your computer to confirm each page. If it does not load, check the NSG rule for port 80.

---

## Part 5: Load Balancers

Create one load balancer per region.

1. Search for **Load balancers** and select **+ Create**:

| Setting | `<prefix>-LB-R1` | `<prefix>-LB-R2` |
|---|---|---|
| Region | Canada Central | Spain Central |
| SKU / type | Standard, Public | Standard, Public |
| Tier | Regional | Regional |
| Frontend IP | new `<prefix>-LB-R1-ip`, Standard, static, zone-redundant | new `<prefix>-LB-R2-ip`, same settings |

2. Give each public IP a **DNS name label** (for example `<prefix>-canada` and `<prefix>-spain`). Traffic Manager needs it in Part 6.
3. Add a **backend pool** containing the two web servers of that region.
4. Add a **health probe**: HTTP, port 80, path `/`, interval 5 seconds.
5. Add a **load-balancing rule**: frontend port 80, backend port 80, TCP, the pool and probe above, and **Session persistence: None**.
6. Browse to each frontend public IP and refresh. The page should switch between the two servers of that region.

---

## Part 6: Traffic Manager

1. Search for **Traffic Manager profiles** and select **+ Create**:

| Setting | Value |
|---|---|
| Name | `<prefix>-TM` (the DNS name is `<prefix>-tm.trafficmanager.net`) |
| Routing method | Performance |
| Resource group | `<prefix>-RG` |

2. Open the profile, then **Configuration**: set **DNS time to live** to `10`, the monitor to **HTTP**, port `80`, path `/`, and **Save**.
3. Open **Endpoints** and add two endpoints:

| Name | Type | Target resource |
|---|---|---|
| `canada` | Azure endpoint, Public IP address | `<prefix>-LB-R1-ip` |
| `spain` | Azure endpoint, Public IP address | `<prefix>-LB-R2-ip` |

4. Wait until both endpoints show **Online**.

---

## Part 7: South Africa Client VM

| Setting | Value |
|---|---|
| Name | `South-Africa` |
| Region | South Africa North |
| Availability zone | None |
| Image | Windows 10 Pro |
| Size | `Standard_B2s` or larger |
| Administrator account | a user name and strong password of your own |
| Virtual network / subnet | `<prefix>-VNet-R3` / `r3-subnet` |
| Public IP | Yes, RDP restricted to your own public IP |

Connect with Remote Desktop.

> Do not commit or share the `.rdp` file the portal offers. It contains the VM's address and user name. The `.gitignore` excludes `*.rdp`.

---

## Part 8: Testing

1. On your local computer, open `http://<prefix>-tm.trafficmanager.net` in one browser tab and refresh it repeatedly. Your computer should land on a **Canada** server, alternating between the two.
2. On the `South-Africa` VM, open the same address and refresh. It should land on a **Spain** server, alternating between the two.
3. Run the scripted check on each machine:

```
PS> .\verify-traffic-routing.ps1 <prefix>-tm.trafficmanager.net Canada 20
PS> .\verify-traffic-routing.ps1 <prefix>-tm.trafficmanager.net Spain 20
```

4. Optional failover test: stop both Canada VMs, wait for the `canada` endpoint to turn **Degraded**, and confirm your local computer is now served from Spain. Start the VMs again afterwards.

Then complete the checklist in [verification.md](verification.md).
