# OpenVPN for Docker

## Quick start

Run the [published Docker Hub image](https://hub.docker.com/r/nazgard/dockvpn)
on your VPN server. Docker downloads the image automatically on first use.

```bash
docker run -d --name dockvpn --privileged \
  -p 1194:1194/udp -p 443:443/tcp \
  nazgard/dockvpn:latest
```

Initial key generation can take a few minutes. Check progress with
`docker logs dockvpn`. Once OpenVPN has started, copy the client profile
on the server:

```bash
docker cp dockvpn:/etc/openvpn/client.ovpn "$HOME/openvpn.ovpn"
chmod 600 "$HOME/openvpn.ovpn"
```

Transfer the file securely to your device and import it into OpenVPN.
The profile contains a private key. Keep it confidential.

Use `docker start dockvpn` to restart a stopped container with the same keys.
To update the cached image, run `docker pull nazgard/dockvpn:latest`.
Pulling an image leaves the running container unchanged.

## Server options

To disable logging, add `-e DISABLE_LOGS=1 --log-driver none` before
`nazgard/dockvpn:latest` in the command above.

The server blocks common BitTorrent traffic by default. To disable filtering,
add `-e DISABLE_TORRENT_BLOCK=1` before the image name in the server command
and recreate the container with your existing configuration volume.

The filter checks forwarded IPv4 traffic from `tun+` to `eth0`. It blocks TCP
and UDP destination ports 6881–6889, 6969 and 51413, including unrelated
services on those ports. It also checks for BitTorrent, tracker and DHT
signatures. Encrypted or fragmented traffic can evade these checks.
If the host kernel lacks required iptables matches such as `xt_string`,
startup fails before OpenVPN starts. Inspect counters with
`docker exec dockvpn iptables -nvL VPN_BT`.

## How does it work?

When the `nazgard/dockvpn` image is started, it generates:

- Diffie-Hellman parameters,
- a private key,
- a self-certificate matching the private key,
- two OpenVPN server configurations (for UDP and TCP),
- an OpenVPN client profile.

Then, it starts two OpenVPN server processes (one on 1194/udp, another
on 443/tcp).

The configuration is located in `/etc/openvpn`, and the Dockerfile
declares that directory as a volume. It means that you can start another
container with the `--volumes-from` flag, and access the configuration.
Conveniently, `nazgard/dockvpn` comes with a script called `serveconfig`,
which starts a pseudo HTTPS server on `8080/tcp`. The pseudo server
does not even check the HTTP request; it just sends the HTTP status line,
headers, and body right away.


## OpenVPN details

We use `tun` mode, because it works on the widest range of devices.
`tap` mode, for instance, does not work on Android, except if the device
is rooted.

The topology used is `net30`, because it works on the widest range of OS.
`p2p`, for instance, does not work on Windows.

The TCP server uses `192.168.255.0/25` and the UDP server uses
`192.168.255.128/25`.

The client profile specifies `redirect-gateway def1`, meaning that after
establishing the VPN connection, all traffic will go through the VPN.
This might cause problems if you use local DNS recursors which are not
directly reachable, since you will try to reach them through the VPN
and they might not answer to you. If that happens, use public DNS
resolvers like those of Google (8.8.4.4 and 8.8.8.8) or OpenDNS
(208.67.222.222 and 208.67.220.220).


## Security discussion

For simplicity, the client and the server use the same private key and
certificate. This is certainly a terrible idea. If someone can get their
hands on the configuration on one of your clients, they will be able to
connect to your VPN, and you will have to generate new keys. Which is,
by the way, extremely easy, since each time you `docker run` the OpenVPN
image, a new key is created. If someone steals your configuration file
(and key), they will also be able to impersonate the VPN server (if they
can also somehow hijack your connection).

It would probably be a good idea to generate two sets of keys.

It would probably be even better to generate the server key when
running the container for the first time (as it is done now), but
generate a new client key each time the `serveconfig` command is
called. The command could even take the client CN as argument, and
another `revoke` command could be used to revoke previously issued
keys.

## Docker Hub releases

After a successful build on `master`, GitHub Actions publishes
`nazgard/dockvpn:latest`, `:master` and `:sha-<full commit SHA>`.
Git tags publish the version and commit tags. Pull requests only run tests
and build the image. To retry a release, run the **build** workflow on
`master` from the Actions tab.

In the GitHub environment `DOCKER_HUB_TOKEN`, set the secret of the same
name to a Docker Hub token for `nazgard` with Read & Write permissions.
The optional `PKG_TOKEN` enables a GHCR mirror after Docker Hub publication.

Based on [jpetazzo/dockvpn](https://github.com/jpetazzo/dockvpn).
