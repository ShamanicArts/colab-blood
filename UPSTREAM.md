# Upstream Sync Ledger (`googlecolab/google-colab-cli`)

`colab-blood` is a clean-room Ports & Adapters implementation in Blood `0.0.26` that stays wire-compatible and on-disk compatible (`~/.config/colab-cli/{settings,sessions}.json`, OS keyring `google-colab-cli`/`oauth_token`) with Google's official Python CLI so new upstream Colab endpoints, GPU specs, and flags can be cherry-picked cleanly without importing Python runtime bloat.

## Last Audited Upstream Baseline
- **Repo:** `https://github.com/googlecolab/google-colab-cli`
- **Commit:** `8ba63ff` (`main`, plus all 19 upstream bug-fix PRs `#405`–`#423` already baked into `colab-blood`)

## 1:1 Wire-Domain Mapping (Cherry-Pick Guide)

| Upstream `google-colab-cli` file | `colab-blood` module | Port / Seam |
|---|---|---|
| `src/colab_cli/auth.py` | [oauth.blood](oauth.blood), [keyring.blood](keyring.blood) | `service AuthProvider` (`OAuth2Keyring`, `Adc`), `service SecretStore` |
| `src/colab_cli/client.py`, `consumption.py` | [colab.blood](colab.blood) | `service ColabBackend` (`PublicV1Beta`, `Tunnel`) |
| `src/colab_cli/contents.py`, `commands/files.py` | [files.blood](files.blood) | `service Transport` (`/api/contents/`, streaming `/files/`, chunked `PUT`) |
| `src/colab_cli/runtime.py`, `commands/execution.py` | [kernel.blood](kernel.blood) | `service Transport` (`/api/kernels`, Jupyter Wire v5 WS, `KernelExecOptions`) |
| `src/colab_cli/commands/ssh.py` | [ssh.blood](ssh.blood) | `service Transport` (`/colab/ssh` WS + `std.sys.Poll` + OpenSSH launcher) |
| `src/colab_cli/state.py` | [state.blood](state.blood) | Atomic durable `0600` `Fs.write` + `Fs.lock_path` + lossless `extra_json` |
| `src/colab_cli/cli.py`, `commands/session.py` | [cli.blood](cli.blood), [main.blood](main.blood) | Composition root (`provide` for Transport × Auth × Backend) |

## Cherry-Picking From Upstream

When Google lands new commits on `googlecolab/google-colab-cli`:

```sh
git -C ../google-colab-cli fetch upstream main
git -C ../google-colab-cli log 8ba63ff..upstream/main --stat
```

1. Inspect only wire/protocol diffs (new Public API `v1` paths, new `runtimeSpec` fields, new `/colab/...` proxy routes, new `colab_request` payloads).
2. Drop the change into the matching Blood module above behind its port (`ColabBackend`, `AuthProvider`, `Transport`, or `KernelExecOptions`).
3. Add a deterministic zero-network unit test in `colab_tests.blood` and update the baseline SHA in this file.
