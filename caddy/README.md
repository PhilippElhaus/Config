# imac.lan web ingress

The existing Windows `caddy` service owns ports 80 and 443.
`imac.Caddyfile` is the reviewed source for the protected
`C:\ProgramData\Elhaus\Caddy-PQC\Caddyfile` configuration.

| URL | Application |
| --- | --- |
| `https://tf.imac.lan` | The static `D:\TF\Dev` workspace |
| `http://localhost` and `http://127.0.0.1` | The existing Fractal development root |

The user authorized private LAN access without a separate login. HTTPS routes
reject clients outside private address ranges. Cezar was retired on October 4.
The Caddy admin API remains loopback-only.

Gateway owns the Fractal DNS record at `10.0.0.30`. Server owns Step CA at
`https://ca.lan:8443/acme/acme-pqc/directory`. Copy the public root from
`Z:\Certs\Elhaus-LAN-PQC-RootCA.cer` after verifying its DER fingerprint.
Keep ACME state and service keys in the protected Caddy data directory.
The ACME account and leaf use ML-DSA-65. TLS 1.3 requires
`X25519MLKEM768`. Keep CA signing keys out of this deployment and Git.

## Apply and recover

Verify the source diff and use the exact ServerProxy ML-DSA-capable build for
Windows. Run `caddy validate` with the installed public root. Record the
original image path. Use attended elevation to repoint and restart the
existing service. Do not start a parallel production service.

Run `install_pqc.ps1` from the configuration directory with the reviewed
Windows binary, its SHA-256 from the build receipt, and the public root
export. PowerShell's `Invoke-WebRequest` verifies the Windows trust path.
The system `curl.exe` cannot extract the new chain in this Windows build.
The script also verifies the localhost route.
It adds an executable-specific TCP 80 and 443 firewall rule for the three
trusted IPv4 LAN subnets. The old executable's allow rule does not apply to
the replacement. The script restores the original service command and
removes the candidate firewall rule if either check fails.

Check DNS, HTTP redirects, Fractal HTTPS with normal certificate validation,
and the original localhost route. Server and Gateway must be available for
certificate issuance and renewal. The existing Caddy service starts with Windows.

For rollback, restore the verified original service image path and restart
the service. Preserve the two separate Caddy data directories.
