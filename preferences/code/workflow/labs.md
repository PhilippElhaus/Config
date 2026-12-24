# Labs

- Prefer a prepared Linux lab through MCP when it supports the coding,
  testing, or build task. Use the native platform for checks that depend
  on its actual runtime or interface.
- Use a task-owned lab session and import only the inputs it needs. Use
  an isolated browser for ordinary previews. Use the signed-in desktop
  when a check depends on the user's account or desktop state.
- Choose a GPU lab explicitly when the workload benefits. Use CUDA with
  CuPy or Numba for suitable compute work and FFmpeg with NVENC for
  supported hardware encoding.

## Optional pipeline stages

Keep the direct check available. Evaluate one independent, portable stage
with verified inputs and an approved isolated path. Exclude credentials,
privileged operations, signing, production calls and publication.
Compare repeated direct and staged runs on the same revision. Include
queueing, admission, setup, CPU time, both directions of LAN and WAN
traffic, validation and teardown. Check identical test IDs and outputs.

Hosted jobs use the direct check without probing the lab. If preflight
fails or no slot is available, run directly. After admission, allow one
deterministic local replay only for an infrastructure failure with verified
termination and no accepted result. Preserve test failures. Stop on an
uncertain outcome. Bind evidence to the job and attempt. Verify session
removal and keep the stage disabled without a measured saving.
