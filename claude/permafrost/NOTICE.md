# Permafrost (vendored)

These files are copied unmodified from https://github.com/jianzhichun/permafrost
at commit `d03bd40b2b80efbc1e6858262af3bd0830eb9eaa` (MIT License, see `LICENSE`).

- `proxy/permafrost_align.py` and `proxy/permafrost_proxy.py` keep DeepSeek's
  automatic prefix cache stable for Claude Code (deterministic tool order,
  canonical JSON, volatile env relocation, cache_control stripping, subagent
  coalescing). They are optional; `scripts/optimize.py` installs and wires
  them only when an Anthropic-compatible upstream is configured.
