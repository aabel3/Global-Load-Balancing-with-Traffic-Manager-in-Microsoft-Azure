# Troubleshooting

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Web server page does not load by its public IP | No inbound rule for port 80 | Add the HTTP allow rule to the subnet's network security group |
| Load balancer frontend does not answer | Standard load balancers are closed by default | Allow port 80 in the NSG, and confirm the probe is healthy |
| Backend pool shows 0 healthy | IIS not installed, or probe port or path wrong | Install the Web-Server role and check the probe is HTTP 80 `/` |
| Page never switches server | Browser reuses one connection, or session persistence is not None | Wait a few seconds and refresh, or press `Ctrl+F5`; set persistence to **None** |
| Endpoint shows **Degraded** or **Checking endpoint** | Monitor path or port wrong, or the load balancer is not answering | Set the monitor to HTTP 80 `/` and test the frontend IP directly |
| Cannot add the public IP as an endpoint | The public IP has no DNS name label | Set a DNS name label on the load balancer's public IP |
| Both clients land on the same region | Cached DNS answer, or latency favours one region | Wait for the 10 second TTL, run `ipconfig /flushdns` and retry |
| South Africa VM is routed to Canada | Traffic Manager chooses by measured latency, not distance | Retest after a few minutes; the answer reflects the resolver's location |
| Failover does not happen | The monitor has not yet marked the endpoint Degraded | Wait for the monitor interval and failures to pass, then refresh |
| Cannot connect by RDP | Your public IP changed, or NSG rule missing | Update the RDP rule to your current public IP |
| Resource name rejected | Name already used or not allowed | Add your prefix; Traffic Manager and DNS labels must be globally unique |
