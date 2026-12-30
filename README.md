# colab-blood

Native, zero-slop Google Colab CLI written in **Blood 0.0.26** using Ports & Adapters (`service` + `layer`), sharing existing OS keyring credentials (`google-colab-cli` / `oauth_token`) and `~/.config/colab-cli/{settings,sessions}.json` losslessly (preserving unknown upstream fields).

> **Status:** Early alpha (`v0.1.0`). Live-verified on Linux x86_64 against Google Colab Public API, Jupyter WebSockets, streaming `/files/` downloads, chunked 1 MiB uploads, `attach`, `restart-kernel`, and automatic proxy token refresh on both Pure Blood TLS 1.3 and OpenSSL TLS 1.3.

## Quick Install

```sh
curl -fsSL https://raw.githubusercontent.com/ShamanicArts/colab-blood/main/install.sh | sh
```

Downloads the latest [GitHub Release](https://github.com/ShamanicArts/colab-blood/releases/latest), verifies `SHA256SUMS.txt`, and installs `colab-blood` to `~/.local/bin` (override with `INSTALL_DIR=...` or pin `VERSION=v0.1.0`). Prebuilt binaries target Arch Linux `x86_64` (`libssl.so.4`); on other distros, build from source below.

## Architecture (3 Orthogonal Ports & Adapters Axes)

Every command talks strictly through typed Blood service ports ([ports.blood](ports.blood)), composed in one `provide` root ([main.blood](main.blood)):

| Axis | Port | Implementations |
|---|---|---|
| **TLS Transport** | `colab_blood.Transport` -> `http.Tls` | `--transport=pure` *(default, 100% Pure Blood TLS 1.3 via `http.tls.Live`)* · `--transport=openssl` *(OpenSSL 3.0+ TLS 1.3 via `tls.openssl.Live` + `OpenSslHttpTls`)* · `Transport.Stub` *(tests)* |
| **Auth** | `colab_blood.AuthProvider` | `--auth=oauth2` *(default, OS keyring via `secret-tool`)* · `--auth=adc` *(reads `GOOGLE_APPLICATION_CREDENTIALS` / gcloud ADC directly with zero `gcloud` subprocess spawn)* |
| **Control Plane** | `colab_blood.ColabBackend` | `--public-api` *(default, `colaboratory.googleapis.com/v1beta`)* · `--no-public-api` *(legacy `colab.research.google.com/tun/m` with `outcome: 5` fail-closed)* |

See [UPSTREAM.md](UPSTREAM.md) for the 1:1 module mapping and upstream `googlecolab/google-colab-cli` cherry-pick workflow.

## Build & Test

```sh
export PATH="$HOME/.blood/toolchains/v0.0.26:$PATH"
blood test
blood check
blood lint
blood build colab_blood.main -o target/colab-blood
```

## Usage

```sh
colab-blood whoami
colab-blood --transport=openssl usage
colab-blood specs
colab-blood new --gpu L4 -s train1
colab-blood attach -s recovered            # attach an existing remote runtime
colab-blood exec -s train1 "import torch; print(torch.cuda.get_device_name(0))"
colab-blood restart-kernel -s train1
colab-blood upload -s train1 ./dataset.tar /content/dataset.tar    # 16 MiB chunked streaming (--chunk-mb N; use --transport=openssl for fastest high-RTT bulk uploads)
colab-blood download -s train1 /content/model.gguf ./model.gguf    # 1 MiB streaming + SHA-256
colab-blood ssh -s train1 -- nvidia-smi                            # OpenSSH over /colab/ssh
colab-blood stop --all                                             # stops sessions tracked in active config-dir
colab-blood stop --all --orphans                                   # also sweeps remote untracked runtimes
```

## License

MIT — see [LICENSE](LICENSE).
