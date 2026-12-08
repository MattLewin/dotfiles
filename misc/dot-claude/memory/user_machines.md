User's machines:

- Mac: MacBook Air M2, Apple Silicon `arm64` (`linux/arm64` in Docker). No Rosetta, never will be; don't suggest it.
- Unraid server "NASty": x86_64 (`linux/amd64`); hosts Docker containers. Access: reference_nasty.md.
- Windows PC: x86_64.

**Why:** builds, binaries, container images from one machine may not run on another.

- Test Docker images natively (arm64) on Mac; build deployable `linux/amd64` image on Unraid itself. amd64 on Mac = slow QEMU emulation; one-off checks only.
- Release assets: arm64 for Mac, x86_64/amd64 for Unraid + Windows.
