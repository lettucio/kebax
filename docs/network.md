# network

> an e1000 driver, ARP, IPv4 and ICMP echo

the kernel only moves packets. timeouts, retries and reporting belong to
utils.

the address is fixed at `10.0.2.15` with gateway `10.0.2.2` (QEMU user
networking). there is no DHCP, fragment reassembly, UDP or TCP yet.

## /net/icmp

one program may hold it open at a time (`ERR_BUSY` otherwise). open it with
`OPEN_WRITE`. packets are `KIcmp` structs, in network byte order.

- `write` sends one echo request. you fill in the checksum. while the kernel
  is still looking up a MAC address, a second write may fail with `ERR_BUSY`.
- `read` returns the newest echo reply, or 0 if none is waiting. it never
  blocks, and you match `address`, `id` and `sequence` yourself.

echo requests from other hosts are answered by the kernel.

no capability is needed yet. add one before there are UDP or TCP files.
